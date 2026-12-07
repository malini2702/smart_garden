import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img_lib;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/constants/scan_frame.dart';

/// Copies raw camera/gallery output into a stable app-sandbox path — see
/// PROJECT_SPEC.md §6 ("all images stay on-device"). Camera/gallery plugins
/// hand back a volatile temp/cache path the OS can clear at any time; every
/// feature that captures/picks a photo must route it through here before
/// treating the path as durable.
///
/// The stored copy is cropped to the [ScanFrame] square, so the saved photo
/// is exactly the area the model analyses and the camera overlay marks.
class ImageStorageService {
  Future<String> saveToSandbox(File sourceFile, {required String prefix}) async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final scansDirectory = Directory(p.join(documentsDirectory.path, 'scans'));
    if (!await scansDirectory.exists()) {
      await scansDirectory.create(recursive: true);
    }

    final fileName = '${prefix}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final destinationPath = p.join(scansDirectory.path, fileName);
    final cropped = await compute(cropToScanFrame, await sourceFile.readAsBytes());
    await File(destinationPath).writeAsBytes(cropped, flush: true);
    return destinationPath;
  }
}

/// Decodes, bakes EXIF orientation (camera files often store rotation as a
/// tag rather than rotated pixels), crops the centred [ScanFrame] square and
/// re-encodes as JPEG. Top-level so it can run via [compute].
Uint8List cropToScanFrame(Uint8List imageBytes) {
  final decoded = img_lib.decodeImage(imageBytes);
  if (decoded == null) {
    throw const FormatException('Could not decode image bytes.');
  }
  final oriented = img_lib.bakeOrientation(decoded);
  final side = (math.min(oriented.width, oriented.height) * ScanFrame.sideFraction)
      .round();
  final square = img_lib.copyCrop(
    oriented,
    x: (oriented.width - side) ~/ 2,
    y: (oriented.height - side) ~/ 2,
    width: side,
    height: side,
  );
  return img_lib.encodeJpg(square, quality: 95);
}
