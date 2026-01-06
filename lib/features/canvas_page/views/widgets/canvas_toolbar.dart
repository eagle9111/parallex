import 'package:flutter/material.dart';
import 'package:parallex/features/canvas_page/viewmodels/canvas_viewmodel.dart';
import 'package:parallex/features/canvas_page/models/canvas_image.dart';
import 'package:parallex/Theme/theme_extension.dart';
import 'package:parallex/Theme/app_colors.dart';
import 'package:parallex/features/canvas_page/views/widgets/mask_draw_sheet.dart';
import 'package:parallex/features/canvas_page/views/widgets/image_source_sheet.dart';
import 'package:parallex/features/canvas_page/services/canvas_ratio_mapper.dart';
import 'package:provider/provider.dart';

class CanvasToolsBar extends StatelessWidget {
  final int canvasCode;

  const CanvasToolsBar({super.key, required this.canvasCode});

  // _generateCircleMask removed — circle selection now uses `BorderShape.circle`
  // and the view enforces a square bounding box + ClipOval so circles stay perfect.

  @override
  Widget build(BuildContext context) {
    final appColors = Theme.of(context).extension<AppColorsExtension>()!.colors;
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(16),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                // Border tool (styled)
                _styledToolButton(
            context,
            appColors,
            icon: Icons.border_outer,
            label: 'Border',
            onPressed: () {
              final canvas = context.read<CanvasController>();
              final active = canvas.activeLayer;
              if (active == null || !active.resizable) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text(
                          'Select a non-background image to add a border')),
                );
                return;
              }

              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) {
                  // local state for the thickness slider
                  double localWidth = canvas.activeLayer?.borderWidth ?? 3.0;
                  return StatefulBuilder(builder: (ctx, setState) {
                    // constrain sheet height and make scrollable to avoid overflow
                    final maxHeight = MediaQuery.of(ctx).size.height * 0.65;
                    return Padding(
                      padding: EdgeInsets.only(
                        left: 16.0,
                        right: 16.0,
                        top: 16.0,
                        bottom: MediaQuery.of(ctx).viewInsets.bottom + 16.0,
                      ),
                      child: SizedBox(
                        height: maxHeight,
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ListTile(
                                leading: const Icon(Icons.crop_square),
                                title: const Text('Rectangle'),
                                onTap: () {
                                  canvas.setActiveLayerMask(null);
                                  canvas.setActiveLayerBorder(
                                      BorderShape.rectangle,
                                      color: appColors.buttonColor,
                                      width: localWidth);
                                  Navigator.pop(context);
                                },
                              ),
                              ListTile(
                                leading: const Icon(Icons.square_outlined),
                                title: const Text('Square'),
                                onTap: () {
                                  canvas.setActiveLayerMask(null);
                                  canvas.setActiveLayerBorder(
                                      BorderShape.square,
                                      color: appColors.buttonColor,
                                      width: localWidth);
                                  Navigator.pop(context);
                                },
                              ),
                              ListTile(
                                leading: const Icon(Icons.crop_7_5),
                                title: const Text('Rounded rect'),
                                onTap: () {
                                  canvas.setActiveLayerMask(null);
                                  canvas.setActiveLayerBorder(
                                      BorderShape.roundedRectangle,
                                      color: appColors.buttonColor,
                                      width: localWidth);
                                  Navigator.pop(context);
                                },
                              ),
                              ListTile(
                                leading: const Icon(Icons.circle),
                                title: const Text('Circle'),
                                onTap: () {
                                  canvas.setActiveLayerMask(null);
                                  canvas.setActiveLayerBorder(
                                      BorderShape.circle,
                                      color: appColors.buttonColor,
                                      width: localWidth);
                                  Navigator.pop(context);
                                },
                              ),
                              ListTile(
                                leading: const Icon(Icons.terrain),
                                title: const Text('Ellipse'),
                                onTap: () {
                                  canvas.setActiveLayerMask(null);
                                  canvas.setActiveLayerBorder(
                                      BorderShape.ellipse,
                                      color: appColors.buttonColor,
                                      width: localWidth);
                                  Navigator.pop(context);
                                },
                              ),
                              ListTile(
                                leading: const Icon(Icons.change_history),
                                title: const Text('Triangle'),
                                onTap: () {
                                  canvas.setActiveLayerMask(null);
                                  canvas.setActiveLayerBorder(
                                      BorderShape.triangle,
                                      color: appColors.buttonColor,
                                      width: localWidth);
                                  Navigator.pop(context);
                                },
                              ),
                              ListTile(
                                leading: const Icon(Icons.star),
                                title: const Text('Star'),
                                onTap: () {
                                  canvas.setActiveLayerMask(null);
                                  canvas.setActiveLayerBorder(BorderShape.star,
                                      color: appColors.buttonColor,
                                      width: localWidth);
                                  Navigator.pop(context);
                                },
                              ),
                              ListTile(
                                leading: const Icon(Icons.widgets),
                                title: const Text('Hexagon'),
                                onTap: () {
                                  canvas.setActiveLayerMask(null);
                                  canvas.setActiveLayerBorder(
                                      BorderShape.hexagon,
                                      color: appColors.buttonColor,
                                      width: localWidth);
                                  Navigator.pop(context);
                                },
                              ),
                              ListTile(
                                leading: const Icon(Icons.category),
                                title: const Text('Pentagon'),
                                onTap: () {
                                  canvas.setActiveLayerMask(null);
                                  canvas.setActiveLayerBorder(
                                      BorderShape.pentagon,
                                      color: appColors.buttonColor,
                                      width: localWidth);
                                  Navigator.pop(context);
                                },
                              ),
                              ListTile(
                                leading: const Icon(Icons.favorite),
                                title: const Text('Heart'),
                                onTap: () {
                                  canvas.setActiveLayerMask(null);
                                  canvas.setActiveLayerBorder(BorderShape.heart,
                                      color: appColors.buttonColor,
                                      width: localWidth);
                                  Navigator.pop(context);
                                },
                              ),
                              const Divider(),
                              // Thickness control (kept persistent and interactive)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8.0),
                                child: Row(
                                  children: [
                                    const Text('Thickness'),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Slider(
                                        value: localWidth.clamp(0.0, 40.0),
                                        min: 0.0,
                                        max: 40.0,
                                        divisions: 40,
                                        label: localWidth.toStringAsFixed(1),
                                        onChanged: (v) {
                                          setState(() => localWidth = v);
                                          canvas.setActiveLayerBorder(
                                              canvas.activeLayer?.borderShape ??
                                                  BorderShape.rectangle,
                                              width: v);
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    // Clear icon retained for quick action
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () {
                                        // remove border
                                        canvas.setActiveLayerBorder(
                                            BorderShape.none);
                                        canvas.setActiveLayerMask(null);
                                        Navigator.pop(context);
                                      },
                                    )
                                  ],
                                ),
                              ),
                              const Divider(),
                              // Color palette (horizontal scroll)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8.0),
                                child: SizedBox(
                                  height: 44,
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: [
                                        const SizedBox(width: 6),
                                        _colorOption(Colors.white, () {
                                          canvas.setActiveLayerBorder(
                                              canvas.activeLayer?.borderShape ??
                                                  BorderShape.rectangle,
                                              color: Colors.white);
                                          Navigator.pop(context);
                                        }),
                                        const SizedBox(width: 8),
                                        _colorOption(Colors.black, () {
                                          canvas.setActiveLayerBorder(
                                              canvas.activeLayer?.borderShape ??
                                                  BorderShape.rectangle,
                                              color: Colors.black);
                                          Navigator.pop(context);
                                        }),
                                        const SizedBox(width: 8),
                                        _colorOption(Colors.red, () {
                                          canvas.setActiveLayerBorder(
                                              canvas.activeLayer?.borderShape ??
                                                  BorderShape.rectangle,
                                              color: Colors.red);
                                          Navigator.pop(context);
                                        }),
                                        const SizedBox(width: 8),
                                        _colorOption(Colors.green, () {
                                          canvas.setActiveLayerBorder(
                                              canvas.activeLayer?.borderShape ??
                                                  BorderShape.rectangle,
                                              color: Colors.green);
                                          Navigator.pop(context);
                                        }),
                                        const SizedBox(width: 8),
                                        _colorOption(Colors.blue, () {
                                          canvas.setActiveLayerBorder(
                                              canvas.activeLayer?.borderShape ??
                                                  BorderShape.rectangle,
                                              color: Colors.blue);
                                          Navigator.pop(context);
                                        }),
                                        const SizedBox(width: 8),
                                        _colorOption(Colors.purple, () {
                                          canvas.setActiveLayerBorder(
                                              canvas.activeLayer?.borderShape ??
                                                  BorderShape.rectangle,
                                              color: Colors.purple);
                                          Navigator.pop(context);
                                        }),
                                        const SizedBox(width: 8),
                                        _colorOption(Colors.orange, () {
                                          canvas.setActiveLayerBorder(
                                              canvas.activeLayer?.borderShape ??
                                                  BorderShape.rectangle,
                                              color: Colors.orange);
                                          Navigator.pop(context);
                                        }),
                                        const SizedBox(width: 8),
                                        _colorOption(Colors.teal, () {
                                          canvas.setActiveLayerBorder(
                                              canvas.activeLayer?.borderShape ??
                                                  BorderShape.rectangle,
                                              color: Colors.teal);
                                          Navigator.pop(context);
                                        }),
                                        const SizedBox(width: 8),
                                        GestureDetector(
                                          onTap: () async {
                                            Navigator.pop(context);
                                            await _showRGBAColorPicker(
                                                context, canvas);
                                          },
                                          child: Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: Colors.grey[200],
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                  color: Colors.black12),
                                            ),
                                            child: const Center(
                                                child: Icon(Icons.colorize,
                                                    size: 18)),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const Divider(),
                              ListTile(
                                leading: const Icon(Icons.clear),
                                title: const Text('None'),
                                onTap: () {
                                  canvas.setActiveLayerBorder(BorderShape.none);
                                  canvas.setActiveLayerMask(null);
                                  Navigator.pop(context);
                                },
                              ),
                              const SizedBox(height: 8),
                              // Prominent action row: Clear Border + Close
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () {
                                        canvas.setActiveLayerBorder(
                                            BorderShape.none);
                                        canvas.setActiveLayerMask(null);
                                        Navigator.pop(context);
                                      },
                                      child: const Text('Clear Border'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Done'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ),
                      ),
                    );
                  });
                },
              );
            },
          ),
          SizedBox(width: constraints.maxWidth > 600 ? 32 : 16),

          // Crop tool
          _styledToolButton(
            context,
            appColors,
            icon: Icons.crop,
            label: 'Crop',
            onPressed: () {
              final canvas = context.read<CanvasController>();
              final active = canvas.activeLayer;
              if (active == null || !active.resizable) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Select a non-background image to crop')),
                );
                return;
              }

              showModalBottomSheet(
                context: context,
                builder: (_) {
                  return Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ListTile(
                            leading: const Icon(Icons.replay),
                            title: const Text('Reset to original'),
                            subtitle: const Text(
                                'Remove crop and restore full imported image'),
                            onTap: () {
                              // Restore the original full image (or remove any mask) for the active layer.
                              canvas.clearActiveLayerCrop();
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text('Restored original full image')),
                              );
                            },
                          ),
                          ListTile(
                            leading: const Icon(Icons.crop),
                            title: const Text('Normal crop'),
                            subtitle: const Text('Rectangle / Square / Circle'),
                            onTap: () async {
                            Navigator.pop(context);
                            // Open gallery-style cropper and perform destructive crop if user confirms.
                            // Do not show the underlay (previous layer) under the crop preview;
                            // the crop sheet should display only the current image to avoid a doubled/ghosted look.
                            final cropSourcePath =
                                active.originalAssetPath ?? active.assetPath;
                            final aspect = CanvasRatioMapper.toAspectRatio(canvasCode);
                            final targetSize = canvas.renderedCanvasSize;
                            final croppedPath = await showImageCropSheet(
                              context: context,
                              backgroundImagePath: cropSourcePath,
                              underlayImagePath: null,
                              topImageOpacity: 1.0,
                              targetAspectRatio: aspect,
                              targetCanvasSize: targetSize,
                              initialBorderWidth:
                                  canvas.activeLayer?.borderWidth ?? 3.0,
                              onDone: (normalizedPoints, color, width) {
                                // Backwards-compatible: if caller wants mask instead of destructive crop.
                                canvas.setActiveLayerMask(normalizedPoints);
                                canvas.setActiveLayerBorder(
                                    BorderShape.rectangle,
                                    width: width,
                                    color: Colors.transparent);
                              },
                            );

                            if (croppedPath != null && croppedPath.isNotEmpty) {
                              // Replace the active layer with the cropped image (destructive crop).
                              canvas.replaceActiveLayerWithPath(croppedPath);
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content:
                                          Text('Cropped image applied to selected layer')));
                            }
                          },
                        ),
                        ListTile(
                          leading: const Icon(Icons.brush),
                          title: const Text('Freehand crop'),
                          subtitle: const Text('Draw a custom crop mask'),
                          onTap: () {
                            Navigator.pop(context);
                            // For freehand crop: open the sheet showing the original (pre-crop) image
                            // and provide the previous layer (if any) as the overlay preview so users can toggle.
                            final prevLayerPath = (canvas.layers
                                        .indexOf(active) >
                                    0)
                                ? canvas
                                    .layers[canvas.layers.indexOf(active) - 1]
                                    .assetPath
                                : null;
                            // Use the active layer's current asset so the drawn mask maps 1:1 to the canvas layer.
                            final aspect = CanvasRatioMapper.toAspectRatio(canvasCode);
                            final targetSize = canvas.renderedCanvasSize;
                            showMaskDrawSheet(
                              context: context,
                              backgroundImagePath: active.assetPath,
                              underlayImagePath: prevLayerPath,
                              topImageOpacity: 1.0,
                              targetAspectRatio: aspect,
                              targetCanvasSize: targetSize,
                              initialBorderWidth:
                                  canvas.activeLayer?.borderWidth ?? 3.0,
                              onDone: (normalizedPoints, color, width) {
                                canvas.setActiveLayerMask(normalizedPoints);
                                // Apply mask without colored border
                                canvas.setActiveLayerBorder(
                                    BorderShape.rectangle,
                                    width: width,
                                    color: Colors.transparent);
                              },
                            );
                          },
                        ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
          SizedBox(width: constraints.maxWidth > 600 ? 32 : 16),

          // Image import tool (styled)
          _styledToolButton(
            context,
            appColors,
            icon: Icons.image_outlined,
            label: 'Image',
            onPressed: () {
              final canvas = context.read<CanvasController>();
              if (!canvas.canAddMoreLayers) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                        'Maximum ${CanvasController.maxLayers} images allowed'),
                    duration: Duration(seconds: 2),
                  ),
                );
                return;
              }
              showImageSourceSheet(
                context: context,
                onFilesSelected: (files) {
                  final canvas = context.read<CanvasController>();
                  final beforeCount = canvas.layers.length;
                  canvas.addFiles(files);
                  final afterCount = canvas.layers.length;
                  final added = afterCount - beforeCount;

                  if (added < files.length) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            'Added $added of ${files.length} images (max ${CanvasController.maxLayers} reached)'),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
                onUrlSelected: (url) {
                  final canvas = context.read<CanvasController>();
                  if (!canvas.canAddMoreLayers) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Maximum ${CanvasController.maxLayers} images allowed'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                    return;
                  }
                  canvas.addNetwork(url);
                },
              );
            },
          ),
          SizedBox(width: constraints.maxWidth > 600 ? 32 : 16),

          // Nested position tool (for adjusting where the nested image appears)
          _styledToolButton(
            context,
            appColors,
            icon: Icons.center_focus_strong,
            label: 'Position',
            onPressed: () {
              final canvas = context.read<CanvasController>();
              if (canvas.layers.length < 2) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Add more images for deep zoom')),
                );
                return;
              }

              showModalBottomSheet(
                context: context,
                builder: (_) => _NestedPositionSheet(canvas: canvas),
              );
            },
          ),
          SizedBox(width: constraints.maxWidth > 600 ? 32 : 16),

          // Nested scale tool
          _styledToolButton(
            context,
            appColors,
            icon: Icons.zoom_in,
            label: 'Scale',
            onPressed: () {
              final canvas = context.read<CanvasController>();
              if (canvas.layers.length < 2) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Add more images for deep zoom')),
                );
                return;
              }

              showModalBottomSheet(
                context: context,
                builder: (_) => _NestedScaleSheet(canvas: canvas),
              );
            },
          ),
              ],
            ),
          );
        },
      ),
    );
  }
}

