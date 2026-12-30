import 'package:shared_preferences/shared_preferences.dart';

/// 封装轻量设置，避免在界面中散落首选项键名。
class SettingsService {
  static const String darkModeKey = 'darkMode';

  Future<bool> loadDarkMode() async {
    final preferences = await SharedPreferences.getInstance();
    // 首次启动没有该键，按作业要求默认使用浅色主题。
    return preferences.getBool(darkModeKey) ?? false;
  }

  Future<void> saveDarkMode(bool value) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(darkModeKey, value);
  }
}
