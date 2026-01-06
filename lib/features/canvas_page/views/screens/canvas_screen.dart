import 'package:flutter/material.dart';
import 'package:parallex/Theme/theme_extension.dart';
import 'package:parallex/features/canvas_page/viewmodels/canvas_viewmodel.dart';
import 'package:parallex/features/canvas_page/views/widgets/appbar.dart';
import 'package:parallex/features/canvas_page/views/widgets/canvas_toolbar.dart';
import 'package:parallex/features/canvas_page/views/widgets/upper_canvas.dart';
import 'package:parallex/features/canvas_page/services/canvas_ratio_mapper.dart';
import 'package:parallex/features/export_page/views/export_page.dart';
import 'package:parallex/features/home_page/services/project_service.dart';
import 'package:provider/provider.dart';

class CanvasScreen extends StatefulWidget {
  final int id;
  final String name;
  final int canvasSize;

  const CanvasScreen(
      {super.key,
      required this.id,
      required this.name,
      required this.canvasSize});

  @override
  State<CanvasScreen> createState() => _CanvasScreenState();
}

class _CanvasScreenState extends State<CanvasScreen> with WidgetsBindingObserver {
  late CanvasController _canvasController;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCanvas();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Save draft when closing
    _saveDraftNow();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // Save draft when app goes to background
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _saveDraftNow();
    }
  }

  Future<void> _initializeCanvas() async {
    _canvasController = CanvasController();
    
    // Set up auto-save callback
    _canvasController.setAutoSaveCallback((draftData) {
      NewProjectRepository.saveDraft(widget.id, draftData);
    });
    
    // Load draft if it exists
    final draftData = await NewProjectRepository.loadDraft(widget.id);
    if (draftData != null && draftData.isNotEmpty) {
      _canvasController.loadFromDraft(draftData);
    }
    
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _saveDraftNow() {
    if (_canvasController.hasLayers) {
      _canvasController.saveDraftNow((draftData) {
        NewProjectRepository.saveDraft(widget.id, draftData);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColorsExtension>()!.colors;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: colors.backgroundColor,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return ChangeNotifierProvider.value(
      value: _canvasController,
      child: Builder(builder: (providerContext) {
        return Scaffold(
          appBar: buildCustomAppBar(
            title: widget.name,
            backgroundColor: colors.backgroundColor,
            textColor: colors.textColor,
            onPreview: () => providerContext.read<CanvasController>().togglePreview(),
            onExport: () {
              final aspectRatio = CanvasRatioMapper.toAspectRatio(widget.canvasSize);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ExportPage(
                    canvasController: _canvasController,
                    aspectRatio: aspectRatio,
                  ),
                ),
              );
            },
          ),
          body: Column(
            children: [
              UpperCanvas(canvasCode: widget.canvasSize),
              // Hide toolbar when in preview mode
              if (!providerContext.watch<CanvasController>().previewMode)
                CanvasToolsBar(canvasCode: widget.canvasSize),
            ],
          ),
        );
      }),
    );
  }
}
