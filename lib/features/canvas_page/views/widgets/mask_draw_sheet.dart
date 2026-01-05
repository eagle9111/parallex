import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:parallex/features/canvas_page/viewmodels/canvas_viewmodel.dart';
import 'package:provider/provider.dart';

enum _Mode { draw, move, zoom }

/// Shows a sheet where the user can draw a freehand mask over the provided image.
/// Returns normalized points (0..1 offsets) plus chosen border color/width.
Future<void> showMaskDrawSheet({
  required BuildContext context,
  required String backgroundImagePath,
  String? underlayImagePath,
  double topImageOpacity = 0.92,
  double? targetAspectRatio,
  Size? targetCanvasSize,
  required void Function(
          List<Offset>? normalizedPoints, Color borderColor, double borderWidth)
      onDone,
  double initialBorderWidth = 3.0,
}) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return _MaskDrawSheetContent(
        backgroundImagePath: backgroundImagePath,
        underlayImagePath: underlayImagePath,
        topImageOpacity: topImageOpacity,
        targetAspectRatio: targetAspectRatio,
        targetCanvasSize: targetCanvasSize,
        onDone: onDone,
        initialBorderWidth: initialBorderWidth,
      );
    },
  );
}

class _MaskDrawSheetContent extends StatefulWidget {
  final String backgroundImagePath;
  final String? underlayImagePath;
  final double topImageOpacity;
  final double? targetAspectRatio;
  final Size? targetCanvasSize;
  final void Function(
          List<Offset>? normalizedPoints, Color borderColor, double borderWidth)
      onDone;
  final double initialBorderWidth;

  const _MaskDrawSheetContent({
    required this.backgroundImagePath,
    this.underlayImagePath,
    this.topImageOpacity = 0.92,
    this.targetAspectRatio,
    this.targetCanvasSize,
    required this.onDone,
    required this.initialBorderWidth,
  });

  @override
  State<_MaskDrawSheetContent> createState() => _MaskDrawSheetContentState();
}

