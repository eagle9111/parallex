import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../../canvas_page/models/canvas_image.dart';
import 'background_job.dart';

/// Export canvas as PNG
/// Note: This requires a BuildContext with a mounted widget tree
Future<ExportResult> exportPng({
  required List<CanvasImage> layers,
  required int? activeIndex,
  required double nestedOffsetX,
  required double nestedOffsetY,
  required double nestedScale,
  required int width,
  required int height,
  required String outputPath,
  required BuildContext? context,
}) async {
  try {
    if (context == null || !context.mounted) {
      return ExportResult(
        success: false,
        error: 'Context is required for PNG export',
      );
    }

    // Note: Full rendering implementation requires integrating with the actual canvas rendering
    // For now, this is a simplified placeholder
    // TODO: Implement full canvas rendering using the same logic as upper_canvas.dart
    
    // Create a picture recorder to draw the canvas
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    
    // Draw layers (simplified - full implementation would use actual layer rendering)
    // For now, this is a placeholder that needs the actual rendering logic
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()..color = Colors.transparent,
    );
    
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);

    // Image is already created above

    // Convert to PNG bytes
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      image.dispose();
      return ExportResult(
        success: false,
        error: 'Failed to convert image to PNG bytes',
      );
    }

    final bytes = byteData.buffer.asUint8List();

    // Write to file
    final file = File(outputPath);
    await file.writeAsBytes(bytes);

    // Dispose image
    image.dispose();

    return ExportResult(
      success: true,
      filePath: outputPath,
    );
  } catch (e) {
    return ExportResult(
      success: false,
      error: 'PNG export failed: $e',
    );
  }
}

/// Widget for exporting canvas
class _ExportCanvasWidget extends StatelessWidget {
  final List<CanvasImage> layers;
  final int? activeIndex;
  final double nestedOffsetX;
  final double nestedOffsetY;
  final double nestedScale;
  final int width;
  final int height;

  const _ExportCanvasWidget({
    required this.layers,
    required this.activeIndex,
    required this.nestedOffsetX,
    required this.nestedOffsetY,
    required this.nestedScale,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    if (layers.isEmpty) {
      return Container(
        width: width.toDouble(),
        height: height.toDouble(),
        color: Colors.transparent,
      );
    }

    final activeLayer = activeIndex != null && activeIndex! >= 0 && activeIndex! < layers.length
        ? layers[activeIndex!]
        : layers.first;

    return Container(
      width: width.toDouble(),
      height: height.toDouble(),
      color: Colors.transparent,
      child: Stack(
        children: [
          // Render active layer
          _renderLayer(activeLayer, width.toDouble(), height.toDouble()),
          // Render nested layers if any
          if (activeIndex != null && activeIndex! + 1 < layers.length)
            _renderNestedLayer(
              layers[activeIndex! + 1],
              width.toDouble(),
              height.toDouble(),
            ),
        ],
      ),
    );
  }

  Widget _renderLayer(CanvasImage layer, double width, double height) {
    // Simplified rendering - in production, use the same logic as upper_canvas.dart
    return Positioned.fill(
      child: _LayerRenderer(
        layer: layer,
        width: width,
        height: height,
      ),
    );
  }

  Widget _renderNestedLayer(CanvasImage layer, double width, double height) {
    final nestedScaleX = layer.nestedScaleX;
    final nestedScaleY = layer.nestedScaleY;
    final childW = width * nestedScaleX;
    final childH = height * nestedScaleY;
    final childL = (width - childW) * nestedOffsetX;
    final childT = (height - childH) * nestedOffsetY;

    return Positioned(
      left: childL,
      top: childT,
      width: childW,
      height: childH,
      child: Transform.rotate(
        angle: layer.rotation,
        child: _LayerRenderer(
          layer: layer,
          width: childW,
          height: childH,
        ),
      ),
    );
  }
}

/// Layer renderer widget
class _LayerRenderer extends StatelessWidget {
  final CanvasImage layer;
  final double width;
  final double height;

  const _LayerRenderer({
    required this.layer,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    // This is a simplified version - full implementation should match upper_canvas.dart
    Widget imageWidget;
    if (layer.assetPath.startsWith('http')) {
      imageWidget = Image.network(
        layer.assetPath,
        width: width,
        height: height,
        fit: BoxFit.cover,
      );
    } else if (layer.assetPath.startsWith('/') || layer.assetPath.startsWith('file://')) {
      imageWidget = Image.file(
        File(layer.assetPath.startsWith('file://')
            ? layer.assetPath.replaceFirst('file://', '')
            : layer.assetPath),
        width: width,
        height: height,
        fit: BoxFit.cover,
      );
    } else {
      imageWidget = Image.asset(
        layer.assetPath,
        width: width,
        height: height,
        fit: BoxFit.cover,
      );
    }

    // Apply transforms
    return Transform.scale(
      scale: layer.scale,
      child: Transform.translate(
        offset: layer.position,
        child: imageWidget,
      ),
    );
  }
}

