import 'dart:convert';
import 'dart:io';
import '../../canvas_page/models/canvas_image.dart';
import 'background_job.dart';

/// Export canvas as JSON
Future<ExportResult> exportJson({
  required List<CanvasImage> layers,
  required int? activeIndex,
  required double nestedOffsetX,
  required double nestedOffsetY,
  required double nestedScale,
  required String outputPath,
}) async {
  try {
    final jsonData = {
      'version': '1.0',
      'layers': layers.map((layer) => _layerToJson(layer)).toList(),
      'activeIndex': activeIndex,
      'nestedOffsetX': nestedOffsetX,
      'nestedOffsetY': nestedOffsetY,
      'nestedScale': nestedScale,
      'exportedAt': DateTime.now().toIso8601String(),
    };

    final jsonString = const JsonEncoder.withIndent('  ').convert(jsonData);

    // Write to file
    final file = File(outputPath);
    await file.writeAsString(jsonString);

    return ExportResult(
      success: true,
      filePath: outputPath,
    );
  } catch (e) {
    return ExportResult(
      success: false,
      error: 'JSON export failed: $e',
    );
  }
}

/// Convert layer to JSON
Map<String, dynamic> _layerToJson(CanvasImage layer) {
  return {
    'assetPath': layer.assetPath,
    'position': {
      'dx': layer.position.dx,
      'dy': layer.position.dy,
    },
    'scale': layer.scale,
    'rotation': layer.rotation,
    'resizable': layer.resizable,
    'borderShape': layer.borderShape.name,
    'borderWidth': layer.borderWidth,
    'borderColor': {
      'value': layer.borderColor.value,
      'alpha': layer.borderColor.alpha,
      'red': layer.borderColor.red,
      'green': layer.borderColor.green,
      'blue': layer.borderColor.blue,
    },
    'maskPoints': layer.maskPoints?.map((point) {
      return {
        'dx': point.dx,
        'dy': point.dy,
      };
    }).toList(),
    'preserveAspect': layer.preserveAspect,
    'originalAssetPath': layer.originalAssetPath,
    'nestedOffsetX': layer.nestedOffsetX,
    'nestedOffsetY': layer.nestedOffsetY,
    'nestedScale': layer.nestedScale,
    'nestedScaleX': layer.nestedScaleX,
    'nestedScaleY': layer.nestedScaleY,
  };
}

