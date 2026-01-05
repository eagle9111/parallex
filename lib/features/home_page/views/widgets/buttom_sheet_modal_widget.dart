import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../Theme/theme_extension.dart';
import '../../viewmodels/create_project_viewmodel.dart';
import '../../models/canvas_ratio.dart';

class BottomSheetContent extends StatelessWidget {
  const BottomSheetContent({super.key});

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<AppColorsExtension>()!.colors;

    final vm = context.watch<CreateProjectViewModel>();

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          24 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: colors.iconColor.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            Text(
              'New Project',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: colors.textColor,
              ),
            ),

            const SizedBox(height: 20),

            TextField(
              controller: vm.nameController,
              onChanged: vm.onNameChanged,
              maxLength: CreateProjectViewModel.maxNameLength,
              decoration: InputDecoration(
                errorText: vm.nameError,
                prefixIcon: Icon(
                  Icons.folder_outlined,
                  color: colors.iconColor.withValues(alpha: 0.7),
                ),
                hintText: 'Project name',
                filled: true,
                fillColor: colors.iconColor.withValues(alpha: 0.1),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 20),
            // Canvas ratio selector
            Text(
              'Canvas ratio',
              style: TextStyle(
                color: colors.textColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _CanvasOption(
                  label: '16:9',
                  selected: vm.selectedRatio == CanvasRatio.landscape16x9,
                  onTap: () => vm.setCanvasRatio(CanvasRatio.landscape16x9),
                ),
                _CanvasOption(
                  label: '4:3',
                  selected: vm.selectedRatio == CanvasRatio.landscape4x3,
                  onTap: () => vm.setCanvasRatio(CanvasRatio.landscape4x3),
                ),
                _CanvasOption(
                  label: '3:2',
                  selected: vm.selectedRatio == CanvasRatio.landscape3x2,
                  onTap: () => vm.setCanvasRatio(CanvasRatio.landscape3x2),
                ),
                _CanvasOption(
                  label: '1:1',
                  selected: vm.selectedRatio == CanvasRatio.square1x1,
                  onTap: () => vm.setCanvasRatio(CanvasRatio.square1x1),
                ),
                _CanvasOption(
                  label: '2:3',
                  selected: vm.selectedRatio == CanvasRatio.portrait2x3,
                  onTap: () => vm.setCanvasRatio(CanvasRatio.portrait2x3),
                ),
                _CanvasOption(
                  label: '9:16',
                  selected: vm.selectedRatio == CanvasRatio.portrait9x16,
                  onTap: () => vm.setCanvasRatio(CanvasRatio.portrait9x16),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Center(
              child: ElevatedButton(
                onPressed: (!vm.isValid || vm.isLoading)
                    ? null
                    : () async {
                  final success = await vm.createProject();
                  if (success && context.mounted) {
                    Navigator.of(context).pop(true);
                  }
                },
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Ink(
                  decoration: BoxDecoration(
                    gradient: colors.mainButtons,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 36,
                      vertical: 14,
                    ),
                    child: vm.isLoading
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Text(
                      'Create Project',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CanvasOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CanvasOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColorsExtension>()!.colors;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? colors.buttonColor.withValues(alpha: 0.12)
              : colors.iconColor.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
          border: selected ? Border.all(color: colors.buttonColor) : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: selected ? colors.buttonColor : colors.textColor,
          ),
        ),
      ),
    );
  }
}
