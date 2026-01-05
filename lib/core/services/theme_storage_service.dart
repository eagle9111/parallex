import 'package:shared_preferences/shared_preferences.dart';

class ThemeStorageService {
  static const _keyIsDark = 'is_dark';

  Future<void> saveTheme(bool isDark) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsDark, isDark);
  }

  Future<bool> loadTheme() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsDark) ?? false;
  }
}
