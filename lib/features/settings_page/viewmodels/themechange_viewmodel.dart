import 'package:flutter/foundation.dart';
import '../../../core/services/theme_storage_service.dart';

class SettingsViewModel extends ChangeNotifier {
  final ThemeStorageService _storage;
  bool _isDark;

  bool get isDark => _isDark;

  SettingsViewModel(this._storage, this._isDark);

  void toggleTheme(bool value) {
    _isDark = value;
    _storage.saveTheme(value);
    notifyListeners();
  }
}
