import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import '../../canvas_page/viewmodels/canvas_viewmodel.dart';
import '../services/resolution.dart';
import '../services/background_job.dart';
import '../services/png_save.dart';
import '../services/jpg_save.dart';
import '../services/json_save.dart';
import '../services/deepzoom_save.dart';
import '../widgets/loader.dart';
import '../widgets/main_wdiget.dart';

class ExportPage extends StatefulWidget {
  final CanvasController canvasController;
  final double aspectRatio;

  const ExportPage({
    super.key,
    required this.canvasController,
    required this.aspectRatio,
  });

  @override
  State<ExportPage> createState() => _ExportPageState();
}

class _ExportPageState extends State<ExportPage> {
  bool _isExporting = false;
  double _exportProgress = 0.0;
  String? _exportMessage;
  String? _exportError;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    // Get resolutions based on aspect ratio
    final resolutions = ExportResolution.getResolutionsForAspectRatio(
      widget.aspectRatio,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Export Canvas'),
        backgroundColor: colors.surfaceContainerHighest,
      ),
      body: Stack(
        children: [
          ExportMainWidget(
            resolutions: resolutions,
            aspectRatio: widget.aspectRatio,
            onExport: _handleExport,
          ),
          if (_isExporting)
            ExportLoader(
              message: _exportMessage ?? 'Exporting...',
              progress: _exportProgress > 0 ? _exportProgress : null,
            ),
          if (_exportError != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Material(
                color: colors.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: colors.onErrorContainer),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _exportError!,
                          style: TextStyle(color: colors.onErrorContainer),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: colors.onErrorContainer),
                        onPressed: () {
                          setState(() {
                            _exportError = null;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _handleExport(
    ExportFormat format,
    ExportResolution resolution,
  ) async {
    // Check permissions
    final hasPermission = await _requestStoragePermission();
    if (!hasPermission) {
      setState(() {
        _exportError = 'Storage permission is required to export files';
      });
      return;
    }

    setState(() {
      _isExporting = true;
      _exportProgress = 0.0;
      _exportMessage = 'Preparing export...';
      _exportError = null;
    });

    try {
      // Get output directory
      final outputDir = await _getOutputDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'export_$timestamp.${format.extension}';
      final outputPath = '${outputDir.path}/$fileName';

      setState(() {
        _exportProgress = 0.1;
        _exportMessage = 'Rendering canvas...';
      });

      // Get canvas data
      final layers = widget.canvasController.layers;
      final activeIndex = widget.canvasController.activeIndex;
      final nestedOffsetX = widget.canvasController.nestedOffsetX;
      final nestedOffsetY = widget.canvasController.nestedOffsetY;
      final nestedScale = widget.canvasController.nestedScale;

      if (layers.isEmpty) {
        throw Exception('No layers to export');
      }

      setState(() {
        _exportProgress = 0.3;
        _exportMessage = 'Exporting ${format.name}...';
      });

      // Export based on format
      ExportResult result;
      switch (format) {
        case ExportFormat.png:
          result = await exportPng(
            layers: layers,
            activeIndex: activeIndex,
            nestedOffsetX: nestedOffsetX,
            nestedOffsetY: nestedOffsetY,
            nestedScale: nestedScale,
            width: resolution.width,
            height: resolution.height,
            outputPath: outputPath,
            context: context,
          );
          break;
        case ExportFormat.jpg:
          result = await exportJpg(
            layers: layers,
            activeIndex: activeIndex,
            nestedOffsetX: nestedOffsetX,
            nestedOffsetY: nestedOffsetY,
            nestedScale: nestedScale,
            width: resolution.width,
            height: resolution.height,
            outputPath: outputPath,
            quality: 95, // Could be made configurable
            context: context,
          );
          break;
        case ExportFormat.json:
          result = await exportJson(
            layers: layers,
            activeIndex: activeIndex,
            nestedOffsetX: nestedOffsetX,
            nestedOffsetY: nestedOffsetY,
            nestedScale: nestedScale,
            outputPath: outputPath,
          );
          break;
        case ExportFormat.deepzoom:
          result = await exportDeepZoom(
            layers: layers,
            activeIndex: activeIndex,
            nestedOffsetX: nestedOffsetX,
            nestedOffsetY: nestedOffsetY,
            nestedScale: nestedScale,
            width: resolution.width,
            height: resolution.height,
            outputPath: outputPath,
            context: context,
          );
          break;
      }

      setState(() {
        _exportProgress = 0.9;
        _exportMessage = 'Finalizing...';
      });

      if (result.success) {
        setState(() {
          _exportProgress = 1.0;
          _exportMessage = 'Export completed!';
        });

        // Show success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Exported to: ${result.filePath}'),
              action: SnackBarAction(
                label: 'OK',
                onPressed: () {},
              ),
            ),
          );
        }

        // Wait a bit then close
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) {
          Navigator.of(context).pop();
        }
      } else {
        throw Exception(result.error ?? 'Export failed');
      }
    } catch (e) {
      setState(() {
        _exportError = 'Export failed: $e';
        _isExporting = false;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
          _exportProgress = 0.0;
        });
      }
    }
  }

  Future<bool> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      // For Android 13+ (API 33+), use READ_MEDIA_IMAGES
      // For older versions, use WRITE_EXTERNAL_STORAGE
      final androidInfo = await Permission.storage.status;
      if (androidInfo.isGranted) {
        return true;
      }

      final result = await Permission.storage.request();
      if (result.isGranted) {
        return true;
      }

      // Try photos permission for Android 13+
      final photosResult = await Permission.photos.request();
      return photosResult.isGranted;
    }
    return true; // iOS handled differently
  }

  Future<Directory> _getOutputDirectory() async {
    if (Platform.isAndroid) {
      // Use app's external storage directory
      final directory = await getExternalStorageDirectory();
      if (directory != null) {
        final exportDir = Directory('${directory.path}/Exports');
        if (!await exportDir.exists()) {
          await exportDir.create(recursive: true);
        }
        return exportDir;
      }
    }

    // Fallback to documents directory
    final directory = await getApplicationDocumentsDirectory();
    final exportDir = Directory('${directory.path}/Exports');
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }
    return exportDir;
  }
}

