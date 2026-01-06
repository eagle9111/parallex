import 'package:flutter/material.dart';
import '../../canvas_page/models/canvas_image.dart';
import 'background_job.dart';
import 'png_save.dart';

/// Export canvas as JPG
/// Note: Currently exports as PNG due to Flutter limitations
/// For true JPG, add the `image` package
Future<ExportResult> exportJpg({
  required List<CanvasImage> layers,
  required int? activeIndex,
  required double nestedOffsetX,
  required double nestedOffsetY,
  required double nestedScale,
  required int width,
  required int height,
  required String outputPath,
  int quality = 95,
  required BuildContext? context,
}) async {
  // For now, use PNG export and rename
  // TODO: Implement proper JPG encoding using image package
  final result = await exportPng(
    layers: layers,
    activeIndex: activeIndex,
    nestedOffsetX: nestedOffsetX,
    nestedOffsetY: nestedOffsetY,
    nestedScale: nestedScale,
    width: width,
    height: height,
    outputPath: outputPath.replaceAll('.jpg', '.png'),
    context: context,
  );

  if (result.success && result.filePath != null) {
    // Rename to .jpg (or keep as .png for now)
    // In production, convert PNG to JPG using image package
    return result;
  }

  return result;
}


