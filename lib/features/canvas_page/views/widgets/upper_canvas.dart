import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:parallex/Theme/theme_extension.dart';
import 'package:parallex/features/canvas_page/services/canvas_ratio_mapper.dart';
import 'package:parallex/features/canvas_page/viewmodels/canvas_viewmodel.dart';
import 'package:parallex/features/canvas_page/models/canvas_image.dart';
import 'package:provider/provider.dart';

class UpperCanvas extends StatelessWidget {
  final int canvasCode;

  const UpperCanvas({
    super.key,
    required this.canvasCode,
  });

  @override
  Widget build(BuildContext context) {
    final aspectRatio = CanvasRatioMapper.toAspectRatio(canvasCode);
    final canvas = context.watch<CanvasController>();

    return Expanded(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              fit: FlexFit.loose,
              child: AspectRatio(
                aspectRatio: aspectRatio,
                child: Container(
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: canvas.hasLayers
                      ? (canvas.previewMode
                          ? _PreviewDeepZoomAll(canvas: canvas)
                          : _CanvasTwoLayers(canvas: canvas))
                      : const _CanvasPlaceholder(),
                ),
              ),
            ),

            // Thumbnail strip (hidden in preview)
            if (canvas.hasLayers && !canvas.previewMode)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: SizedBox(
                  height: 80,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    scrollDirection: Axis.horizontal,
                    itemCount: canvas.layers.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final layer = canvas.layers[index];
                      final isActive = canvas.activeIndex == index;
                      final isBackground = index == 0;
                      return GestureDetector(
                        onTap: () =>
                            context.read<CanvasController>().focusLayer(index),
                        onLongPress: () {
                          if (isBackground) {
                            // Background layer cannot be deleted or swapped
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Background layer cannot be modified'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                            return;
                          }
                          _showThumbnailMenu(context, index, canvas);
                        },
                        child: SizedBox(
                          width: 80,
                          height: 80,
                          child: Stack(
                            children: [
                              Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: isActive
                                        ? Theme.of(context).colorScheme.primary
                                        : (layer.borderShape != BorderShape.none
                                            ? layer.borderColor
                                            : Colors.transparent),
                                    width: isActive
                                        ? 3.0
                                        : (layer.borderShape != BorderShape.none
                                            ? layer.borderWidth.clamp(1.0, 4.0)
                                            : 0),
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: _buildThumbnail(layer),
                                ),
                              ),
                              // Delete button overlay (only for non-background layers)
                              if (!isBackground)
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: GestureDetector(
                                    onTap: () {
                                      context
                                          .read<CanvasController>()
                                          .removeLayerSafely(index);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Image removed'),
                                          duration: Duration(seconds: 1),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      width: 24,
                                      height: 24,
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Undo/Redo buttons removed per user request.

/// Canvas edit mode: show active layer full, and next layer nested (only one next)
class _CanvasTwoLayers extends StatefulWidget {
  final CanvasController canvas;

  const _CanvasTwoLayers({required this.canvas});

  @override
  State<_CanvasTwoLayers> createState() => _CanvasTwoLayersState();
}

class _CanvasTwoLayersState extends State<_CanvasTwoLayers> {
  double? _startNestedScaleX;
  double? _startNestedScaleY;
  Offset? _startNestedOffset;
  double? _startRotation;

  @override
  Widget build(BuildContext context) {
    final canvas = widget.canvas;
    final activeIndex =
        canvas.layers.indexOf(canvas.activeLayer ?? canvas.layers.first);
    if (activeIndex < 0 || activeIndex >= canvas.layers.length)
      return const SizedBox.shrink();

    final activeLayer = canvas.layers[activeIndex];
    final hasNext = activeIndex + 1 < canvas.layers.length;
    final nextLayerIndex = hasNext ? activeIndex + 1 : null;
    final nextLayer =
        nextLayerIndex != null ? canvas.layers[nextLayerIndex] : null;

    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final height = constraints.maxHeight;
      // Report the current rendered canvas size to the controller so other UI
      // (crop/mask sheets) can open with the same logical canvas dimensions.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.canvas.updateRenderedCanvasSize(Size(width, height));
      });
      final colors = Theme.of(context).colorScheme;

      final idx = activeIndex;
      final layer = idx >= 0 && idx < canvas.layers.length
          ? canvas.layers[idx]
          : null;
      final nestedScaleX = layer?.nestedScaleX ?? canvas.nestedScaleForIndex(idx);
      final nestedScaleY = layer?.nestedScaleY ?? canvas.nestedScaleForIndex(idx);
      final childW = width * nestedScaleX;
      final childH = height * nestedScaleY;
      final childL =
          (width - childW) * canvas.nestedOffsetXForIndex(activeIndex);
      final childT =
          (height - childH) * canvas.nestedOffsetYForIndex(activeIndex);

      return InteractiveViewer(
        minScale: 0.1,
        maxScale: 200,
        child: Stack(
          children: [
            // Active layer full size
            Positioned.fill(
              child: _renderLayer(activeLayer, width, height, colors),
            ),

            if (nextLayer != null)
              Positioned(
                left: childL,
                top: childT,
                width: childW,
                height: childH,
                child: GestureDetector(
                  onScaleStart: (details) {
                    final idx = activeIndex;
                    final layer = idx >= 0 && idx < canvas.layers.length
                        ? canvas.layers[idx]
                        : null;
                    _startNestedScaleX = layer?.nestedScaleX ?? canvas.nestedScaleForIndex(idx);
                    _startNestedScaleY = layer?.nestedScaleY ?? canvas.nestedScaleForIndex(idx);
                    _startNestedOffset = Offset(
                      canvas.nestedOffsetXForIndex(idx),
                      canvas.nestedOffsetYForIndex(idx),
                    );
                    _startRotation = nextLayer.rotation;
                    canvas.saveState();
                  },
                  onScaleUpdate: (details) {
                    if (_startNestedScaleX == null ||
                        _startNestedScaleY == null ||
                        _startNestedOffset == null ||
                        _startRotation == null) return;
                    // scale - preserve X and Y ratio
                    final idx = activeIndex;
                    final newScaleX =
                        (_startNestedScaleX! * details.scale).clamp(0.01, 2.0);
                    final newScaleY =
                        (_startNestedScaleY! * details.scale).clamp(0.01, 2.0);
                    canvas.setNestedScaleXYForLayer(idx, newScaleX, newScaleY);
                    // position - allow free positioning (no clamp) so images can be moved to edges and beyond
                    if (details.pointerCount == 1) {
                      final dx = details.focalPointDelta.dx / width;
                      final dy = details.focalPointDelta.dy / height;
                      canvas.setNestedOffsetForLayer(
                        idx,
                        canvas.nestedOffsetXForIndex(idx) + dx,
                        canvas.nestedOffsetYForIndex(idx) + dy,
                      );
                    }
                    // rotation of next layer
                    final newRot = _startRotation! + details.rotation;
                    canvas.updateLayerTransform(nextLayerIndex!,
                        rotation: newRot);
                  },
                  onScaleEnd: (_) {
                    _startNestedScaleX = null;
                    _startNestedScaleY = null;
                    _startNestedOffset = null;
                    _startRotation = null;
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      // Removed decorative shadow to avoid ghosting after crop.
                    ),
                    child: Transform.rotate(
                      angle: nextLayer.rotation,
                      child: _renderLayer(nextLayer, childW, childH, colors),
                    ),
                  ),
                ),
              ),

            if (nextLayer != null)
              Positioned(
                left: childL + childW / 2 - 70,
                top: childT + childH + 6,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Drag to move • Pinch/rotate to resize & rotate',
                    style: TextStyle(
                        color: colors.onSurface.withValues(alpha: 0.7),
                        fontSize: 10),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }
}

/// Preview mode: Deep zoom - all layers nested, massive zoom allowed
class _PreviewDeepZoomAll extends StatelessWidget {
  final CanvasController canvas;

  const _PreviewDeepZoomAll({required this.canvas});

  @override
  Widget build(BuildContext context) {
    final layers = canvas.layers;
    if (layers.isEmpty) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;

    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      final h = constraints.maxHeight;

      // Calculate how much zoom is needed to see the deepest layer.
      // With per-layer nested scales, total zoom = product of (1 / nestedScale_for_each_wrap).
      final totalLayers = layers.length;
      double zoomFactor = 1.0;
      for (int i = 0; i < totalLayers - 1; i++) {
        final s = (layers[i].nestedScaleX + layers[i].nestedScaleY) / 2;
        if (s > 0) zoomFactor *= (1.0 / s);
      }
      final maxZoomNeeded = totalLayers > 1 ? zoomFactor * 2.0 : 10.0;

      return InteractiveViewer(
        minScale: 0.5,
        maxScale: maxZoomNeeded.clamp(
            10.0, double.infinity), // Unlimited zoom for deep zoom
        child: SizedBox(
          width: w,
          height: h,
          child: _buildAllNestedLayers(
            layers: layers,
            width: w,
            height: h,
            colors: colors,
          ),
        ),
      );
    });
  }

  Widget _buildAllNestedLayers({
    required List<CanvasImage> layers,
    required double width,
    required double height,
    required ColorScheme colors,
  }) {
    if (layers.isEmpty) return const SizedBox.shrink();

    // When building nested layers use each layer's own nestedScale/offset values

    // Build iteratively from innermost to outermost
    Widget? content;

    // Start from the last layer (innermost)
    for (int i = layers.length - 1; i >= 0; i--) {
      final layer = layers[i];
      final child = _renderLayer(layer, width, height, colors);

      if (content == null) {
        // Innermost layer - just the image
        content = child;
      } else {
        // Wrap previous content as nested child using the current layer's nested settings.
        final layerScaleX = layer.nestedScaleX;
        final layerScaleY = layer.nestedScaleY;
        final layerOffsetX = layer.nestedOffsetX;
        final layerOffsetY = layer.nestedOffsetY;
        final childW = width * layerScaleX;
        final childH = height * layerScaleY;
        final childL = (width - childW) * layerOffsetX;
        final childT = (height - childH) * layerOffsetY;

        content = Stack(
          children: [
            // Current layer fills the space
            Positioned.fill(child: child),
            // Previous content (inner layers) nested inside
            Positioned(
              left: childL,
              top: childT,
              width: childW,
              height: childH,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Transform.rotate(
                    angle: layers[i + 1].rotation,
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: width,
                        height: height,
                        child: content,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      }
    }

    return content ?? const SizedBox.shrink();
  }
}

/// Image rendering with border shapes and optional mask
Widget _renderLayer(
    CanvasImage layer, double width, double height, ColorScheme colors) {
  Widget baseImage;
  // If this layer requests preserving aspect (e.g. cropped asset), render the image
  // centered while preserving its intrinsic aspect ratio (BoxFit.contain) so the
  // canvas shows the exact cropped shape the user created.
  if (layer.preserveAspect) {
    if (layer.assetPath.startsWith('http')) {
      baseImage = SizedBox(
        width: width,
        height: height,
        child: FittedBox(
            fit: BoxFit.contain, child: Image.network(layer.assetPath)),
      );
    } else if (layer.assetPath.startsWith('/') ||
        layer.assetPath.startsWith('file://')) {
      baseImage = SizedBox(
        width: width,
        height: height,
        child: FittedBox(
            fit: BoxFit.contain, child: Image.file(File(layer.assetPath))),
      );
    } else {
      baseImage = SizedBox(
        width: width,
        height: height,
        child:
            FittedBox(fit: BoxFit.contain, child: Image.asset(layer.assetPath)),
      );
    }
  } else {
    if (layer.assetPath.startsWith('http')) {
      baseImage = Image.network(layer.assetPath,
          width: width, height: height, fit: BoxFit.cover);
    } else if (layer.assetPath.startsWith('/') ||
        layer.assetPath.startsWith('file://')) {
      baseImage = Image.file(File(layer.assetPath),
          width: width, height: height, fit: BoxFit.cover);
    } else {
      baseImage = Image.asset(layer.assetPath,
          width: width, height: height, fit: BoxFit.cover);
    }
  }

  Widget clipped = baseImage;

  // Apply mask first
  if (layer.maskPoints != null && layer.maskPoints!.isNotEmpty) {
    final normalized = layer.maskPoints!;

    // If the image preserves its aspect, the visible image may be letterboxed inside
    // the full canvas. To map 0..1 points correctly we must apply the clip to the
    // intrinsic image widget (inside a FittedBox). For non-preserveAspect images
    // the image fills the full area so we can map against the full width/height.
    if (layer.preserveAspect) {
      Widget intrinsicImage;
      if (layer.assetPath.startsWith('http')) {
        intrinsicImage = Image.network(layer.assetPath);
      } else if (layer.assetPath.startsWith('/') ||
          layer.assetPath.startsWith('file://')) {
        intrinsicImage = Image.file(File(layer.assetPath));
      } else {
        intrinsicImage = Image.asset(layer.assetPath);
      }

      // Ensure normalized mask points (0..1) map to the same coordinate space used
      // when the user drew the mask. Wrap the image in a FittedBox but apply the
      // ClipPath and border painter at the outer SizedBox level so the clipper and
      // painter receive the full canvas size (width/height) — this keeps the
      // normalization consistent between the mask-draw sheet and canvas rendering.
      clipped = SizedBox(
        width: width,
        height: height,
        child: Stack(
          children: [
            ClipPath(
              clipper: _SimpleNormalizedClipper(normalized),
              // FittedBox constrained by the SizedBox keeps aspect (BoxFit.contain)
              child: FittedBox(fit: BoxFit.contain, child: intrinsicImage),
            ),
            Positioned.fill(
              child: CustomPaint(
                painter: _SimpleNormalizedBorderPainter(
                  normalized: normalized,
                  color: layer.borderColor,
                  strokeWidth: layer.borderWidth,
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      // Image fills the whole layer - map normalized points to full width/height.
      clipped = Stack(
        children: [
          ClipPath(
            clipper: _SimpleNormalizedClipper(normalized),
            child: SizedBox(width: width, height: height, child: baseImage),
          ),
          // Draw the border on top (full size)
          Positioned.fill(
            child: CustomPaint(
              painter: _SimpleNormalizedBorderPainter(
                normalized: normalized,
                color: layer.borderColor,
                strokeWidth: layer.borderWidth,
              ),
            ),
          ),
        ],
      );
    }
  } else {
    // Apply border shape clip. Ensure circle uses a square bounding box so it becomes a true circle,
    // not an oval when the canvas aspect ratio isn't 1:1.
    switch (layer.borderShape) {
      case BorderShape.circle:
        final side = math.min(width, height);
        clipped = Center(
          child: SizedBox(
            width: side,
            height: side,
            child: ClipOval(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(width: width, height: height, child: baseImage),
              ),
            ),
          ),
        );
        break;
      case BorderShape.ellipse:
        // Full-bounds oval (may be elongated)
        clipped = ClipOval(
            child: SizedBox(width: width, height: height, child: baseImage));
        break;
      case BorderShape.star:
        clipped = ClipPath(clipper: _StarClipper(), child: baseImage);
        break;
      case BorderShape.hexagon:
        clipped = ClipPath(clipper: _PolygonClipper(6), child: baseImage);
        break;
      case BorderShape.pentagon:
        clipped = ClipPath(clipper: _PolygonClipper(5), child: baseImage);
        break;
      case BorderShape.heart:
        clipped = ClipPath(clipper: _HeartClipper(), child: baseImage);
        break;
      case BorderShape.roundedRectangle:
        clipped = ClipRRect(
            borderRadius: BorderRadius.circular(18), child: baseImage);
        break;
      case BorderShape.triangle:
        clipped = ClipPath(clipper: _TriangleClipper(), child: baseImage);
        break;
      case BorderShape.square:
        final side = width < height ? width : height;
        clipped = Center(
            child: SizedBox(
                width: side, height: side, child: ClipRect(child: baseImage)));
        break;
      case BorderShape.rectangle:
        clipped = ClipRRect(
            borderRadius: BorderRadius.circular(10), child: baseImage);
        break;
      case BorderShape.none:
        clipped = baseImage;
        break;
    }
  }

  // Border overlay if any.
  // Skip adding the overlay if a mask is present because masked areas already draw their own border.
  if (layer.maskPoints == null &&
      layer.borderShape != BorderShape.none &&
      layer.borderWidth > 0) {
    if (layer.borderShape == BorderShape.circle) {
      final side = math.min(width, height);
      return Center(
        child: SizedBox(
          width: side,
          height: side,
          child: Stack(
            children: [
              // The clipped image (already centered & square for circle case)
              Positioned.fill(child: clipped),
              // Circle border matching the clip
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: layer.borderColor, width: layer.borderWidth),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (layer.borderShape == BorderShape.square) {
      final side = math.min(width, height);
      return Center(
        child: SizedBox(
          width: side,
          height: side,
          child: Stack(
            children: [
              Positioned.fill(child: clipped),
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: layer.borderColor, width: layer.borderWidth),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    // Ellipse border: draw full-bounds oval
    if (layer.borderShape == BorderShape.ellipse) {
      return Center(
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            children: [
              Positioned.fill(child: clipped),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _OvalBorderPainter(
                        color: layer.borderColor,
                        strokeWidth: layer.borderWidth),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (layer.borderShape == BorderShape.star) {
      return Stack(
        children: [
          Positioned.fill(child: clipped),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _StarBorderPainter(
                    color: layer.borderColor, strokeWidth: layer.borderWidth),
              ),
            ),
          ),
        ],
      );
    }

    if (layer.borderShape == BorderShape.hexagon) {
      return Stack(
        children: [
          Positioned.fill(child: clipped),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _PolygonBorderPainter(
                    sides: 6,
                    color: layer.borderColor,
                    strokeWidth: layer.borderWidth),
              ),
            ),
          ),
        ],
      );
    }

    if (layer.borderShape == BorderShape.pentagon) {
      return Stack(
        children: [
          Positioned.fill(child: clipped),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _PolygonBorderPainter(
                    sides: 5,
                    color: layer.borderColor,
                    strokeWidth: layer.borderWidth),
              ),
            ),
          ),
        ],
      );
    }

    if (layer.borderShape == BorderShape.heart) {
      return Stack(
        children: [
          Positioned.fill(child: clipped),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _HeartBorderPainter(
                    color: layer.borderColor, strokeWidth: layer.borderWidth),
              ),
            ),
          ),
        ],
      );
    }

    // Rounded rectangle border
    if (layer.borderShape == BorderShape.roundedRectangle) {
      return Stack(
        children: [
          Positioned.fill(child: clipped),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _RoundedRectBorderPainter(
                    color: layer.borderColor,
                    strokeWidth: layer.borderWidth,
                    radius: 18),
              ),
            ),
          ),
        ],
      );
    }

    // Triangle border: draw path matching clipped triangle
    if (layer.borderShape == BorderShape.triangle) {
      return Stack(
        children: [
          Positioned.fill(child: clipped),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _TriangleBorderPainter(
                    color: layer.borderColor, strokeWidth: layer.borderWidth),
              ),
            ),
          ),
        ],
      );
    }

    // Rectangle border (default): draw over full image area
    return Stack(
      children: [
        Positioned.fill(child: clipped),
        Positioned.fill(
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(
                    color: layer.borderColor, width: layer.borderWidth),
                borderRadius: layer.borderShape == BorderShape.rectangle
                    ? BorderRadius.circular(10)
                    : null,
              ),
            ),
          ),
        ),
      ],
    );
  }

  return clipped;
}

Widget _buildImageWidget(String path, double width, double height) {
  if (path.startsWith('http')) {
    return Image.network(path, width: width, height: height, fit: BoxFit.cover);
  } else if (path.startsWith('/') || path.startsWith('file://')) {
    return Image.file(File(path),
        width: width, height: height, fit: BoxFit.cover);
  } else {
    return Image.asset(path, width: width, height: height, fit: BoxFit.cover);
  }
}

/// Simplified Clipper: Maps 0..1 points to full size W..H
class _SimpleNormalizedClipper extends CustomClipper<Path> {
  final List<Offset> normalized;

  _SimpleNormalizedClipper(this.normalized);

  @override
  Path getClip(Size size) {
    final path = Path();
    if (normalized.isEmpty) return path;

    // Map 0..1 directly to 0..width/height
    path.moveTo(
        normalized.first.dx * size.width, normalized.first.dy * size.height);

    for (var i = 1; i < normalized.length; i++) {
      path.lineTo(
          normalized[i].dx * size.width, normalized[i].dy * size.height);
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _SimpleNormalizedClipper oldClipper) =>
      oldClipper.normalized != normalized;
}

/// Simplified Border Painter
class _SimpleNormalizedBorderPainter extends CustomPainter {
  final List<Offset> normalized;
  final Color color;
  final double strokeWidth;

  _SimpleNormalizedBorderPainter({
    required this.normalized,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (normalized.isEmpty || strokeWidth <= 0 || color == Colors.transparent)
      return;

    final path = Path();
    path.moveTo(
        normalized.first.dx * size.width, normalized.first.dy * size.height);

    for (var i = 1; i < normalized.length; i++) {
      path.lineTo(
          normalized[i].dx * size.width, normalized[i].dy * size.height);
    }
    path.close();

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SimpleNormalizedBorderPainter oldDelegate) {
    return oldDelegate.normalized != normalized ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class _OvalBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  _OvalBorderPainter({required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawOval(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _OvalBorderPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}

class _RoundedRectBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double radius;
  _RoundedRectBorderPainter(
      {required this.color, required this.strokeWidth, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height), Radius.circular(radius));
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _RoundedRectBorderPainter old) =>
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.radius != radius;
}

class _TriangleBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  _TriangleBorderPainter({required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final path = Path();
    path.moveTo(size.width / 2, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _TriangleBorderPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}

class _TriangleClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(size.width / 2, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _TriangleClipper oldClipper) => false;
}

class _StarClipper extends CustomClipper<Path> {
  final int points = 5;

  @override
  Path getClip(Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final outer = math.min(cx, cy);
    final inner = outer * 0.5;
    final path = Path();
    for (int i = 0; i < points * 2; i++) {
      final angle = (i * math.pi) / points;
      final r = i.isEven ? outer : inner;
      final x = cx + r * math.cos(angle - math.pi / 2);
      final y = cy + r * math.sin(angle - math.pi / 2);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _StarClipper oldClipper) => false;
}

class _PolygonClipper extends CustomClipper<Path> {
  final int sides;
  _PolygonClipper(this.sides);

  @override
  Path getClip(Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(cx, cy);
    final path = Path();
    for (int i = 0; i < sides; i++) {
      final angle = (2 * math.pi * i) / sides - math.pi / 2;
      final x = cx + r * math.cos(angle);
      final y = cy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _PolygonClipper oldClipper) => false;
}

class _HeartClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    path.moveTo(w / 2, h * 0.85);
    path.cubicTo(-w * 0.15, h * 0.4, w * 0.25, -h * 0.1, w / 2, h * 0.25);
    path.cubicTo(w * 0.75, -h * 0.1, w * 1.15, h * 0.4, w / 2, h * 0.85);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _HeartClipper oldClipper) => false;
}

class _StarBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  _StarBorderPainter({required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final clip = _StarClipper().getClip(size);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawPath(clip, paint);
  }

  @override
  bool shouldRepaint(covariant _StarBorderPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}

class _PolygonBorderPainter extends CustomPainter {
  final int sides;
  final Color color;
  final double strokeWidth;
  _PolygonBorderPainter(
      {required this.sides, required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final path = _PolygonClipper(sides).getClip(size);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PolygonBorderPainter old) =>
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.sides != sides;
}

class _HeartBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  _HeartBorderPainter({required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final path = _HeartClipper().getClip(size);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HeartBorderPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}

class _CanvasPlaceholder extends StatelessWidget {
  const _CanvasPlaceholder();

  @override
  Widget build(BuildContext context) {
    final appColors = Theme.of(context).extension<AppColorsExtension>()!.colors;
    final color = appColors.textColor.withValues(alpha: 0.6);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.photo_size_select_large_outlined, size: 48, color: color),
          const SizedBox(height: 12),
          Text(
            "Add images to create\na Deep Zoom effect",
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w500, color: color),
          ),
        ],
      ),
    );
  }
}

Widget _buildThumbnail(CanvasImage layer) {
  Widget child;
  if (layer.assetPath.startsWith('http')) {
    child = Image.network(layer.assetPath,
        width: 80, height: 80, fit: BoxFit.cover);
  } else if (layer.assetPath.startsWith('/') ||
      layer.assetPath.startsWith('file://')) {
    child = Image.file(File(layer.assetPath),
        width: 80, height: 80, fit: BoxFit.cover);
  } else {
    child =
        Image.asset(layer.assetPath, width: 80, height: 80, fit: BoxFit.cover);
  }

  return SizedBox(width: 80, height: 80, child: child);
}

void _showThumbnailMenu(BuildContext context, int index, CanvasController canvas) {
  showModalBottomSheet(
    context: context,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Layer Options',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              // Delete option
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Delete'),
                subtitle: const Text('Remove this image from canvas'),
                onTap: () {
                  Navigator.pop(context);
                  canvas.removeLayerSafely(index);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Image removed'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
              // Swap options
              if (index > 1) // Can swap left if not next to background
                ListTile(
                  leading: const Icon(Icons.arrow_back),
                  title: const Text('Swap with previous'),
                  subtitle: Text('Swap with layer ${index - 1}'),
                  onTap: () {
                    Navigator.pop(context);
                    canvas.swapLayers(index, index - 1);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Layers swapped'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                ),
              if (index < canvas.layers.length - 1) // Can swap right if not last
                ListTile(
                  leading: const Icon(Icons.arrow_forward),
                  title: const Text('Swap with next'),
                  subtitle: Text('Swap with layer ${index + 1}'),
                  onTap: () {
                    Navigator.pop(context);
                    canvas.swapLayers(index, index + 1);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Layers swapped'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      );
    },
  );
}

// Keep for backward compatibility
Widget buildMaskedImageWidget(CanvasImage layer, double width, double height) {
  return _buildImageWidget(layer.assetPath, width, height);
}