Widget _colorOption(Color color, VoidCallback onTap) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black12),
      ),
    ),
  );
}

Widget _styledToolButton(BuildContext context, AppColors appColors,
    {required IconData icon,
    required String label,
    required VoidCallback onPressed}) {
  final colors = Theme.of(context).colorScheme;
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          gradient: appColors.mainButtons,
          borderRadius: BorderRadius.circular(12),
        ),
        child: IconButton(
          icon: Icon(icon, size: 20),
          color: appColors.iconColor,
          onPressed: onPressed,
        ),
      ),
      const SizedBox(height: 6),
      Text(label,
          style: TextStyle(
              fontSize: 12, color: colors.onSurface.withValues(alpha: 0.7))),
    ],
  );
}

Future<void> _showRGBAColorPicker(
    BuildContext context, CanvasController canvas) async {
  int r = 255, g = 255, b = 255;
  double a = 1.0;

  final result = await showDialog<Color?>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        title: const Text('Custom RGBA color'),
        content: StatefulBuilder(builder: (context, setState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(height: 6),
              Container(
                width: double.infinity,
                height: 44,
                decoration: BoxDecoration(
                  color: Color.fromARGB((a * 255).round(), r, g, b),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 12),
              Row(children: [
                const Text('R'),
                const SizedBox(width: 8),
                Expanded(
                    child: Slider(
                        value: r.toDouble(),
                        min: 0,
                        max: 255,
                        onChanged: (v) => setState(() => r = v.round()))),
                const SizedBox(width: 8),
                Text(r.toString()),
              ]),
              Row(children: [
                const Text('G'),
                const SizedBox(width: 8),
                Expanded(
                    child: Slider(
                        value: g.toDouble(),
                        min: 0,
                        max: 255,
                        onChanged: (v) => setState(() => g = v.round()))),
                const SizedBox(width: 8),
                Text(g.toString()),
              ]),
              Row(children: [
                const Text('B'),
                const SizedBox(width: 8),
                Expanded(
                    child: Slider(
                        value: b.toDouble(),
                        min: 0,
                        max: 255,
                        onChanged: (v) => setState(() => b = v.round()))),
                const SizedBox(width: 8),
                Text(b.toString()),
              ]),
              Row(children: [
                const Text('A'),
                const SizedBox(width: 8),
                Expanded(
                    child: Slider(
                        value: a,
                        min: 0.0,
                        max: 1.0,
                        onChanged: (v) => setState(() => a = v))),
                const SizedBox(width: 8),
                Text('${(a * 100).round()}%'),
              ]),
            ],
          );
        }),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, null),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final color = Color.fromARGB((a * 255).round(), r, g, b);
              Navigator.pop(ctx, color);
            },
            child: const Text('OK'),
          ),
        ],
      );
    },
  );

  if (result != null) {
    canvas.setActiveLayerBorder(
        canvas.activeLayer?.borderShape ?? BorderShape.rectangle,
        color: result);
  }
}