class _MaskDrawSheetContentState extends State<_MaskDrawSheetContent> {
  final List<Offset> _points = [];
  final List<List<Offset>> _undoStack = [];
  final TransformationController _transformController =
      TransformationController();
  // Mode: Draw / Move mask / Zoom (pan/zoom image)
  _Mode _mode = _Mode.draw;
  // No legacy draw stroke constant needed — preview uses the selected border width.
  Size? _canvasSize;
  double _borderWidth = 3.0;
  // When true the main canvas shows widget.backgroundImagePath; when false it shows the underlay (if present).
  bool _showMainBackground = true;
  // Active pointer id for single-finger drawing. Ignore other pointers while drawing.
  int? _activePointerId;
  Offset? _startMoveDrag;
  String? get _underlay => widget.underlayImagePath;
  // Intrinsic logical size of the background image (pixels / devicePixelRatio).
  Size? _intrinsicLogicalSize;
  final GlobalKey _viewerKey = GlobalKey();

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }
  // Mask sheet uses simple _startMoveDrag for move interactions; no rect helpers needed here.

  @override
  void initState() {
    super.initState();
    _borderWidth = widget.initialBorderWidth;
    // Attempt to load intrinsic image size for the background (file or asset).
    _maybeLoadIntrinsicSize();
  }

  Future<void> _maybeLoadIntrinsicSize() async {
    try {
      final path = widget.backgroundImagePath;
      ui.Image img;
      if (path.startsWith('http')) {
        // For network images, skip intrinsic sizing (could fetch bytes but avoid network here).
        return;
      } else if (path.startsWith('/') || path.startsWith('file://')) {
        final filePath = path.startsWith('file://')
            ? path.replaceFirst('file://', '')
            : path;
        final bytes = await File(filePath).readAsBytes();
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        img = frame.image;
      } else {
        // Asset path
        final data = await rootBundle.load(path);
        final bytes = data.buffer.asUint8List();
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        img = frame.image;
      }

      final dpr = WidgetsBinding.instance.window.devicePixelRatio;
      setState(() {
        _intrinsicLogicalSize = Size(img.width / dpr, img.height / dpr);
      });
    } catch (_) {
      // ignore and leave intrinsic size null
    }
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    setState(() {
      _points.clear();
      _points.addAll(_undoStack.removeLast());
    });
  }

  void _saveToUndo() {
    _undoStack.add(List.from(_points));
    // Limit undo history
    if (_undoStack.length > 30) {
      _undoStack.removeAt(0);
    }
  }

  // Add a point to the stroke with simple interpolation to avoid gaps when
  // move events are sparse. Performs a single setState for the added points.
  void _addPoint(Offset point) {
    if (_canvasSize == null) return;
    const maxSegment = 8.0;
    if (_points.isEmpty) {
      setState(() => _points.add(point));
      return;
    }
    final last = _points.last;
    final dx = point.dx - last.dx;
    final dy = point.dy - last.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist <= maxSegment) {
      setState(() => _points.add(point));
      return;
    }
    final segments = (dist / maxSegment).floor();
    setState(() {
      for (int i = 1; i <= segments; i++) {
        final t = i / (segments + 1);
        _points.add(Offset(last.dx + dx * t, last.dy + dy * t));
      }
      _points.add(point);
    });
  }

  void _finish() {
    if (_points.isEmpty || _canvasSize == null) {
      widget.onDone(null, Colors.transparent, _borderWidth);
      Navigator.pop(context);
      return;
    }

    // Return the actual drawn polygon normalized to the canvas size (0..1).
    final width = _canvasSize!.width;
    final height = _canvasSize!.height;
    final normalized = _points
        .map((p) => Offset(
            (p.dx / width).clamp(0.0, 1.0), (p.dy / height).clamp(0.0, 1.0)))
        .toList();

    // Apply mask without a colored border — border color removed per UX request.
    widget.onDone(normalized, Colors.transparent, _borderWidth);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, controller) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            children: [
              // Header with controls
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    // Title and clear button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Draw Mask',
                            style: Theme.of(context).textTheme.titleMedium),
                        Row(
                          children: [
                            // Undo button
                            IconButton(
                              icon: Icon(
                                Icons.undo,
                                color: _undoStack.isNotEmpty
                                    ? colors.primary
                                    : colors.onSurface.withValues(alpha: 0.3),
                              ),
                              onPressed: _undoStack.isNotEmpty ? _undo : null,
                              tooltip: 'Undo',
                            ),
                            // Clear button
                            IconButton(
                              icon: Icon(Icons.delete_outline,
                                  color: colors.error),
                              onPressed: () {
                                _saveToUndo();
                                setState(() => _points.clear());
                              },
                              tooltip: 'Clear all',
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Mode toggle and stroke width
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          // Mode toggle: Draw / Move / Zoom
                          SegmentedButton<_Mode>(
                            segments: const [
                              ButtonSegment(
                                  value: _Mode.draw, label: Text('Draw')),
                              ButtonSegment(
                                  value: _Mode.move, label: Text('Move')),
                              ButtonSegment(
                                  value: _Mode.zoom, label: Text('Zoom')),
                            ],
                            selected: {_mode},
                            onSelectionChanged: (v) =>
                                setState(() => _mode = v.first),
                          ),
                        ],
                      ),
                    ),
                    // Overlay preview (if underlay exists) - under the enum buttons
                    if (_underlay != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          children: [
                            const Text('Preview: ', style: TextStyle(fontSize: 12)),
                            GestureDetector(
                              onTap: () => setState(() =>
                                  _showMainBackground =
                                      !_showMainBackground),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.5),
                                    width: 2,
                                  ),
                                ),
                                child: SizedBox(
                                  width: 80,
                                  height: 80,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        ImageWidgetForPath(
                                            _showMainBackground
                                                ? widget.underlayImagePath!
                                                : widget.backgroundImagePath),
                                        if (_points.length > 2 && _canvasSize != null)
                                          CustomPaint(
                                            painter: _NormalizedPreviewPainter(
                                              points: _points,
                                              canvasSize: _canvasSize!,
                                              color: Colors.white,
                                              strokeWidth: _borderWidth,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Tap to toggle preview',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colors.onSurface.withValues(alpha: 0.6),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    // Thickness only (border color removed).
                    Row(
                      children: [
                        const SizedBox(width: 4),
                        const Text('Thickness'),
                        Expanded(
                          child: Slider(
                            value: _borderWidth,
                            min: 1,
                            max: 12,
                            divisions: 11,
                            onChanged: (v) => setState(() => _borderWidth = v),
                          ),
                        ),
                        Text(_borderWidth.toStringAsFixed(1)),
                      ],
                    ),
                  ],
                ),
              ),

              // Drawing area — image now fills either the available area or a fixed aspect box
              // when `targetAspectRatio` is provided. Gesture area and painter are positioned to
              // exactly match the displayed image area.
              Expanded(
                child: LayoutBuilder(builder: (ctx, constraints) {
                  final availW = constraints.maxWidth;
                  final availH = constraints.maxHeight;

                  // Use targetCanvasSize if provided (actual canvas size), otherwise calculate from aspect ratio
                  Size logicalCanvasSize;
                  if (widget.targetCanvasSize != null) {
                    logicalCanvasSize = widget.targetCanvasSize!;
                  } else if (widget.targetAspectRatio != null) {
                    // Calculate a standard logical size based on aspect ratio (1000px for longer dimension)
                    const double baseSize = 1000.0;
                    if (widget.targetAspectRatio! >= 1.0) {
                      logicalCanvasSize = Size(baseSize, baseSize / widget.targetAspectRatio!);
                    } else {
                      logicalCanvasSize = Size(baseSize * widget.targetAspectRatio!, baseSize);
                    }
                  } else if (_intrinsicLogicalSize != null) {
                    // Fallback to intrinsic image size if no canvas size/aspect ratio provided
                    logicalCanvasSize = _intrinsicLogicalSize!;
                  } else {
                    // Final fallback: use available space
                    logicalCanvasSize = Size(availW, availH);
                  }
                  
                  // Scale the logical canvas size to fit available space while maintaining aspect ratio
                  final scale = math.min(
                    availW / logicalCanvasSize.width,
                    availH / logicalCanvasSize.height,
                  ).clamp(0.0, 1.0);
                  
                  final displayW = logicalCanvasSize.width * scale;
                  final displayH = logicalCanvasSize.height * scale;
                  _canvasSize = Size(displayW, displayH);

                  return Center(
                    child: SizedBox(
                      width: displayW,
                      height: displayH,
                      child: ClipRect(
                        child: InteractiveViewer(
                          transformationController: _transformController,
                          panEnabled: _mode != _Mode.draw,
                          scaleEnabled: _mode == _Mode.zoom,
                          minScale: 1.0,
                          maxScale: 8.0,
                          key: _viewerKey,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                  child: ImageWidgetForPath(
                                    _showMainBackground
                                        ? widget.backgroundImagePath
                                        : (widget.underlayImagePath ??
                                            widget.backgroundImagePath),
                                  ),
                                ),
                              if (_points.length > 2)
                                Positioned.fill(
                                    child: IgnorePointer(
                                      child: CustomPaint(
                                        painter: _OutsideDimPainter(
                                            points: _points,
                                            color: Colors.black
                                                .withValues(alpha: 0.45)),
                                      ),
                                    ),
                                  ),
                              Positioned.fill(
                                  child: Listener(
                                    behavior: HitTestBehavior.opaque,
                                    onPointerDown: (e) {
                                      final renderBox = _viewerKey
                                          .currentContext
                                          ?.findRenderObject() as RenderBox?;
                                      final viewportPoint = renderBox != null
                                          ? renderBox.globalToLocal(e.position)
                                          : e.localPosition;
                                      final local = _transformController
                                          .toScene(viewportPoint);
                                      
                                      if (_mode == _Mode.draw) {
                                        if (_activePointerId == null) {
                                          _activePointerId = e.pointer;
                                          _saveToUndo();
                                          _addPoint(local);
                                        }
                                        return;
                                      }
                                      if (_mode == _Mode.move &&
                                          _points.length > 2) {
                                        _startMoveDrag = local;
                                      }
                                    },
                                    onPointerMove: (e) {
                                      final renderBox = _viewerKey
                                          .currentContext
                                          ?.findRenderObject() as RenderBox?;
                                      final viewportPoint = renderBox != null
                                          ? renderBox.globalToLocal(e.position)
                                          : e.localPosition;
                                      final local = _transformController
                                          .toScene(viewportPoint);
                                      if (_mode == _Mode.draw) {
                                        if (_activePointerId == e.pointer) {
                                          _addPoint(local);
                                        }
                                        return;
                                      }
                                      if (_mode == _Mode.move &&
                                          _points.length > 0 &&
                                          _startMoveDrag != null) {
                                        final delta = local - _startMoveDrag!;
                                        setState(() {
                                          for (int i = 0;
                                              i < _points.length;
                                              i++) {
                                            _points[i] = _points[i] + delta;
                                          }
                                          _startMoveDrag = local;
                                        });
                                      }
                                    },
                                    onPointerUp: (e) {
                                      if (_mode == _Mode.draw &&
                                          _activePointerId == e.pointer) {
                                        _activePointerId = null;
                                      }
                                      _startMoveDrag = null;
                                    },
                                    child: IgnorePointer(
                                      ignoring: false,
                                      child: CustomPaint(
                                        size: _canvasSize ??
                                            Size(displayW, displayH),
                                        painter: _DrawPainter(
                                          points: _points,
                                          color: Colors.white,
                                          strokeWidth: _borderWidth,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),

              // Hint text
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  _mode == _Mode.draw
                      ? 'Draw a shape to mask the image'
                      : _mode == _Mode.move
                          ? 'Drag to move the drawn shape'
                          : 'Pinch to zoom, drag to pan',
                  style: TextStyle(
                    color: colors.onSurface.withValues(alpha: 0.6),
                    fontSize: 12,
                  ),
                ),
              ),

              // Done button
              Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _finish,
                    icon: const Icon(Icons.check),
                    label: const Text('Apply Mask'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/* color dots removed — border color selection moved out of this sheet */

class ImageWidgetForPath extends StatelessWidget {
  final String path;
  const ImageWidgetForPath(this.path, {super.key});

  @override
  Widget build(BuildContext context) {
    if (path.startsWith('http')) {
      return Image.network(path, fit: BoxFit.cover);
    } else if (path.startsWith('/') || path.startsWith('file://')) {
      return Image.file(File(path), fit: BoxFit.cover);
    } else {
      return Image.asset(path, fit: BoxFit.cover);
    }
  }
}

/// Shows a sheet with a rectangular crop editor. Returns polygon points (tl,tr,br,bl) normalized to 0..1.
Future<void> showRectCropSheet({
  required BuildContext context,
  required String backgroundImagePath,
  String? underlayImagePath,
  double topImageOpacity = 0.92,
  required void Function(
          List<Offset>? normalizedPoints, Color borderColor, double borderWidth)
      onDone,
  double initialBorderWidth = 3.0,
}) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return _RectCropSheetContent(
        backgroundImagePath: backgroundImagePath,
        underlayImagePath: underlayImagePath,
        topImageOpacity: topImageOpacity,
        onDone: onDone,
        initialBorderWidth: initialBorderWidth,
      );
    },
  );
}

class _RectCropSheetContent extends StatefulWidget {
  final String backgroundImagePath;
  final String? underlayImagePath;
  final double topImageOpacity;
  final void Function(
          List<Offset>? normalizedPoints, Color borderColor, double borderWidth)
      onDone;
  final double initialBorderWidth;

  const _RectCropSheetContent({
    required this.backgroundImagePath,
    this.underlayImagePath,
    this.topImageOpacity = 0.92,
    required this.onDone,
    required this.initialBorderWidth,
  });

  @override
  State<_RectCropSheetContent> createState() => _RectCropSheetContentState();
}

enum _DragMode { none, drawing, moving, resizing }

enum _HandlePosition { none, topLeft, topRight, bottomRight, bottomLeft }

class _RectCropSheetContentState extends State<_RectCropSheetContent> {
  Rect? _rect;
  Size? _canvasSize;
  double _borderWidth = 3.0;
  final TransformationController _transformController =
      TransformationController();

  // Interaction state
  _DragMode _dragMode = _DragMode.none;
  Offset? _startLocal;
  Offset? _lastLocal;
  _HandlePosition _activeHandle = _HandlePosition.none;

  @override
  void initState() {
    super.initState();
    _borderWidth = widget.initialBorderWidth;
  }

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  void _startDrawing(Offset pos) {
    setState(() {
      _dragMode = _DragMode.drawing;
      _startLocal = pos;
      _rect = Rect.fromPoints(pos, pos);
    });
  }

  void _updateDrawing(Offset pos) {
    setState(() {
      _lastLocal = pos;
      _rect = Rect.fromPoints(_startLocal!, pos);
    });
  }

  void _updateMove(Offset pos) {
    if (_rect == null) return;
    final dx = pos.dx - (_lastLocal?.dx ?? pos.dx);
    final dy = pos.dy - (_lastLocal?.dy ?? pos.dy);
    setState(() {
      _rect = _rect!.translate(dx, dy);
      // clamp to bounds
      final w = _canvasSize?.width ?? 0;
      final h = _canvasSize?.height ?? 0;
      final left = _rect!.left.clamp(0.0, w);
      final top = _rect!.top.clamp(0.0, h);
      final right = _rect!.right.clamp(0.0, w);
      final bottom = _rect!.bottom.clamp(0.0, h);
      _rect = Rect.fromLTRB(left, top, right, bottom);
      _lastLocal = pos;
    });
  }

  void _updateResize(Offset pos) {
    if (_rect == null) return;
    Rect r = _rect!;
    switch (_activeHandle) {
      case _HandlePosition.topLeft:
        r = Rect.fromLTRB(pos.dx, pos.dy, r.right, r.bottom);
        break;
      case _HandlePosition.topRight:
        r = Rect.fromLTRB(r.left, pos.dy, pos.dx, r.bottom);
        break;
      case _HandlePosition.bottomRight:
        r = Rect.fromLTRB(r.left, r.top, pos.dx, pos.dy);
        break;
      case _HandlePosition.bottomLeft:
        r = Rect.fromLTRB(pos.dx, r.top, r.right, pos.dy);
        break;
      default:
        break;
    }
    setState(() {
      // normalize rect so left < right, top < bottom
      final normalized = Rect.fromLTRB(
        r.left.clamp(0.0, _canvasSize?.width ?? double.infinity),
        r.top.clamp(0.0, _canvasSize?.height ?? double.infinity),
        r.right.clamp(0.0, _canvasSize?.width ?? double.infinity),
        r.bottom.clamp(0.0, _canvasSize?.height ?? double.infinity),
      );
      _rect = Rect.fromLTRB(
        math.min(normalized.left, normalized.right),
        math.min(normalized.top, normalized.bottom),
        math.max(normalized.left, normalized.right),
        math.max(normalized.top, normalized.bottom),
      );
      _lastLocal = pos;
    });
  }

  void _finish() {
    if (_rect == null || _canvasSize == null) {
      widget.onDone(null, Colors.transparent, _borderWidth);
      Navigator.pop(context);
      return;
    }
    final w = _canvasSize!.width;
    final h = _canvasSize!.height;
    final normalized = [
      Offset((_rect!.left / w).clamp(0.0, 1.0),
          (_rect!.top / h).clamp(0.0, 1.0)), // tl
      Offset((_rect!.right / w).clamp(0.0, 1.0),
          (_rect!.top / h).clamp(0.0, 1.0)), // tr
      Offset((_rect!.right / w).clamp(0.0, 1.0),
          (_rect!.bottom / h).clamp(0.0, 1.0)), // br
      Offset((_rect!.left / w).clamp(0.0, 1.0),
          (_rect!.bottom / h).clamp(0.0, 1.0)), // bl
    ];
    widget.onDone(normalized, Colors.transparent, _borderWidth);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, controller) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Crop',
                        style: Theme.of(context).textTheme.titleMedium),
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.delete_outline, color: colors.error),
                          onPressed: () => setState(() => _rect = null),
                          tooltip: 'Clear selection',
                        ),
                      ],
                    )
                  ],
                ),
              ),
              // Thickness control (visual border width preview)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Row(
                  children: [
                    const Text('Thickness'),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Slider(
                        value: _borderWidth,
                        min: 1,
                        max: 40,
                        divisions: 39,
                        onChanged: (v) => setState(() => _borderWidth = v),
                      ),
                    ),
                    Text(_borderWidth.toStringAsFixed(1)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: LayoutBuilder(builder: (ctx, constraints) {
                  _canvasSize =
                      Size(constraints.maxWidth, constraints.maxHeight);
                  return ClipRect(
                    child: InteractiveViewer(
                      transformationController: _transformController,
                      panEnabled: true,
                      scaleEnabled: true,
                      minScale: 1.0,
                      maxScale: 5.0,
                      child: Stack(
                        children: [
                          if (widget.underlayImagePath != null)
                            Positioned.fill(
                                child: ImageWidgetForPath(
                                    widget.underlayImagePath!)),
                          if (widget.underlayImagePath != null)
                            Positioned.fill(
                              child: Opacity(
                                opacity: widget.topImageOpacity,
                                child: ImageWidgetForPath(
                                    widget.backgroundImagePath),
                              ),
                            )
                          else
                            Positioned.fill(
                                child: ImageWidgetForPath(
                                    widget.backgroundImagePath)),
                          // Overlay and selection visuals
                          if (_rect != null)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: _RectOutsideDimPainter(
                                      rect: _rect!,
                                      color: Colors.black.withOpacity(0.45)),
                                ),
                              ),
                            ),
                          if (_rect != null)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: _RectOutlinePainter(
                                      rect: _rect!, strokeWidth: _borderWidth),
                                ),
                              ),
                            ),
                          // Gesture layer to handle draw/move/resize
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (e) {
                                final local = _transformController
                                    .toScene(e.localPosition);
                                if (_rect == null) {
                                  _startDrawing(local);
                                  return;
                                }
                                // hit-test handles (inline to avoid cross-class helper)
                                final handleSize = 20.0;
                                final topLeft = Offset(_rect!.left, _rect!.top);
                                final topRight =
                                    Offset(_rect!.right, _rect!.top);
                                final bottomRight =
                                    Offset(_rect!.right, _rect!.bottom);
                                final bottomLeft =
                                    Offset(_rect!.left, _rect!.bottom);
                                _HandlePosition handle = _HandlePosition.none;
                                if ((local - topLeft).distance <= handleSize)
                                  handle = _HandlePosition.topLeft;
                                else if ((local - topRight).distance <=
                                    handleSize)
                                  handle = _HandlePosition.topRight;
                                else if ((local - bottomRight).distance <=
                                    handleSize)
                                  handle = _HandlePosition.bottomRight;
                                else if ((local - bottomLeft).distance <=
                                    handleSize)
                                  handle = _HandlePosition.bottomLeft;

                                if (handle != _HandlePosition.none) {
                                  setState(() {
                                    _dragMode = _DragMode.resizing;
                                    _activeHandle = handle;
                                    _startLocal = local;
                                    _lastLocal = local;
                                  });
                                  return;
                                }
                                if (_rect!.contains(local)) {
                                  setState(() {
                                    _dragMode = _DragMode.moving;
                                    _startLocal = local;
                                    _lastLocal = local;
                                  });
                                  return;
                                }
                                // Otherwise start a fresh drawing
                                _startDrawing(local);
                              },
                              onPanUpdate: (e) {
                                final local = _transformController
                                    .toScene(e.localPosition);
                                switch (_dragMode) {
                                  case _DragMode.drawing:
                                    _updateDrawing(local);
                                    break;
                                  case _DragMode.moving:
                                    _updateMove(local);
                                    break;
                                  case _DragMode.resizing:
                                    _updateResize(local);
                                    break;
                                  default:
                                    break;
                                }
                              },
                              onPanEnd: (_) {
                                _dragMode = _DragMode.none;
                                _activeHandle = _HandlePosition.none;
                                _startLocal = null;
                                _lastLocal = null;
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
              // Hint and apply
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                    'Drag to draw. Drag inside selection to move. Drag corners to resize.',
                    style: TextStyle(
                        color: colors.onSurface.withValues(alpha: 0.6),
                        fontSize: 12)),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _finish,
                    icon: const Icon(Icons.check),
                    label: const Text('Apply Crop'),
                    style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RectOutsideDimPainter extends CustomPainter {
  final Rect rect;
  final Color color;
  _RectOutsideDimPainter(
      {required this.rect, this.color = const Color(0x80000000)});

  @override
  void paint(Canvas canvas, Size size) {
    final overlay = Rect.fromLTWH(0, 0, size.width, size.height);
    final paint = Paint()..color = color;
    canvas.saveLayer(overlay, Paint());
    canvas.drawRect(overlay, paint);
    // clear the rect area
    final clearPaint = Paint()..blendMode = BlendMode.clear;
    canvas.drawRect(rect, clearPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RectOutsideDimPainter oldDelegate) =>
      oldDelegate.rect != rect || oldDelegate.color != color;
}

class _RectOutlinePainter extends CustomPainter {
  final Rect rect;
  final double strokeWidth;
  _RectOutlinePainter({required this.rect, this.strokeWidth = 3.0});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawRect(rect, paint);
    // draw handles
    const handleSize = 10.0;
    final fill = Paint()..color = Colors.white;
    final handles = [
      Offset(rect.left, rect.top),
      Offset(rect.right, rect.top),
      Offset(rect.right, rect.bottom),
      Offset(rect.left, rect.bottom),
    ];
    for (final h in handles) {
      canvas.drawRect(
          Rect.fromCenter(center: h, width: handleSize, height: handleSize),
          fill);
    }
  }

  @override
  bool shouldRepaint(covariant _RectOutlinePainter oldDelegate) =>
      oldDelegate.rect != rect || oldDelegate.strokeWidth != strokeWidth;
}

/// Gallery-like cropper: fixed crop frame, pan/zoom image underneath.
Future<String?> showImageCropSheet({
  required BuildContext context,
  required String backgroundImagePath,
  String? underlayImagePath,
  double topImageOpacity = 0.92,
  double? targetAspectRatio,
  Size? targetCanvasSize,
  required void Function(
          List<Offset>? normalizedPoints, Color borderColor, double borderWidth)
      onDone,
  double initialBorderWidth = 3.0,
}) async {
  return await showModalBottomSheet<String?>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return _ImageCropSheetContent(
        backgroundImagePath: backgroundImagePath,
        underlayImagePath: underlayImagePath,
        topImageOpacity: topImageOpacity,
        targetAspectRatio: targetAspectRatio,
        targetCanvasSize: targetCanvasSize,
        onDone: onDone,
        initialBorderWidth: initialBorderWidth,
      );
    },
  );
}

