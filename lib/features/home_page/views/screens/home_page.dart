import 'package:flutter/material.dart';
import 'package:parallex/Theme/app_colors.dart';
import 'package:provider/provider.dart';

import '../../../../Theme/theme_extension.dart';
import '../../../settings_page/Views/screen/settings_page.dart';
import '../../viewmodels/home_viewmodel.dart';
import '../../viewmodels/project_list_viewmodel.dart';
import '../widgets/buttom_sheet.dart';
import '../widgets/projectslist.dart';
import '../widgets/search_widget.dart';

/// ===============================
/// HomeScreen (Provider Scope)
/// ===============================
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ProjectListViewModel>(
          create: (_) => ProjectListViewModel(),
        ),
        ChangeNotifierProxyProvider<ProjectListViewModel, HomeViewModel>(
          create: (context) =>
              HomeViewModel(context.read<ProjectListViewModel>()),
          update: (context, projectVM, child) => HomeViewModel(projectVM),
        ),
      ],
      child: const _HomeView(),
    );
  }
}

/// ===============================
/// Home View (UI only)
/// ===============================
class _HomeView extends StatefulWidget {
  const _HomeView();

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  // _searchKey removed; using a page-level tap handler instead.

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColorsExtension>()!.colors;

    final homeVM = context.read<HomeViewModel>();

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        backgroundColor: colors.backgroundColor,
        appBar: _HomeAppBar(colors: colors),
        floatingActionButton: _CreateProjectFab(
          colors: colors,
          onPressed: () async {
            // Ensure any focused input is dismissed before opening the sheet.
            FocusManager.instance.primaryFocus?.unfocus();
            final result = await showBottomSheetModal(context);
            homeVM.onCreateResult(result);
          },
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: ProjectSearch(onSearch: homeVM.onSearchChanged),
            ),
            const Expanded(child: ProjectList()),
          ],
        ),
      ),
    );
  }
}

/// ===============================
/// App Bar
/// ===============================
class _HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _HomeAppBar({required this.colors});

  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return AppBar(
      elevation: 0,
      backgroundColor: colors.backgroundColor,
      iconTheme: IconThemeData(color: colors.iconColor),
      title: Text(
        'PARALLEX',
        style: TextStyle(
          color: colors.textColor,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
        ),
      ),
      actions: [
        Consumer<ProjectListViewModel>(
          builder: (context, vm, _) {
            if (!vm.isSelectionActive) {
              return IconButton(
                icon: Icon(Icons.settings, color: colors.iconColor),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsPage()),
                  );
                },
              );
            }

            return Row(
              children: [
                IconButton(
                  icon: Icon(Icons.close, color: colors.iconColor),
                  onPressed: vm.clearSelection,
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_forever,
                    color: Colors.redAccent,
                  ),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Delete selected projects?'),
                        content: const Text('This action cannot be undone.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      await vm.deleteSelected();
                    }
                  },
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

/// ===============================
/// Search Section
/// ===============================
// _SearchSection removed — inlined into _HomeView to support unfocus-on-outside-tap.

/// ===============================
/// Floating Action Button
/// ===============================
class _CreateProjectFab extends StatelessWidget {
  const _CreateProjectFab({required this.colors, required this.onPressed});

  final AppColors colors;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: colors.mainButtons,
        shape: BoxShape.circle,
        border: Border.all(color: colors.buttonColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: colors.buttonColor.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: IconButton(
        icon: const Icon(Icons.edit_calendar_rounded),
        iconSize: 40,
        color: colors.iconColor,
        onPressed: onPressed,
      ),
    );
  }
}