// _ToolItem removed; toolbar uses styled buttons instead.

/// Sheet for adjusting nested image position for deep zoom
class _NestedPositionSheet extends StatefulWidget {
  final CanvasController canvas;

  const _NestedPositionSheet({required this.canvas});

  @override
  State<_NestedPositionSheet> createState() => _NestedPositionSheetState();
}

class _NestedPositionSheetState extends State<_NestedPositionSheet> {
  late double _xPos;
  late double _yPos;

  @override
  void initState() {
    super.initState();
    final idx = widget.canvas.activeIndex;
    _xPos = widget.canvas.nestedOffsetXForIndex(idx);
    _yPos = widget.canvas.nestedOffsetYForIndex(idx);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Text(
                'Nested Image Position',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Adjust where the nested image appears inside the parent',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              Text('Horizontal: ${(_xPos * 100).toStringAsFixed(0)}%'),
              Slider(
                value: _xPos,
                min: 0.0,
                max: 1.0,
                onChanged: (v) {
                  setState(() => _xPos = v);
                  final idx = widget.canvas.activeIndex;
                  if (idx != null)
                    widget.canvas.setNestedOffsetForLayer(idx, _xPos, _yPos);
                },
              ),
              const SizedBox(height: 12),
              Text('Vertical: ${(_yPos * 100).toStringAsFixed(0)}%'),
              Slider(
                value: _yPos,
                min: 0.0,
                max: 1.0,
                onChanged: (v) {
                  setState(() => _yPos = v);
                  final idx = widget.canvas.activeIndex;
                  if (idx != null)
                    widget.canvas.setNestedOffsetForLayer(idx, _xPos, _yPos);
                },
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _quickPosButton('Top-Left', 0.1, 0.1),
                    const SizedBox(width: 8),
                    _quickPosButton('Center', 0.5, 0.5),
                    const SizedBox(width: 8),
                    _quickPosButton('Bottom-Right', 0.9, 0.9),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickPosButton(String label, double x, double y) {
    return OutlinedButton(
      onPressed: () {
        setState(() {
          _xPos = x;
          _yPos = y;
        });
        final idx = widget.canvas.activeIndex;
        if (idx != null) widget.canvas.setNestedOffsetForLayer(idx, x, y);
      },
      child: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }
}

/// Sheet for adjusting nested image scale for deep zoom
class _NestedScaleSheet extends StatefulWidget {
  final CanvasController canvas;

  const _NestedScaleSheet({required this.canvas});

  @override
  State<_NestedScaleSheet> createState() => _NestedScaleSheetState();
}

class _NestedScaleSheetState extends State<_NestedScaleSheet> {
  late double _scale;
  late double _scaleX;
  late double _scaleY;

  @override
  void initState() {
    super.initState();
    final idx = widget.canvas.activeIndex;
    if (idx != null && idx >= 0 && idx < widget.canvas.layers.length) {
      final layer = widget.canvas.layers[idx];
      _scale = layer.nestedScale.clamp(0.01, 2.0);
      _scaleX = layer.nestedScaleX.clamp(0.01, 2.0);
      _scaleY = layer.nestedScaleY.clamp(0.01, 2.0);
    } else {
      _scale = 0.35;
      _scaleX = 0.35;
      _scaleY = 0.35;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Text(
                'Nested Image Scale',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Adjust the size of nested images for the deep zoom effect',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
            // Unified scale slider (wider range)
            Text('Unified Scale: ${(_scale * 100).toStringAsFixed(1)}%'),
            Slider(
              value: _scale.clamp(0.01, 2.0),
              min: 0.01,
              max: 2.0,
              divisions: 99,
              onChanged: (v) {
                setState(() {
                  _scale = v;
                  _scaleX = v;
                  _scaleY = v;
                });
                final idx = widget.canvas.activeIndex;
                if (idx != null) {
                  widget.canvas.setNestedScaleXYForLayer(idx, _scaleX, _scaleY);
                }
              },
            ),
            const SizedBox(height: 24),
            // X Scale slider
            Text('X Scale: ${(_scaleX * 100).toStringAsFixed(1)}%'),
            Slider(
              value: _scaleX.clamp(0.01, 2.0),
              min: 0.01,
              max: 2.0,
              divisions: 99,
              onChanged: (v) {
                setState(() => _scaleX = v);
                final idx = widget.canvas.activeIndex;
                if (idx != null) {
                  widget.canvas.setNestedScaleXYForLayer(idx, _scaleX, _scaleY);
                }
              },
            ),
            const SizedBox(height: 16),
            // Y Scale slider
            Text('Y Scale: ${(_scaleY * 100).toStringAsFixed(1)}%'),
            Slider(
              value: _scaleY.clamp(0.01, 2.0),
              min: 0.01,
              max: 2.0,
              divisions: 99,
              onChanged: (v) {
                setState(() => _scaleY = v);
                final idx = widget.canvas.activeIndex;
                if (idx != null) {
                  widget.canvas.setNestedScaleXYForLayer(idx, _scaleX, _scaleY);
                }
              },
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _quickScaleButton('Tiny', 0.05),
                  const SizedBox(width: 8),
                  _quickScaleButton('Small', 0.2),
                  const SizedBox(width: 8),
                  _quickScaleButton('Medium', 0.5),
                  const SizedBox(width: 8),
                  _quickScaleButton('Large', 1.0),
                  const SizedBox(width: 8),
                  _quickScaleButton('Huge', 2.0),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickScaleButton(String label, double scale) {
    return OutlinedButton(
      onPressed: () {
        setState(() {
          _scale = scale;
          _scaleX = scale;
          _scaleY = scale;
        });
        final idx = widget.canvas.activeIndex;
        if (idx != null) {
          widget.canvas.setNestedScaleXYForLayer(idx, _scaleX, _scaleY);
        }
      },
      child: Text(label, style: const TextStyle(fontSize: 11)),
    );
  }
}