class _ImageCropSheetContent extends StatefulWidget {
  final String backgroundImagePath;
  final String? underlayImagePath;
  final double topImageOpacity;
  final double? targetAspectRatio;
  final Size? targetCanvasSize;
  final void Function(
          List<Offset>? normalizedPoints, Color borderColor, double borderWidth)
      onDone;
  final double initialBorderWidth;

  const _ImageCropSheetContent({
    required this.backgroundImagePath,
    this.underlayImagePath,
    this.topImageOpacity = 0.92,
    this.targetAspectRatio,
    this.targetCanvasSize,
    required this.onDone,
    required this.initialBorderWidth,
  });

  @override
  State<_ImageCropSheetContent> createState() => _ImageCropSheetContentState();
}

class _ImageCropSheetContentState extends State<_ImageCropSheetContent> {
  final TransformationController _transformController =
      TransformationController();
  double _borderWidth = 3.0;
  Size? _canvasSize;
  // Aspect ratio: null == free (use large centered square by default), or width/height
  double? _aspectRatio;
  final GlobalKey _previewKey = GlobalKey();
  late String _backgroundPath;
  // Selection rect and interaction state (mirror of _RectCropSheetContent logic)
  Rect? _rect;
  _DragMode _dragMode = _DragMode.none;
  Offset? _startLocal;
  Offset? _lastLocal;
  _HandlePosition _activeHandle = _HandlePosition.none;

