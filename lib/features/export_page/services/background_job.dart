import 'dart:isolate';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import '../../canvas_page/models/canvas_image.dart';

/// Background export job data
class ExportJobData {
  final List<CanvasImage> layers;
  final int? activeIndex;
  final double nestedOffsetX;
  final double nestedOffsetY;
  final double nestedScale;
  final int width;
  final int height;
  final String format; // 'png', 'jpg', 'json', 'deepzoom'
  final String outputPath;
  final int? jpgQuality; // 1-100 for JPG

  ExportJobData({
    required this.layers,
    required this.activeIndex,
    required this.nestedOffsetX,
    required this.nestedOffsetY,
    required this.nestedScale,
    required this.width,
    required this.height,
    required this.format,
    required this.outputPath,
    this.jpgQuality,
  });

  Map<String, dynamic> toJson() {
    return {
      'layers': layers.map((l) => _layerToJson(l)).toList(),
      'activeIndex': activeIndex,
      'nestedOffsetX': nestedOffsetX,
      'nestedOffsetY': nestedOffsetY,
      'nestedScale': nestedScale,
      'width': width,
      'height': height,
      'format': format,
      'outputPath': outputPath,
      'jpgQuality': jpgQuality,
    };
  }

  static ExportJobData fromJson(Map<String, dynamic> json) {
    return ExportJobData(
      layers: (json['layers'] as List)
          .map((l) => _layerFromJson(l as Map<String, dynamic>))
          .toList(),
      activeIndex: json['activeIndex'] as int?,
      nestedOffsetX: (json['nestedOffsetX'] as num).toDouble(),
      nestedOffsetY: (json['nestedOffsetY'] as num).toDouble(),
      nestedScale: (json['nestedScale'] as num).toDouble(),
      width: json['width'] as int,
      height: json['height'] as int,
      format: json['format'] as String,
      outputPath: json['outputPath'] as String,
      jpgQuality: json['jpgQuality'] as int?,
    );
  }

  static Map<String, dynamic> _layerToJson(CanvasImage layer) {
    return {
      'assetPath': layer.assetPath,
      'position': {'dx': layer.position.dx, 'dy': layer.position.dy},
      'scale': layer.scale,
      'rotation': layer.rotation,
      'resizable': layer.resizable,
      'borderShape': layer.borderShape.name,
      'borderWidth': layer.borderWidth,
      'borderColor': layer.borderColor.value,
      'maskPoints': layer.maskPoints?.map((p) => {'dx': p.dx, 'dy': p.dy}).toList(),
      'preserveAspect': layer.preserveAspect,
      'originalAssetPath': layer.originalAssetPath,
      'nestedOffsetX': layer.nestedOffsetX,
      'nestedOffsetY': layer.nestedOffsetY,
      'nestedScale': layer.nestedScale,
      'nestedScaleX': layer.nestedScaleX,
      'nestedScaleY': layer.nestedScaleY,
    };
  }

