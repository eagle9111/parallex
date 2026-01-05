import 'dart:io';
import 'package:flutter/material.dart';
import '../models/canvas_image.dart';

/// State snapshot for undo/redo
class _CanvasState {
  final double nestedOffsetX;
  final double nestedOffsetY;
  final double nestedScale;
  final int? activeIndex;

  _CanvasState({
    required this.nestedOffsetX,
    required this.nestedOffsetY,
    required this.nestedScale,
    required this.activeIndex,
  });
}

/// Controller that manages stacked image layers on the canvas.
class CanvasController extends ChangeNotifier {
  final List<CanvasImage> _layers = [];
  int? _activeIndex;

  // Undo/Redo history
  final List<_CanvasState> _undoStack = [];
  final List<_CanvasState> _redoStack = [];
  static const int _maxHistorySize = 50;
  
  // Maximum number of layers allowed
  static const int maxLayers = 12;

  List<CanvasImage> get layers => List.unmodifiable(_layers);
  CanvasImage? get activeLayer => (_activeIndex != null && _activeIndex! >= 0 && _activeIndex! < _layers.length)
      ? _layers[_activeIndex!]
      : null;
  int? get activeIndex => _activeIndex;

  bool get hasLayers => _layers.isNotEmpty;
  bool get canAddMoreLayers => _layers.length < maxLayers;
  
  // Undo/Redo getters
  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  /// Save current state to undo stack
  void saveState() {
    _undoStack.add(_CanvasState(
      nestedOffsetX: _nestedOffsetX,
      nestedOffsetY: _nestedOffsetY,
      nestedScale: _nestedScale,
      activeIndex: _activeIndex,
    ));
    
    // Limit history size
    if (_undoStack.length > _maxHistorySize) {
      _undoStack.removeAt(0);
    }
    
    // Clear redo stack when new action is performed
    _redoStack.clear();
  }

  /// Undo last action
  void undo() {
    if (!canUndo) return;
    
    // Save current state to redo stack
    _redoStack.add(_CanvasState(
      nestedOffsetX: _nestedOffsetX,
      nestedOffsetY: _nestedOffsetY,
      nestedScale: _nestedScale,
      activeIndex: _activeIndex,
    ));
    
    // Restore previous state
    final state = _undoStack.removeLast();
    _nestedOffsetX = state.nestedOffsetX;
    _nestedOffsetY = state.nestedOffsetY;
    _nestedScale = state.nestedScale;
    _activeIndex = state.activeIndex;
    
    notifyListeners();
  }

  /// Redo last undone action
  void redo() {
    if (!canRedo) return;
    
    // Save current state to undo stack
    _undoStack.add(_CanvasState(
      nestedOffsetX: _nestedOffsetX,
      nestedOffsetY: _nestedOffsetY,
      nestedScale: _nestedScale,
      activeIndex: _activeIndex,
    ));
    
    // Restore redo state
    final state = _redoStack.removeLast();
    _nestedOffsetX = state.nestedOffsetX;
    _nestedOffsetY = state.nestedOffsetY;
    _nestedScale = state.nestedScale;
    _activeIndex = state.activeIndex;
    
    notifyListeners();
  }

  void addFile(File file) {
    if (_layers.length >= maxLayers) return;
    saveState();
    final resizable = _layers.isNotEmpty;
    _layers.add(CanvasImage(assetPath: file.path, resizable: resizable));
    _activeIndex = _layers.length - 1;
    notifyListeners();
  }

  void addFiles(List<File> files) {
    if (files.isEmpty) return;
    if (_layers.length >= maxLayers) return;
    
    saveState();
    final wasEmpty = _layers.isEmpty;
    final remainingSlots = maxLayers - _layers.length;
    final filesToAdd = files.take(remainingSlots).toList();
    
    for (var i = 0; i < filesToAdd.length; i++) {
      final f = filesToAdd[i];
      final resizable = !(wasEmpty && i == 0);
      _layers.add(CanvasImage(assetPath: f.path, resizable: resizable));
    }
    _activeIndex = _layers.length - 1;
    notifyListeners();
  }

  void addNetwork(String url) {
    if (_layers.length >= maxLayers) return;
    saveState();
    final resizable = _layers.isNotEmpty;
    _layers.add(CanvasImage(assetPath: url, resizable: resizable));
    _activeIndex = _layers.length - 1;
    notifyListeners();
  }

  void focusLayer(int index) {
    if (index >= 0 && index < _layers.length) {
      _activeIndex = index;
      notifyListeners();
    }
  }

  void removeLayer(int index) {
    if (index >= 0 && index < _layers.length) {
      saveState();
      _layers.removeAt(index);
      if (_layers.isEmpty) {
        _activeIndex = null;
      } else {
        _activeIndex = (_activeIndex != null && _activeIndex! > index) 
          ? _activeIndex! - 1 
          : (_activeIndex ?? 0).clamp(0, _layers.length - 1);
      }
      notifyListeners();
    }
  }

