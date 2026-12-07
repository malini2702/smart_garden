import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute, kDebugMode;
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img_lib;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'ai_service.dart';
import 'disease_scores.dart';
import 'tflite_diagnosis_content_bank.dart';
import 'tflite_label_parser.dart';
import 'tflite_species_display.dart';

/// Real on-device plant-disease classifier — see MODEL_INTEGRATION.md §5.
/// Fulfils the exact same [AIService] contract as `MockAIService`; swapped
/// in via the `USE_REAL_AI_MODEL` DI flag in app.dart. Never referenced
/// directly by presentation/ code — see MODEL_INTEGRATION.md §2.
///
/// Runs the pretrained **plantulus-doctor** model (EfficientNetV2-B0, 54
/// classes across 19 plants, MIT licence — huggingface.co/KumarjitC/
/// plantulus-doctor). Preprocessing reproduces that model's own
/// `preprocessing.json`, split in two: the centre-crop half happens when the
/// photo is stored (see `ScanFrame`), the resize half here. There is no
/// leaf-detector step.
class TFLiteAIService implements AIService {
  TFLiteAIService();

  static const _classifierAssetPath = 'assets/models/plantulus_doctor_fp16.tflite';
  static const _labelsAssetPath = 'assets/models/plantulus_labels.txt';

  /// The model has no "unknown" class — it always picks one of its 54
  /// labels, even for an unsupported plant — so this threshold is the only
  /// guard routing low-confidence results to the "Unrecognized plant"
  /// outcome. Carried over from the previous model's FAR/FRR sweep; not
  /// re-derived for this model (no test-set probabilities available).
  static const _confidenceThreshold = 0.65;

  /// Model load / a single inference should never hang indefinitely on a
  /// stuck native call — mirrors the location-fetch hard-timeout pattern
  /// from `LocationRepositoryImpl` (see CLAUDE.md Phase 11).
  static const _timeout = Duration(seconds: 10);

  Interpreter? _interpreter;
  List<String>? _labels;

  Future<void> _ensureLoaded() async {
    if (_interpreter != null) return;

    final interpreter =
        await Interpreter.fromAsset(_classifierAssetPath).timeout(_timeout);
    final labelsText = await rootBundle.loadString(_labelsAssetPath);
    final labels = labelsText
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final outputShape = interpreter.getOutputTensors().first.shape;
    if (labels.length != outputShape.last) {
      throw StateError(
        'plantulus_labels.txt has ${labels.length} entries but the model '
        'outputs ${outputShape.last} classes — asset mismatch.',
      );
    }

    _interpreter = interpreter;
    _labels = labels;
  }

