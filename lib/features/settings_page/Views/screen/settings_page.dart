import 'package:flutter/material.dart';
import 'package:parallex/Theme/theme_extension.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/themechange_viewmodel.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SettingsViewModel>();
    final colors = Theme.of(context).extension<AppColorsExtension>()!.colors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: colors.backgroundColor,
      ),

      body: Center(
        child: Switch.adaptive(value: vm.isDark, onChanged: vm.toggleTheme),
      ),
    );
  }
}
