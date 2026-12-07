import 'package:flutter_test/flutter_test.dart';
import 'package:smart_garden_ai/services/ai/disease_scores.dart';

void main() {
  group('pickBestDisease', () {
    test('sums a disease across plants so it can beat a single label', () {
      final pick = pickBestDisease(
        ['Late Blight (Tomato)', 'Late Blight (Potato)', 'Rust (Aloe)'],
        [0.45, 0.24, 0.31],
      );

      expect(pick.disease, 'Late Blight');
      expect(pick.confidence, closeTo(0.69, 1e-9));
      expect(pick.labelIndex, 0);
    });

    test('keeps the most likely plant within the winning disease', () {
      final pick = pickBestDisease(
        ['Black Rot (Apple)', 'Black Rot (Grape)', 'Healthy (Grape)'],
        [0.30, 0.40, 0.30],
      );

      expect(pick.disease, 'Black Rot');
      expect(pick.labelIndex, 1);
    });

    test('merges healthy labels of every plant into one Healthy result', () {
      final pick = pickBestDisease(
        ['Healthy (Apple)', 'Healthy (Corn (Maize))', 'Scab (Apple)'],
        [0.25, 0.30, 0.45],
      );

      expect(pick.disease, 'Healthy');
      expect(pick.confidence, closeTo(0.55, 1e-9));
    });
  });
}
