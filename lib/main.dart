import 'package:flutter/material.dart';
import 'package:parallex/features/home_page/views/screens/home_page.dart';
import 'package:provider/provider.dart';
import 'core/services/db_intialization.dart';
import 'core/services/theme_storage_service.dart';
import 'features/settings_page/viewmodels/themechange_viewmodel.dart';
import './Theme/dark_theme.dart';
import './Theme/light_theme.dart';
import './Theme/theme_extension.dart';
import './Theme/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseService.initialize();
  final storage = ThemeStorageService();
  final isDark = await storage.loadTheme();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => SettingsViewModel(storage, isDark),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<SettingsViewModel>().isDark;
    final AppColors appColors = isDark ? AppDarkColors() : AppLightColors();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: isDark ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: appColors.backgroundColor,
        primaryColor: appColors.buttonColor,
        appBarTheme: AppBarTheme(
          backgroundColor: appColors.buttonColor,
          iconTheme: IconThemeData(color: appColors.iconColor),
          titleTextStyle: TextStyle(color: appColors.textColor, fontSize: 20),
          elevation: 0,
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: appColors.buttonColor,
          foregroundColor: appColors.iconColor,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: appColors.backgroundColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          prefixIconColor: appColors.iconColor,
          suffixIconColor: appColors.iconColor,
        ),
        cardColor: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF6F6F6),
        extensions: [AppColorsExtension(colors: appColors)],
      ),
      home: const HomeScreen(),
    );
  }
}
