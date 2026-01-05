import 'package:flutter/material.dart';

/// Model representing an image layer on the canvas.
class CanvasImage {
  String assetPath;

  /// Top-left position of the image on the canvas.
  Offset position;

  /// Scale multiplier (1.0 = original size).
  double scale;

  /// Rotation in radians.
  double rotation;
 
  /// Whether the layer can be scaled/rotated. The first added image is typically false.
  bool resizable;
 
  /// Border shape applied to this layer.
  BorderShape borderShape;
  double borderWidth;
  Color borderColor;

  /// Optional freehand mask defined as normalized points (0..1) relative to image bbox.
  List<Offset>? maskPoints;
 
  /// When true, render the image preserving its intrinsic aspect ratio inside the canvas area.
  /// Used for images produced by destructive crop so the canvas shows the exact cropped aspect.
  bool preserveAspect;
 
  /// Per-layer nested position/scale used for deep-zoom nesting (0..1 offsets and scale multiplier).
  /// These allow each layer to have its own nested offset/scale instead of using a global value.
  double nestedOffsetX;
  double nestedOffsetY;
  double nestedScale;
  double nestedScaleX;
  double nestedScaleY;
 
  /// If the layer has been destructively cropped, this stores the original image path
  /// so re-opening the crop editor shows the original source for re-cropping.
  String? originalAssetPath;

  CanvasImage({
    required this.assetPath,
    this.position = const Offset(100, 100),
    this.scale = 1.0,
    this.rotation = 0.0,
    this.resizable = true,
    this.borderShape = BorderShape.none,
    this.borderWidth = 3.0,
    this.borderColor = const Color(0xFFFFFFFF),
    this.maskPoints,
    this.preserveAspect = false,
    this.originalAssetPath,
    this.nestedOffsetX = 0.5,
    this.nestedOffsetY = 0.5,
    this.nestedScale = 0.35,
    this.nestedScaleX = 0.35,
    this.nestedScaleY = 0.35,
  });
}

/// Supported border shapes.
enum BorderShape { none, rectangle, square, circle, ellipse, roundedRectangle, triangle, star, hexagon, pentagon, heart }
 