  @override
  void initState() {
    super.initState();
    _borderWidth = widget.initialBorderWidth;
    // If caller provided a target aspect ratio (e.g. main canvas), use it;
    // otherwise allow the sheet to infer aspect from the image.
    _aspectRatio = widget.targetAspectRatio;
    _backgroundPath = widget.backgroundImagePath;
    // Try to read the background image dimensions for cropped assets so the crop sheet
    // opens with the correct aspect ratio selected.
    if (widget.targetAspectRatio == null && widget.targetCanvasSize == null) {
      _maybeSetAspectFromImage();
    } else {
      // ensure rect is recomputed on first build to match provided aspect/size
      _rect = null;
      if (widget.targetCanvasSize != null) {
        // Use the provided canvas size as the working canvas for drawing.
        _canvasSize = widget.targetCanvasSize;
      }
    }
  }

  Future<void> _maybeSetAspectFromImage() async {
    try {
      final path = _backgroundPath;
      if (path.startsWith('/') || path.startsWith('file://')) {
        final filePath = path.startsWith('file://')
            ? path.replaceFirst('file://', '')
            : path;
        final file = File(filePath);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          final codec = await ui.instantiateImageCodec(bytes);
          final frame = await codec.getNextFrame();
          final img = frame.image;
          final ratio = img.width / img.height;
          // If this was an exported crop, prefer to show that exact ratio on open.
          setState(() {
            _aspectRatio = ratio;
            // Leave _rect null so the build computes a centered defaultRect with the new aspect ratio.
            _rect = null;
          });
        }
      }
    } catch (_) {
      // ignore failures; leave aspect as-is (free)
    }
  }

  void _applyAspectRatio(double? ratio) {
    setState(() {
      _aspectRatio = ratio;
      // Recompute the interactive selection rect immediately to match the chosen ratio,
      // even if a previous rect exists.
      if (_canvasSize == null) {
        // Will be applied during build when _canvasSize is available.
        _rect = null;
        return;
      }
      final canvasW = _canvasSize!.width;
      final canvasH = _canvasSize!.height;
      double cropW = canvasW * 0.9;
      double cropH = canvasH * 0.6;
      if (_aspectRatio != null) {
        final targetH = cropW / _aspectRatio!;
        if (targetH <= canvasH * 0.95) {
          cropH = targetH;
        } else {
          cropH = canvasH * 0.9;
          cropW = cropH * _aspectRatio!;
        }
      }
      final left = (canvasW - cropW) / 2;
      final top = (canvasH - cropH) / 2;
      _rect = Rect.fromLTWH(left, top, cropW, cropH);
    });
  }

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  Future<void> _applyCrop() async {
    if (_canvasSize == null) {
      widget.onDone(null, Colors.transparent, _borderWidth);
      Navigator.pop(context);
      return;
    }

    final canvasW = _canvasSize!.width;
    final canvasH = _canvasSize!.height;
    // Use interactive rect if present, otherwise compute centered crop rect
    Rect cropRect;
    if (_rect != null) {
      cropRect = _rect!;
    } else {
      double cropW = canvasW * 0.9;
      double cropH = canvasH * 0.6;
      if (_aspectRatio != null) {
        final targetH = cropW / _aspectRatio!;
        if (targetH <= canvasH * 0.95) {
          cropH = targetH;
        } else {
          cropH = canvasH * 0.9;
          cropW = cropH * _aspectRatio!;
        }
      }
      final left = (canvasW - cropW) / 2;
      final top = (canvasH - cropH) / 2;
      cropRect = Rect.fromLTWH(left, top, cropW, cropH);
    }

    // Capture the rendered viewport and crop the selected rectangle so the resulting file
    // matches exactly what the user saw under the crop frame.
    try {
      final boundary = _previewKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        widget.onDone(null, Colors.transparent, _borderWidth);
        Navigator.pop(context);
        return;
      }
      // Capture at device pixel ratio to preserve exact pixels relative to the UI representation.
      final pixelRatio = MediaQuery.of(context).devicePixelRatio;
      final fullImage = await boundary.toImage(pixelRatio: pixelRatio);
      final recorder = ui.PictureRecorder();
      final c = Canvas(recorder);
      // Source rect on the captured image must be scaled by pixelRatio.
      final src = Rect.fromLTWH(
          cropRect.left * pixelRatio,
          cropRect.top * pixelRatio,
          cropRect.width * pixelRatio,
          cropRect.height * pixelRatio);
      final dst = Rect.fromLTWH(0, 0, cropRect.width, cropRect.height);
      c.drawImageRect(fullImage, src, dst, Paint());
      final picture = recorder.endRecording();
      final croppedUiImage = await picture.toImage(
          cropRect.width.round(), cropRect.height.round());
      final byteData =
          await croppedUiImage.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData?.buffer.asUint8List();
      if (bytes == null) {
        widget.onDone(null, Colors.transparent, _borderWidth);
        Navigator.pop(context);
        return;
      }
      final tmp = Directory.systemTemp;
      final outFile =
          File('${tmp.path}/crop_${DateTime.now().millisecondsSinceEpoch}.png');
      await outFile.writeAsBytes(bytes);
      // Return the file path as the modal result so callers can replace the layer asset.
      Navigator.pop(context, outFile.path);
    } catch (e) {
      widget.onDone(null, Colors.transparent, _borderWidth);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.6,
      maxChildSize: 0.98,
      builder: (_, controller) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Crop',
                        style: Theme.of(context).textTheme.titleMedium),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            // Revert / Clear button: restore original image for re-cropping
                            IconButton(
                              icon: const Icon(Icons.replay),
                              tooltip: 'Revert to original',
                              onPressed: () {
                                final canvas = Provider.of<CanvasController>(
                                    context,
                                    listen: false);
                                final active = canvas.activeLayer;
                                if (active == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content:
                                              Text('No active layer to revert')));
                                  return;
                                }

                                final original = active.originalAssetPath;
                                if (original != null && original.isNotEmpty) {
                                  // Restore the layer on the canvas and update the preview so user can re-crop.
                                  canvas.clearActiveLayerCrop();
                                  setState(() {
                                    _backgroundPath =
                                        canvas.activeLayer?.assetPath ?? original;
                                    _rect = null;
                                    _aspectRatio = null;
                                    _transformController.value = Matrix4.identity();
                                    _maybeSetAspectFromImage();
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content:
                                              Text('Reverted to original image')));
                                  return;
                                }

                                if (active.maskPoints != null) {
                                  canvas.clearActiveLayerCrop();
                                  setState(() {
                                    _rect = null;
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Cleared crop mask')));
                                  return;
                                }

                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('Nothing to revert')));
                              },
                            ),
                            const SizedBox(width: 6),
                            TextButton(
                              onPressed: () => _applyAspectRatio(null),
                              child: const Text('Free'),
                            ),
                            TextButton(
                              onPressed: () => _applyAspectRatio(1.0),
                              child: const Text('1:1'),
                            ),
                            TextButton(
                              onPressed: () => _applyAspectRatio(3.0 / 2.0),
                              child: const Text('3:2'),
                            ),
                            TextButton(
                              onPressed: () => _applyAspectRatio(16.0 / 9.0),
                              child: const Text('16:9'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Thickness slider
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Row(
                  children: [
                    const Text('Thickness'),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Slider(
                        value: _borderWidth,
                        min: 1,
                        max: 40,
                        divisions: 39,
                        onChanged: (v) => setState(() => _borderWidth = v),
                      ),
                    ),
                    Text(_borderWidth.toStringAsFixed(1)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: LayoutBuilder(builder: (ctx, constraints) {
                  // Use targetCanvasSize if provided (actual canvas size), otherwise calculate from aspect ratio
                  Size logicalCanvasSize;
                  if (widget.targetCanvasSize != null) {
                    logicalCanvasSize = widget.targetCanvasSize!;
                  } else if (_aspectRatio != null) {
                    // Calculate a standard logical size based on aspect ratio (1000px for longer dimension)
                    const double baseSize = 1000.0;
                    if (_aspectRatio! >= 1.0) {
                      logicalCanvasSize = Size(baseSize, baseSize / _aspectRatio!);
                    } else {
                      logicalCanvasSize = Size(baseSize * _aspectRatio!, baseSize);
                    }
                  } else {
                    // Fallback: use available space
                    logicalCanvasSize = Size(constraints.maxWidth, constraints.maxHeight);
                  }
                  
                  // Scale the logical canvas size to fit available space while maintaining aspect ratio
                  final availableW = constraints.maxWidth;
                  final availableH = constraints.maxHeight;
                  final scale = math.min(
                    availableW / logicalCanvasSize.width,
                    availableH / logicalCanvasSize.height,
                  ).clamp(0.0, 1.0);
                  
                  _canvasSize = Size(
                    logicalCanvasSize.width * scale,
                    logicalCanvasSize.height * scale,
                  );
                  
                  final canvasW = _canvasSize!.width;
                  final canvasH = _canvasSize!.height;
                  // Compute crop overlay rect for display
                  double cropW = canvasW * 0.9;
                  double cropH = canvasH * 0.6;
                  if (_aspectRatio != null) {
                    final targetH = cropW / _aspectRatio!;
                    if (targetH <= canvasH * 0.95) {
                      cropH = targetH;
                    } else {
                      cropH = canvasH * 0.9;
                      cropW = cropH * _aspectRatio!;
                    }
                  }
                  final left = (canvasW - cropW) / 2;
                  final top = (canvasH - cropH) / 2;
                  final defaultRect = Rect.fromLTWH(left, top, cropW, cropH);
                  final cropRect = _rect ?? defaultRect;

                  return Center(
                    child: ClipRect(
                      child: RepaintBoundary(
                        key: _previewKey,
                        child: SizedBox(
                          width: canvasW,
                          height: canvasH,
                          child: Stack(
                            children: [
                              InteractiveViewer(
                                transformationController: _transformController,
                                panEnabled: true,
                                scaleEnabled: true,
                                minScale: 1.0,
                                maxScale: 8.0,
                                child: SizedBox(
                                  width: canvasW,
                                  height: canvasH,
                                  child: widget.underlayImagePath != null
                                      ? Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            ImageWidgetForPath(
                                                widget.underlayImagePath!),
                                            Opacity(
                                              opacity: widget.topImageOpacity,
                                              child: ImageWidgetForPath(
                                                  _backgroundPath),
                                            ),
                                          ],
                                        )
                                      : ImageWidgetForPath(_backgroundPath),
                                ),
                              ),
                          // dim outside cropRect
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _RectOutsideDimPainter(
                                    rect: cropRect,
                                    color: Colors.black.withOpacity(0.45)),
                              ),
                            ),
                          ),
                          // crop outline
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _RectOutlinePainter(
                                    rect: cropRect, strokeWidth: _borderWidth),
                              ),
                            ),
                          ),
                          // Gesture overlay to allow drawing/moving/resizing the crop rect
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (e) {
                                final local = _transformController
                                    .toScene(e.localPosition);
                                if (_rect == null) {
                                  // start drawing selection
                                  setState(() {
                                    _dragMode = _DragMode.drawing;
                                    _startLocal = local;
                                    _rect = Rect.fromPoints(local, local);
                                  });
                                  return;
                                }
                                // inline handle hit test and start interactions
                                final handleSize = 20.0;
                                final topLeft = Offset(_rect!.left, _rect!.top);
                                final topRight =
                                    Offset(_rect!.right, _rect!.top);
                                final bottomRight =
                                    Offset(_rect!.right, _rect!.bottom);
                                final bottomLeft =
                                    Offset(_rect!.left, _rect!.bottom);
                                _HandlePosition handle = _HandlePosition.none;
                                if ((local - topLeft).distance <= handleSize)
                                  handle = _HandlePosition.topLeft;
                                else if ((local - topRight).distance <=
                                    handleSize)
                                  handle = _HandlePosition.topRight;
                                else if ((local - bottomRight).distance <=
                                    handleSize)
                                  handle = _HandlePosition.bottomRight;
                                else if ((local - bottomLeft).distance <=
                                    handleSize)
                                  handle = _HandlePosition.bottomLeft;

                                if (handle != _HandlePosition.none) {
                                  setState(() {
                                    _dragMode = _DragMode.resizing;
                                    _activeHandle = handle;
                                    _startLocal = local;
                                    _lastLocal = local;
                                  });
                                  return;
                                }
                                if (_rect!.contains(local)) {
                                  setState(() {
                                    _dragMode = _DragMode.moving;
                                    _startLocal = local;
                                    _lastLocal = local;
                                  });
                                  return;
                                }
                                // Otherwise start a fresh drawing
                                setState(() {
                                  _dragMode = _DragMode.drawing;
                                  _startLocal = local;
                                  _rect = Rect.fromPoints(local, local);
                                });
                              },
                              onPanUpdate: (e) {
                                final local = _transformController
                                    .toScene(e.localPosition);
                                switch (_dragMode) {
                                  case _DragMode.drawing:
                                    setState(() {
                                      _rect =
                                          Rect.fromPoints(_startLocal!, local);
                                    });
                                    break;
                                  case _DragMode.moving:
                                    if (_rect == null) break;
                                    final dx =
                                        local.dx - (_lastLocal?.dx ?? local.dx);
                                    final dy =
                                        local.dy - (_lastLocal?.dy ?? local.dy);
                                    setState(() {
                                      _rect = _rect!.translate(dx, dy);
                                      final w = _canvasSize?.width ?? 0;
                                      final h = _canvasSize?.height ?? 0;
                                      final left = _rect!.left.clamp(0.0, w);
                                      final top = _rect!.top.clamp(0.0, h);
                                      final right = _rect!.right.clamp(0.0, w);
                                      final bottom =
                                          _rect!.bottom.clamp(0.0, h);
                                      _rect = Rect.fromLTRB(
                                          left, top, right, bottom);
                                      _lastLocal = local;
                                    });
                                    break;
                                  case _DragMode.resizing:
                                    if (_rect == null) break;
                                    Rect r = _rect!;
                                    switch (_activeHandle) {
                                      case _HandlePosition.topLeft:
                                        r = Rect.fromLTRB(local.dx, local.dy,
                                            r.right, r.bottom);
                                        break;
                                      case _HandlePosition.topRight:
                                        r = Rect.fromLTRB(r.left, local.dy,
                                            local.dx, r.bottom);
                                        break;
                                      case _HandlePosition.bottomRight:
                                        r = Rect.fromLTRB(
                                            r.left, r.top, local.dx, local.dy);
                                        break;
                                      case _HandlePosition.bottomLeft:
                                        r = Rect.fromLTRB(
                                            local.dx, r.top, r.right, local.dy);
                                        break;
                                      default:
                                        break;
                                    }
                                    setState(() {
                                      final normalized = Rect.fromLTRB(
                                        r.left.clamp(
                                            0.0,
                                            _canvasSize?.width ??
                                                double.infinity),
                                        r.top.clamp(
                                            0.0,
                                            _canvasSize?.height ??
                                                double.infinity),
                                        r.right.clamp(
                                            0.0,
                                            _canvasSize?.width ??
                                                double.infinity),
                                        r.bottom.clamp(
                                            0.0,
                                            _canvasSize?.height ??
                                                double.infinity),
                                      );
                                      _rect = Rect.fromLTRB(
                                        math.min(
                                            normalized.left, normalized.right),
                                        math.min(
                                            normalized.top, normalized.bottom),
                                        math.max(
                                            normalized.left, normalized.right),
                                        math.max(
                                            normalized.top, normalized.bottom),
                                      );
                                      _lastLocal = local;
                                    });
                                    break;
                                  default:
                                    break;
                                }
                              },
                              onPanEnd: (_) {
                                _dragMode = _DragMode.none;
                                _activeHandle = _HandlePosition.none;
                                _startLocal = null;
                                _lastLocal = null;
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                      ),
                    ),
                  );
                }),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                    'Pinch to zoom, drag to move the image under the frame.',
                    style: TextStyle(
                        color: colors.onSurface.withValues(alpha: 0.6),
                        fontSize: 12)),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _applyCrop,
                    icon: const Icon(Icons.check),
                    label: const Text('Apply Crop'),
                    style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DrawPainter extends CustomPainter {
  final List<Offset> points;
  final double strokeWidth;
  final Color color;

  _DrawPainter({
    required this.points,
    this.color = Colors.white,
    this.strokeWidth = 6.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    // Draw the stroke
    final strokePaint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    // Draw filled shape with semi-transparent fill
    final fillPaint = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    // Draw fill first, then stroke on top
    if (points.length > 2) {
      final closedPath = Path.from(path)..close();
      canvas.drawPath(closedPath, fillPaint);
    }
    canvas.drawPath(path, strokePaint);

    // Draw points at start and current position
    final pointPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawCircle(points.first, strokeWidth / 2 + 2, pointPaint);
    if (points.length > 1) {
      canvas.drawCircle(points.last, strokeWidth / 2 + 2, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DrawPainter old) =>
      old.points != points || old.strokeWidth != strokeWidth;
}

/// Painter used for the small mirrored preview: scales original canvas points into preview size.
class _NormalizedPreviewPainter extends CustomPainter {
  final List<Offset> points;
  final Size canvasSize;
  final double strokeWidth;
  final Color color;

  _NormalizedPreviewPainter({
    required this.points,
    required this.canvasSize,
    this.color = Colors.white,
    this.strokeWidth = 4.0,
  });

  Offset _map(Offset p, Size size) {
    return Offset(
      (p.dx / canvasSize.width) * size.width,
      (p.dy / canvasSize.height) * size.height,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final path = Path()
      ..moveTo(_map(points.first, size).dx, _map(points.first, size).dy);
    for (var i = 1; i < points.length; i++) {
      final mp = _map(points[i], size);
      path.lineTo(mp.dx, mp.dy);
    }
    final strokePaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = color.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;

    if (points.length > 2) {
      final closed = Path.from(path)..close();
      canvas.drawPath(closed, fillPaint);
    }
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _NormalizedPreviewPainter old) =>
      old.points != points ||
      old.canvasSize != canvasSize ||
      old.strokeWidth != strokeWidth;
}

/// Paints a dim overlay covering the whole canvas except the polygon defined by [points].
class _OutsideDimPainter extends CustomPainter {
  final List<Offset> points;
  final Color color;

  _OutsideDimPainter(
      {required this.points, this.color = const Color(0x80000000)});

  @override
  void paint(Canvas canvas, Size size) {
    final overlay = Rect.fromLTWH(0, 0, size.width, size.height);
    final paint = Paint()..color = color;
    // Draw overlay into a layer so we can "cut out" the polygon area.
    canvas.saveLayer(overlay, Paint());
    canvas.drawRect(overlay, paint);

    if (points.length > 2) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      path.close();
      // Clear the polygon area from the overlay.
      final clearPaint = Paint()..blendMode = BlendMode.clear;
      canvas.drawPath(path, clearPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OutsideDimPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.color != color;
  }
}
