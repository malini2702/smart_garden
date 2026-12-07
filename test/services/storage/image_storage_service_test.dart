import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img_lib;
import 'package:smart_garden_ai/core/constants/scan_frame.dart';
import 'package:smart_garden_ai/services/storage/image_storage_service.dart';

void main() {
  group('cropToScanFrame', () {
    test('crops the centred ScanFrame square of a landscape photo', () {
      final source = img_lib.Image(width: 400, height: 300);
      final result = img_lib.decodeJpg(
        cropToScanFrame(img_lib.encodeJpg(source)),
      )!;

      final expectedSide = (300 * ScanFrame.sideFraction).round();
      expect(result.width, expectedSide);
      expect(result.height, expectedSide);
    });

    test('keeps the centre of the photo and drops the edges', () {
      // Left half red, right half blue: a centred square must contain both,
      // split down its middle.
      final source = img_lib.Image(width: 300, height: 600);
      for (var y = 0; y < source.height; y++) {
        for (var x = 0; x < source.width; x++) {
          source.setPixelRgb(x, y, x < 150 ? 255 : 0, 0, x < 150 ? 0 : 255);
        }
      }
      final result = img_lib.decodeJpg(
        cropToScanFrame(img_lib.encodeJpg(source, quality: 100)),
      )!;

      expect(result.width, result.height);
      final left = result.getPixel(5, result.height ~/ 2);
      final right = result.getPixel(result.width - 6, result.height ~/ 2);
      expect(left.r, greaterThan(200));
      expect(right.b, greaterThan(200));
    });

    test('rejects bytes that are not an image', () {
      expect(
        () => cropToScanFrame(Uint8List.fromList(List.filled(64, 7))),
        throwsFormatException,
      );
    });
  });
}
