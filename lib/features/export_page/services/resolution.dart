/// Supported export resolutions
class ExportResolution {
  final String name;
  final int width;
  final int height;
  final String label;

  const ExportResolution({
    required this.name,
    required this.width,
    required this.height,
    required this.label,
  });

  /// Get aspect ratio
  double get aspectRatio => width / height;

  /// Get total pixels
  int get totalPixels => width * height;

  /// Get megapixels
  double get megapixels => totalPixels / 1000000;

  @override
  String toString() => label;

  /// Standard resolution presets up to 16K
  static const List<ExportResolution> presets = [
    // HD
    ExportResolution(
      name: '720p',
      width: 1280,
      height: 720,
      label: 'HD (1280×720)',
    ),
    // Full HD
    ExportResolution(
      name: '1080p',
      width: 1920,
      height: 1080,
      label: 'Full HD (1920×1080)',
    ),
    // 2K
    ExportResolution(
      name: '2K',
      width: 2560,
      height: 1440,
      label: '2K (2560×1440)',
    ),
    // 4K UHD
    ExportResolution(
      name: '4K',
      width: 3840,
      height: 2160,
      label: '4K UHD (3840×2160)',
    ),
    // 8K UHD
    ExportResolution(
      name: '8K',
      width: 7680,
      height: 4320,
      label: '8K UHD (7680×4320)',
    ),
    // 16K
    ExportResolution(
      name: '16K',
      width: 15360,
      height: 8640,
      label: '16K (15360×8640)',
    ),
  ];

  /// Square resolutions
  static const List<ExportResolution> squarePresets = [
    ExportResolution(
      name: '720p_square',
      width: 720,
      height: 720,
      label: 'Square HD (720×720)',
    ),
    ExportResolution(
      name: '1080p_square',
      width: 1080,
      height: 1080,
      label: 'Square Full HD (1080×1080)',
    ),
    ExportResolution(
      name: '2K_square',
      width: 1440,
      height: 1440,
      label: 'Square 2K (1440×1440)',
    ),
    ExportResolution(
      name: '4K_square',
      width: 2160,
      height: 2160,
      label: 'Square 4K (2160×2160)',
    ),
    ExportResolution(
      name: '8K_square',
      width: 4320,
      height: 4320,
      label: 'Square 8K (4320×4320)',
    ),
    ExportResolution(
      name: '16K_square',
      width: 8640,
      height: 8640,
      label: 'Square 16K (8640×8640)',
    ),
  ];

  /// Get all resolutions for a given aspect ratio
  static List<ExportResolution> getResolutionsForAspectRatio(double aspectRatio) {
    // Check if it's approximately square (1:1)
    if ((aspectRatio - 1.0).abs() < 0.1) {
      return squarePresets;
    }
    // Default to widescreen (16:9)
    return presets;
  }
}
