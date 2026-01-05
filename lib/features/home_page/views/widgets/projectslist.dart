import 'package:flutter/material.dart';
import 'package:parallex/features/canvas_page/views/screens/canvas_screen.dart';
import 'package:provider/provider.dart';
import '../../../../Theme/theme_extension.dart';
import '../../../../core/db/models/projects_model.dart';
import '../../viewmodels/project_list_viewmodel.dart';

class ProjectList extends StatelessWidget {
  const ProjectList({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProjectListViewModel>();
    final colors = Theme.of(context).extension<AppColorsExtension>()!.colors;

    if (vm.projects.isEmpty && vm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (vm.projects.isEmpty && !vm.isLoading) {
      return const Center(child: Text('No projects'));
    }

    return ListView.builder(
      controller: vm.scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: vm.projects.length + (vm.hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= vm.projects.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final ProjectModel project = vm.projects[index];
        final bool isSelected = vm.selectedIds.contains(project.id);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onLongPress: () => vm.toggleSelection(project.id),
            onTap: () {
              if (vm.isSelectionActive) {
                // When in selection mode, tapping toggles selection instead of navigating.
                vm.toggleSelection(project.id);
                return;
              }

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) {
                    return CanvasScreen(
                        id: project.id,
                        name: project.name,
                        canvasSize: project.canvas);
                  },
                ),
              );
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isSelected
                    ? colors.iconColor.withValues(alpha: 0.12)
                    : Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  // Selection indicator
                  if (vm.isSelectionActive)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Icon(
                        isSelected
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: isSelected
                            ? colors.buttonColor
                            : colors.iconColor.withValues(alpha: 0.7),
                      ),
                    ),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            project.name,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: colors.textColor),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          children: [
                            Icon(
                              _canvasIcon(project.canvas),
                              size: 18,
                              color: colors.iconColor.withValues(alpha: 0.8),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _canvasLabel(project.canvas),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: colors.iconColor
                                          .withValues(alpha: 0.7)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Hide per-item menu when selection mode is active.
                  if (!vm.isSelectionActive)
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'delete') {
                          vm.deleteProject(project.id);
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Delete'),
                            ],
                          ),
                        ),
                      ],
                      icon: Icon(Icons.more_vert, color: colors.iconColor),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

String _canvasLabel(int code) {
  switch (code) {
    case 0:
      return '16:9';
    case 1:
      return '1:1';
    case 2:
      return '9:16';
    case 3:
      return '4:3';
    case 4:
      return '3:2';
    case 5:
      return '2:3';
    default:
      return '';
  }
}

IconData _canvasIcon(int code) {
  switch (code) {
    case 0:
      return Icons.crop_16_9;
    case 1:
      return Icons.crop_square;
    case 2:
      return Icons.crop_portrait;
    default:
      return Icons.aspect_ratio;
  }
}