  /// Returns the indices of layers that should be visible: active, and the layer after it (if any).
  List<int> get visibleIndices {
    if (_layers.isEmpty) return [];
    final ai = _activeIndex ?? (_layers.length - 1);
    final result = <int>[];
    result.add(ai);
    if (ai + 1 < _layers.length) result.add(ai + 1);
    return result;
  }

  /// Update a layer's transform. Any null parameter is ignored.
  void updateLayerTransform(int index, {Offset? position, double? scale, double? rotation}) {
    if (index < 0 || index >= _layers.length) return;
    final layer = _layers[index];
    if (position != null) layer.position = position;
    if (scale != null) layer.scale = scale;
    if (rotation != null) layer.rotation = rotation;
    notifyListeners();
  }

  /// Bring the layer to the top of the stack.
  void bringToFront(int index) {
    if (index < 0 || index >= _layers.length) return;
    saveState();
    final layer = _layers.removeAt(index);
    _layers.add(layer);
    _activeIndex = _layers.length - 1;
    notifyListeners();
  }

  /// Set border for a specific layer.
  void setLayerBorder(int index, BorderShape shape, {double width = 3.0, Color? color}) {
    if (index < 0 || index >= _layers.length) return;
    saveState();
    final layer = _layers[index];
    layer.borderShape = shape;
    layer.borderWidth = width;
    if (color != null) layer.borderColor = color;
    notifyListeners();
  }

  /// Set border for currently active layer.
  void setActiveLayerBorder(BorderShape shape, {double width = 3.0, Color? color}) {
    if (_activeIndex == null) return;
    setLayerBorder(_activeIndex!, shape, width: width, color: color);
  }

  /// Replace the active layer's asset path (useful for exporting cropped image).
  void replaceActiveLayerWithPath(String path) {
    if (_activeIndex == null) return;
    saveState();
    final layer = _layers[_activeIndex!];
    // Preserve the previous asset if we don't already have an original stored
    // so users can re-crop the original image later.
    final previousAsset = layer.assetPath;
    if (layer.originalAssetPath == null) {
      layer.originalAssetPath = previousAsset;
    }
    // Replace the asset and reset masks/borders.
    // Also reset transforms so the newly replaced image appears as the user saw it
    // when cropping (centered, default scale/rotation). Make non-background layers resizable.
    layer.assetPath = path;
    layer.maskPoints = null;
    layer.borderShape = BorderShape.none;
    layer.position = const Offset(0, 0);
    layer.scale = 1.0;
    layer.rotation = 0.0;
    layer.resizable = (_activeIndex! != 0);
    // If this looks like an exported crop file, preserve aspect so the canvas shows the
    // exact cropped image centered with its new aspect ratio.
    try {
      if (path.contains('crop_')) {
        layer.preserveAspect = true;
      } else {
        layer.preserveAspect = false;
      }
    } catch (_) {
      layer.preserveAspect = false;
    }
    notifyListeners();
  }

  /// Set a freehand mask (normalized points) for a layer.
  void setLayerMask(int index, List<Offset>? normalizedPoints) {
    if (index < 0 || index >= _layers.length) return;
    saveState();
    _layers[index].maskPoints = normalizedPoints;
    notifyListeners();
  }

  void setActiveLayerMask(List<Offset>? normalizedPoints) {
    if (_activeIndex == null) return;
    setLayerMask(_activeIndex!, normalizedPoints);
  }

  /// Clear any crop applied to the active layer.
  /// - If the layer was destructively cropped (has `originalAssetPath`), restore the original asset.
  /// - Otherwise, if a freehand mask is present, remove it.
  void clearActiveLayerCrop() {
    if (_activeIndex == null) return;
    final layer = _layers[_activeIndex!];
    // If we have a stored original asset, restore it.
    if (layer.originalAssetPath != null) {
      saveState();
      layer.assetPath = layer.originalAssetPath!;
      layer.originalAssetPath = null;
      layer.maskPoints = null;
      layer.borderShape = BorderShape.none;
      layer.position = const Offset(0, 0);
      layer.scale = 1.0;
      layer.rotation = 0.0;
      layer.resizable = (_activeIndex! != 0);
      layer.preserveAspect = false;
      notifyListeners();
      return;
    }

    // Otherwise clear any mask that may be applied.
    if (layer.maskPoints != null) {
      saveState();
      layer.maskPoints = null;
      layer.borderShape = BorderShape.none;
      notifyListeners();
    }
  }

  /// Move layer from one index to another (does not allow moving the background at index 0).
  void moveLayerTo(int fromIndex, int toIndex) {
    if (fromIndex <= 0 || fromIndex >= _layers.length) return;
    final target = toIndex.clamp(1, _layers.length - 1);
    if (target == fromIndex) return;
    saveState();
    final layer = _layers.removeAt(fromIndex);
    _layers.insert(target, layer);
    _activeIndex = _layers.indexOf(layer);
    notifyListeners();
  }