  static CanvasImage _layerFromJson(Map<String, dynamic> json) {
    final layer = CanvasImage(
      assetPath: json['assetPath'] as String,
      position: Offset(
        (json['position'] as Map<String, dynamic>)['dx'] as double,
        (json['position'] as Map<String, dynamic>)['dy'] as double,
      ),
      scale: (json['scale'] as num).toDouble(),
      rotation: (json['rotation'] as num).toDouble(),
      resizable: json['resizable'] as bool? ?? true,
      borderShape: BorderShape.values.firstWhere(
        (e) => e.name == json['borderShape'],
        orElse: () => BorderShape.none,
      ),
      borderWidth: (json['borderWidth'] as num?)?.toDouble() ?? 3.0,
      borderColor: Color(json['borderColor'] as int? ?? 0xFFFFFFFF),
      preserveAspect: json['preserveAspect'] as bool? ?? false,
      originalAssetPath: json['originalAssetPath'] as String?,
    );

    if (json['maskPoints'] != null) {
      final pointsList = json['maskPoints'] as List;
      layer.maskPoints = pointsList.map((p) {
        final pointData = p as Map<String, dynamic>;
        return Offset(
          (pointData['dx'] as num).toDouble(),
          (pointData['dy'] as num).toDouble(),
        );
      }).toList();
    }

    if (json['nestedOffsetX'] != null) {
      layer.nestedOffsetX = (json['nestedOffsetX'] as num).toDouble();
    }
    if (json['nestedOffsetY'] != null) {
      layer.nestedOffsetY = (json['nestedOffsetY'] as num).toDouble();
    }
    if (json['nestedScale'] != null) {
      layer.nestedScale = (json['nestedScale'] as num).toDouble();
    }
    if (json['nestedScaleX'] != null) {
      layer.nestedScaleX = (json['nestedScaleX'] as num).toDouble();
    }
    if (json['nestedScaleY'] != null) {
      layer.nestedScaleY = (json['nestedScaleY'] as num).toDouble();
    }

    return layer;
  }
}

/// Export result
class ExportResult {
  final bool success;
  final String? filePath;
  final String? error;

  ExportResult({
    required this.success,
    this.filePath,
    this.error,
  });
}

/// Background export entry point
@pragma('vm:entry-point')
void backgroundExportEntryPoint(SendPort sendPort) async {
  final receivePort = ReceivePort();
  sendPort.send(receivePort.sendPort);

  await for (final message in receivePort) {
    if (message is Map<String, dynamic>) {
      try {
        final jobData = ExportJobData.fromJson(message);
        final result = await _processExport(jobData);
        sendPort.send(result);
      } catch (e) {
        sendPort.send(ExportResult(
          success: false,
          error: e.toString(),
        ));
      }
    }
  }
}

/// Process export in background isolate
Future<ExportResult> _processExport(ExportJobData jobData) async {
  try {
    switch (jobData.format) {
      case 'png':
        return await _exportPng(jobData);
      case 'jpg':
        return await _exportJpg(jobData);
      case 'json':
        return await _exportJson(jobData);
      case 'deepzoom':
        return await _exportDeepZoom(jobData);
      default:
        return ExportResult(
          success: false,
          error: 'Unsupported format: ${jobData.format}',
        );
    }
  } catch (e) {
    return ExportResult(
      success: false,
      error: e.toString(),
    );
  }
}

/// Export as PNG (placeholder - will be implemented in png_save.dart)
Future<ExportResult> _exportPng(ExportJobData jobData) async {
  // This will be implemented by png_save.dart
  return ExportResult(
    success: false,
    error: 'PNG export not yet implemented',
  );
}

/// Export as JPG (placeholder - will be implemented in jpg_save.dart)
Future<ExportResult> _exportJpg(ExportJobData jobData) async {
  // This will be implemented by jpg_save.dart
  return ExportResult(
    success: false,
    error: 'JPG export not yet implemented',
  );
}

/// Export as JSON (placeholder - will be implemented in json_save.dart)
Future<ExportResult> _exportJson(ExportJobData jobData) async {
  // This will be implemented by json_save.dart
  return ExportResult(
    success: false,
    error: 'JSON export not yet implemented',
  );
}

/// Export as DeepZoom (placeholder - will be implemented in deepzoom_save.dart)
Future<ExportResult> _exportDeepZoom(ExportJobData jobData) async {
  // This will be implemented by deepzoom_save.dart
  return ExportResult(
    success: false,
    error: 'DeepZoom export not yet implemented',
  );
}

/// Run export in background isolate
Future<ExportResult> runBackgroundExport(ExportJobData jobData) async {
  return await compute(_runExportInIsolate, jobData.toJson());
}

/// Isolate entry point for export
Future<ExportResult> _runExportInIsolate(Map<String, dynamic> json) async {
  final jobData = ExportJobData.fromJson(json);
  return await _processExport(jobData);
}

