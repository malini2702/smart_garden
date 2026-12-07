/// The square, centred on the photo, that the plant-disease model analyses.
/// Shared by the camera overlay that marks it and the storage step that crops
/// every scan photo to it, so what the user frames is exactly what is
/// analysed — and what Preview/Result/History show afterwards.
abstract final class ScanFrame {
  /// Side of the square as a fraction of the photo's shorter side. 224/256
  /// reproduces the current model's documented preprocessing (shorter side
  /// resized to 256, centre-crop 224 — MODEL_INTEGRATION.md §5); change it
  /// together with the model, never on its own.
  static const double sideFraction = 224 / 256;

  /// Gallery photos are downscaled to at most this on pick so the crop stays
  /// fast; still far above the 224px the model actually uses.
  static const double maxPickDimension = 1600;
}