  /// Swap two layers at given indices. Cannot swap with background (index 0).
  void swapLayers(int index1, int index2) {
    if (index1 <= 0 || index2 <= 0) return; // Cannot swap with background
    if (index1 >= _layers.length || index2 >= _layers.length) return;
    if (index1 == index2) return;
    saveState();
    final layer1 = _layers[index1];
    final layer2 = _layers[index2];
    _layers[index1] = layer2;
    _layers[index2] = layer1;
    // Update active index if one of the swapped layers was active
    if (_activeIndex == index1) {
      _activeIndex = index2;
    } else if (_activeIndex == index2) {
      _activeIndex = index1;
    }
    notifyListeners();
  }

  /// Remove a layer; disallow removing the background (index 0).
  void removeLayerSafely(int index) {
    if (index <= 0 || index >= _layers.length) return;
    removeLayer(index);
  }

  bool _previewMode = false;
  bool get previewMode => _previewMode;

  void togglePreview() {
    _previewMode = !_previewMode;
    notifyListeners();
  }
  
  void setPreview(bool value) {
    _previewMode = value;
    notifyListeners();
  }

  // Deep Zoom settings
  double _nestedOffsetX = 0.5;
  double _nestedOffsetY = 0.5;
  double _nestedScale = 0.35;
  
  double get nestedOffsetX => _nestedOffsetX;
  double get nestedOffsetY => _nestedOffsetY;
  double get nestedScale => _nestedScale;

  // Runtime rendered canvas size (logical pixels) as reported by the UI.
  Size? _renderedCanvasSize;
  Size? get renderedCanvasSize => _renderedCanvasSize;

  /// Update the last known rendered canvas size. This does NOT notify listeners
  /// to avoid redundant rebuild loops between layout and consumers.
  void updateRenderedCanvasSize(Size size) {
    if (_renderedCanvasSize == size) return;
    _renderedCanvasSize = size;
  }
  
  /// Per-layer accessors: return the per-layer nested values if present, otherwise fall back to controller defaults.
  double nestedOffsetXForIndex(int? index) {
    if (index != null && index >= 0 && index < _layers.length) {
      return _layers[index].nestedOffsetX;
    }
    return _nestedOffsetX;
  }

  double nestedOffsetYForIndex(int? index) {
    if (index != null && index >= 0 && index < _layers.length) {
      return _layers[index].nestedOffsetY;
    }
    return _nestedOffsetY;
  }

  double nestedScaleForIndex(int? index) {
    if (index != null && index >= 0 && index < _layers.length) {
      return _layers[index].nestedScale;
    }
    return _nestedScale;
  }

  /// Set per-layer nested offset (keeps global default unchanged).
  void setNestedOffsetForLayer(int index, double x, double y) {
    if (index < 0 || index >= _layers.length) return;
    saveState();
    // Remove clamp to allow free positioning - images can be moved anywhere including off-screen
    _layers[index].nestedOffsetX = x;
    _layers[index].nestedOffsetY = y;
    notifyListeners();
  }

  /// Set per-layer nested scale.
  void setNestedScaleForLayer(int index, double scale) {
    if (index < 0 || index >= _layers.length) return;
    saveState();
    _layers[index].nestedScale = scale.clamp(0.01, 2.0);
    // Also update X, Y scales to match for backward compatibility
    _layers[index].nestedScaleX = scale.clamp(0.01, 2.0);
    _layers[index].nestedScaleY = scale.clamp(0.01, 2.0);
    notifyListeners();
  }

  /// Set per-layer nested scale X, Y separately.
  void setNestedScaleXYForLayer(int index, double scaleX, double scaleY) {
    if (index < 0 || index >= _layers.length) return;
    saveState();
    _layers[index].nestedScaleX = scaleX.clamp(0.01, 2.0);
    _layers[index].nestedScaleY = scaleY.clamp(0.01, 2.0);
    // Update unified scale to average of X and Y for backward compatibility
    _layers[index].nestedScale = ((scaleX + scaleY) / 2).clamp(0.01, 2.0);
    notifyListeners();
  }

  void setNestedOffset(double x, double y) {
    saveState();
    _nestedOffsetX = x.clamp(0.0, 1.0);
    _nestedOffsetY = y.clamp(0.0, 1.0);
    notifyListeners();
  }
  
  void setNestedScale(double scale) {
    saveState();
    _nestedScale = scale.clamp(0.01, 2.0);
    notifyListeners();
  }
  
  List<CanvasImage> get deepZoomLayers {
    if (_layers.isEmpty) return [];
    final startIdx = _activeIndex ?? 0;
    return _layers.sublist(startIdx);
  }
  
  bool get canDeepZoom => deepZoomLayers.length >= 2;
}
