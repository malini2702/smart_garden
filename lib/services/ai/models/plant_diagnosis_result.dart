/// Diagnosis severity produced by [AIService.analyzeImage] — see
/// MODEL_INTEGRATION.md §3. Named to match `ScanSeverity`
/// (features/scan_history/domain/entities/scan.dart) so a
/// [PlantDiagnosisResult] maps onto a persisted `Scan` with no translation
/// table.
enum DiagnosisSeverity { none, mild, moderate, severe }

/// The single data shape produced by every `AIService` implementation —
/// pure Dart, no Flutter/DB imports (PROJECT_SPEC.md §3 domain rule).
/// Extend-only after Phase 7 — see MODEL_INTEGRATION.md §3.
class PlantDiagnosisResult {
  const PlantDiagnosisResult({
    required this.plantCommonName,
    this.plantSpeciesLatin,
    required this.diagnosisLabel,
    required this.isHealthy,
    required this.confidence,
    required this.severity,
    required this.description,
    required this.visualSymptoms,
    required this.analyzedAt,
    this.debugTopPredictions,
    this.debugCroppedImageBase64,
  });

  final String plantCommonName;
  final String? plantSpeciesLatin;
  final String diagnosisLabel;
  final bool isHealthy;

  /// 0.0-1.0
  final double confidence;
  final DiagnosisSeverity severity;
  final String description;
  final List<String> visualSymptoms;
  final DateTime analyzedAt;

  /// Debug-build-only diagnostic: the raw classifier's top few
  /// (label, confidence) pairs as pre-formatted display strings, regardless
  /// of which one crossed `TFLiteAIService`'s uncertainty threshold. Always
  /// null from `MockAIService` and from any `TFLiteAIService` result built
  /// in a release build (kDebugMode-gated at the call site) — exists purely
  /// to diagnose real-device misclassification reports without needing a
  /// connected debugger; never read by any non-debug UI or persisted logic.
  final List<String>? debugTopPredictions;

  /// Debug-build-only diagnostic: a small base64-encoded JPEG of exactly
  /// the cropped region `TFLiteAIService` fed to the classifier (after the
  /// leaf-detector + padding step), so a misclassification report can show
  /// *what the model actually saw* — e.g. a crop that's still mostly
  /// background — not just its output. Same null-everywhere-except-debug-
  /// TFLite contract as [debugTopPredictions].
  final String? debugCroppedImageBase64;

  PlantDiagnosisResult copyWith({DateTime? analyzedAt}) {
    return PlantDiagnosisResult(
      plantCommonName: plantCommonName,
      plantSpeciesLatin: plantSpeciesLatin,
      diagnosisLabel: diagnosisLabel,
      isHealthy: isHealthy,
      confidence: confidence,
      severity: severity,
      description: description,
      visualSymptoms: visualSymptoms,
      analyzedAt: analyzedAt ?? this.analyzedAt,
      debugTopPredictions: debugTopPredictions,
      debugCroppedImageBase64: debugCroppedImageBase64,
    );
  }

  /// For `scans.raw_result_json` (PROJECT_SPEC.md §5) — full serialized
  /// result kept alongside the flattened columns for replay/debug.
  Map<String, Object?> toJson() => {
        'plantCommonName': plantCommonName,
        'plantSpeciesLatin': plantSpeciesLatin,
        'diagnosisLabel': diagnosisLabel,
        'isHealthy': isHealthy,
        'confidence': confidence,
        'severity': severity.name,
        'description': description,
        'visualSymptoms': visualSymptoms,
        'analyzedAt': analyzedAt.toIso8601String(),
        'debugTopPredictions': debugTopPredictions,
        'debugCroppedImageBase64': debugCroppedImageBase64,
      };

  factory PlantDiagnosisResult.fromJson(Map<String, Object?> json) {
    return PlantDiagnosisResult(
      plantCommonName: json['plantCommonName']! as String,
      plantSpeciesLatin: json['plantSpeciesLatin'] as String?,
      diagnosisLabel: json['diagnosisLabel']! as String,
      isHealthy: json['isHealthy']! as bool,
      confidence: (json['confidence']! as num).toDouble(),
      severity: DiagnosisSeverity.values.byName(json['severity']! as String),
      description: json['description']! as String,
      visualSymptoms: (json['visualSymptoms']! as List).cast<String>(),
      analyzedAt: DateTime.parse(json['analyzedAt']! as String),
      debugTopPredictions:
          (json['debugTopPredictions'] as List?)?.cast<String>(),
      debugCroppedImageBase64: json['debugCroppedImageBase64'] as String?,
    );
  }
}
