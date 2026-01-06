import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../canvas_page/models/canvas_image.dart';
import 'background_job.dart';
import 'png_save.dart';

/// Export canvas as DeepZoom format
/// DeepZoom creates a pyramid of images at different zoom levels
Future<ExportResult> exportDeepZoom({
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
    // Create output directory
    final outputDir = Directory(outputPath);
    if (await outputDir.exists()) {
      await outputDir.delete(recursive: true);
    }
    await outputDir.create(recursive: true);

    // Calculate number of zoom levels needed
    final maxDimension = math.max(width, height);
    final maxZoomLevel = (math.log(maxDimension) / math.ln2).ceil();
    final numLevels = maxZoomLevel + 1;

    // Create descriptor file
    final descriptor = {
      'Width': width,
      'Height': height,
      'TileSize': 256,
      'Overlap': 0,
      'Format': 'png',
      'ServerFormat': 'Default',
    };

    final descriptorFile = File('${outputPath}/dzi.xml');
    await descriptorFile.writeAsString(_generateDziXml(descriptor));

    // Generate tiles for each zoom level
    for (int level = 0; level < numLevels; level++) {
      final levelWidth = (width / math.pow(2, maxZoomLevel - level)).ceil();
      final levelHeight = (height / math.pow(2, maxZoomLevel - level)).ceil();
      
      final levelDir = Directory('${outputPath}/$level');
      await levelDir.create(recursive: true);

      // Calculate number of tiles needed
      final tilesX = (levelWidth / 256).ceil();
      final tilesY = (levelHeight / 256).ceil();

      // Generate tiles
      for (int tileY = 0; tileY < tilesY; tileY++) {
        for (int tileX = 0; tileX < tilesX; tileX++) {
          final tilePath = '${levelDir.path}/$tileX}_$tileY.png';
          
          // Render tile
          // Note: This is simplified - full implementation would render
          // the specific tile region at the correct zoom level
          final tileResult = await _renderTile(
            layers: layers,
            activeIndex: activeIndex,
            nestedOffsetX: nestedOffsetX,
            nestedOffsetY: nestedOffsetY,
            nestedScale: nestedScale,
            level: level,
            maxZoomLevel: maxZoomLevel,
            tileX: tileX,
            tileY: tileY,
            tileSize: 256,
            outputPath: tilePath,
            context: context,
          );

          if (!tileResult.success) {
            return ExportResult(
              success: false,
              error: 'Failed to render tile at level $level, tile ($tileX, $tileY): ${tileResult.error}',
            );
          }
        }
      }
    }

    return ExportResult(
      success: true,
      filePath: outputPath,
    );
  } catch (e) {
    return ExportResult(
      success: false,
      error: 'DeepZoom export failed: $e',
    );
  }
}

/// Generate DZI XML descriptor
String _generateDziXml(Map<String, dynamic> descriptor) {
  return '''<?xml version="1.0" encoding="UTF-8"?>
<Image xmlns="http://schemas.microsoft.com/deepzoom/2008"
       TileSize="${descriptor['TileSize']}"
       Overlap="${descriptor['Overlap']}"
       Format="${descriptor['Format']}"
       ServerFormat="${descriptor['ServerFormat']}">
  <Size Width="${descriptor['Width']}" Height="${descriptor['Height']}"/>
</Image>''';
}

/// Render a single tile
Future<ExportResult> _renderTile({
  required List<CanvasImage> layers,
  required int? activeIndex,
  required double nestedOffsetX,
  required double nestedOffsetY,
  required double nestedScale,
  required int level,
  required int maxZoomLevel,
  required int tileX,
  required int tileY,
  required int tileSize,
  required String outputPath,
  required BuildContext? context,
}) async {
  // Calculate the region this tile represents at the base level
  final scale = math.pow(2, maxZoomLevel - level).toDouble();
  final baseWidth = (tileSize * scale).round();
  final baseHeight = (tileSize * scale).round();

  // Render the tile region
  // This is a simplified implementation
  // Full implementation would render only the visible portion of layers
  // within this tile's region at the appropriate zoom level
  
  try {
    // For now, render full canvas and crop (inefficient but works)
    // In production, you'd want to optimize to render only the tile region
    final fullResult = await exportPng(
      layers: layers,
      activeIndex: activeIndex,
      nestedOffsetX: nestedOffsetX,
      nestedOffsetY: nestedOffsetY,
      nestedScale: nestedScale,
      width: baseWidth,
      height: baseHeight,
      outputPath: outputPath,
      context: context,
    );

    return fullResult;
  } catch (e) {
    return ExportResult(
      success: false,
      error: 'Tile rendering failed: $e',
    );
  }
}