  @override
  Future<bool> isReady() async {
    if (_interpreter != null) return true;
    try {
      await _ensureLoaded();
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<PlantDiagnosisResult> analyzeImage(File imageFile) async {
    try {
      await _ensureLoaded();
    } catch (_) {
      throw AIServiceException(
        'The plant-diagnosis model could not be loaded. Please restart '
        'the app.',
        AIServiceErrorType.modelUnavailable,
      );
    }

    final interpreter = _interpreter!;
    final labels = _labels!;

    final Uint8List bytes;
    try {
      bytes = await imageFile.readAsBytes();
    } catch (_) {
      throw AIServiceException(
        "This photo couldn't be read. Please try again.",
        AIServiceErrorType.invalidImage,
      );
    }

    final inputShape = interpreter.getInputTensors().first.shape; // [1, H, W, 3]

    final _InferenceOutput inferenceOutput;
    try {
      inferenceOutput = await compute(
        _decodeAndInfer,
        _InferenceRequest(
          interpreterAddress: interpreter.address,
          imageBytes: bytes,
          inputWidth: inputShape[2],
          inputHeight: inputShape[1],
          outputLength: labels.length,
        ),
      ).timeout(_timeout);
    } on FormatException {
      throw AIServiceException(
        "This photo couldn't be read. Please try again.",
        AIServiceErrorType.invalidImage,
      );
    } on TimeoutException {
      throw AIServiceException(
        'The analysis took too long. Please try again.',
        AIServiceErrorType.timeout,
      );
    } catch (_) {
      throw AIServiceException(
        'The analysis could not be completed. Please try again.',
        AIServiceErrorType.inferenceFailed,
      );
    }

    final best = pickBestDisease(labels, inferenceOutput.scores);
    final scores = inferenceOutput.scores;

    // Debug-build-only: surface the raw top-5 regardless of the threshold
    // decision below, so a real-device misclassification report can be
    // diagnosed from a screenshot alone. Tree-shaken out of release builds.
    List<String>? debugTopPredictions;
    if (kDebugMode) {
      final ranked = List<int>.generate(scores.length, (i) => i)
        ..sort((a, b) => scores[b].compareTo(scores[a]));
      debugTopPredictions = ranked
          .take(5)
          .map((i) => '${labels[i]}: ${(scores[i] * 100).toStringAsFixed(1)}%')
          .toList();
    }

    final debugCroppedImageBase64 = inferenceOutput.debugInputPreview == null
        ? null
        : base64Encode(inferenceOutput.debugInputPreview!);

    return _buildResult(
      labels[best.labelIndex],
      best.confidence,
      debugTopPredictions,
      debugCroppedImageBase64,
    );
  }

  PlantDiagnosisResult _buildResult(
    String rawLabel,
    double confidence, [
    List<String>? debugTopPredictions,
    String? debugCroppedImageBase64,
  ]) {
    if (confidence < _confidenceThreshold) {
      final content =
          tfliteDiagnosisContentBank[TFLiteLabelParser.unknownDiseaseRawLabel]!;
      return PlantDiagnosisResult(
        plantCommonName: 'Unrecognized plant',
        diagnosisLabel: TFLiteLabelParser.unknownDiseaseRawLabel,
        isHealthy: false,
        confidence: confidence,
        severity: content.defaultSeverity,
        description: content.description,
        visualSymptoms: content.visualSymptoms,
        analyzedAt: DateTime.now(),
        debugTopPredictions: debugTopPredictions,
        debugCroppedImageBase64: debugCroppedImageBase64,
      );
    }

    final parsed = TFLiteLabelParser.parse(rawLabel);
    final diagnosisLabel =
        TFLiteLabelParser.canonicalDiseaseType(parsed.diseaseRaw);
    final content = tfliteDiagnosisContentBank[diagnosisLabel] ??
        tfliteDiagnosisContentBank[TFLiteLabelParser.unknownDiseaseRawLabel]!;
    final rawSpecies = parsed.species ?? 'Unknown plant';

    return PlantDiagnosisResult(
      plantCommonName: TFLiteSpeciesDisplay.commonName(rawSpecies),
      plantSpeciesLatin: TFLiteSpeciesDisplay.latinName(rawSpecies),
      diagnosisLabel: diagnosisLabel,
      isHealthy: diagnosisLabel == TFLiteLabelParser.healthyCanonicalLabel,
      confidence: confidence,
      severity: content.defaultSeverity,
      description: content.description,
      visualSymptoms: content.visualSymptoms,
      analyzedAt: DateTime.now(),
      debugTopPredictions: debugTopPredictions,
      debugCroppedImageBase64: debugCroppedImageBase64,
    );
  }
}

class _InferenceRequest {
  const _InferenceRequest({
    required this.interpreterAddress,
    required this.imageBytes,
    required this.inputWidth,
    required this.inputHeight,
    required this.outputLength,
  });

  final int interpreterAddress;
  final Uint8List imageBytes;
  final int inputWidth;
  final int inputHeight;
  final int outputLength;
}

/// Carries the raw scores plus an optional debug-only JPEG of exactly what
/// the model was fed back out of the background isolate.
class _InferenceOutput {
  const _InferenceOutput(this.scores, this.debugInputPreview);
  final List<double> scores;
  final Uint8List? debugInputPreview;
}

/// Runs on a background isolate: decode → fix EXIF orientation → centre
/// square → resize to the model input → classify. Top-level function:
/// required by [compute].
_InferenceOutput _decodeAndInfer(_InferenceRequest request) {
  final decoded = img_lib.decodeImage(request.imageBytes);
  if (decoded == null) {
    throw const FormatException('Could not decode image bytes.');
  }
  // Camera files often store rotation as an EXIF tag rather than rotated
  // pixels; without baking it in, the model would see a sideways photo.
  final oriented = img_lib.bakeOrientation(decoded);

  // Scan photos arrive already cropped to the ScanFrame square
  // (ImageStorageService), which reproduces preprocessing.json's "shorter
  // side → 256, centre-crop 224" — so no further trim here, or the model
  // would see less than the camera overlay marked. The centre square is a
  // no-op for those photos and only matters for any non-square input.
  final side = math.min(oriented.width, oriented.height);
  final square = img_lib.copyCrop(
    oriented,
    x: (oriented.width - side) ~/ 2,
    y: (oriented.height - side) ~/ 2,
    width: side,
    height: side,
  );
  final cropped = img_lib.copyResize(
    square,
    width: request.inputWidth,
    height: request.inputHeight,
    interpolation: img_lib.Interpolation.linear,
  );

  Uint8List? debugInputPreview;
  if (kDebugMode) {
    debugInputPreview =
        Uint8List.fromList(img_lib.encodeJpg(cropped, quality: 70));
  }

  // Raw 0–255 RGB floats, NOT divided by 255 — the model normalizes
  // internally (preprocessing.json). Rescaling here would silently wreck
  // every prediction without throwing any error.
  final inputMatrix = List.generate(
    request.inputHeight,
    (y) => List.generate(request.inputWidth, (x) {
      final pixel = cropped.getPixel(x, y);
      return [pixel.r.toDouble(), pixel.g.toDouble(), pixel.b.toDouble()];
    }),
  );

  final interpreter = Interpreter.fromAddress(request.interpreterAddress);
  final output = [List<double>.filled(request.outputLength, 0.0)];
  interpreter.run([inputMatrix], output);
  return _InferenceOutput(output.first, debugInputPreview);
}
