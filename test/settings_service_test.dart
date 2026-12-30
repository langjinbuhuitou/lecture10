import 'package:flutter_test/flutter_test.dart';
import 'package:lecture10/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('darkMode 不存在时默认返回 false', () async {
    final service = SettingsService();
    expect(await service.loadDarkMode(), isFalse);
  });

  test('darkMode 保存后可重新读取', () async {
    final service = SettingsService();
    await service.saveDarkMode(true);

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool(SettingsService.darkModeKey), isTrue);
    expect(await service.loadDarkMode(), isTrue);
  });
}
