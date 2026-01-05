import 'package:flutter/material.dart';
import 'package:parallex/Theme/theme_extension.dart';
import 'package:parallex/features/canvas_page/viewmodels/canvas_viewmodel.dart';
import 'package:parallex/features/canvas_page/views/widgets/appbar.dart';
import 'package:parallex/features/canvas_page/views/widgets/canvas_toolbar.dart';
import 'package:parallex/features/canvas_page/views/widgets/upper_canvas.dart';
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

class _CanvasScreenState extends State<CanvasScreen> {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColorsExtension>()!.colors;

    return ChangeNotifierProvider(
      create: (_) => CanvasController(),
      // Use a Builder so the Scaffold (and appBar callbacks) use a BuildContext
      // that is a descendant of the Provider we just created.
      child: Builder(builder: (providerContext) {
        return Scaffold(
          appBar: buildCustomAppBar(
            title: widget.name,
            backgroundColor: colors.backgroundColor,
            textColor: colors.textColor,
            onPreview: () => providerContext.read<CanvasController>().togglePreview(),
            onExport: () {},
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
