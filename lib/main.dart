import 'package:flutter/material.dart';
import 'package:lecture10/pages/home_page.dart';
import 'package:lecture10/services/settings_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Windows 桌面使用 FFI 实现 SQLite，必须在使用数据库前完成初始化。
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  runApp(const MainApp());
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  final _settingsService = SettingsService();
  bool _darkMode = false;
  bool _settingsLoaded = false;
  bool _themeSaved = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final darkMode = await _settingsService.loadDarkMode();
    if (!mounted) return;
    setState(() {
      _darkMode = darkMode;
      _settingsLoaded = true;
      _themeSaved = true;
    });
  }

  Future<void> _changeDarkMode(bool value) async {
    // 先更新状态让 MaterialApp 立即换主题，再异步写入本地首选项。
    setState(() {
      _darkMode = value;
      _themeSaved = false;
    });
    await _settingsService.saveDarkMode(value);
    if (!mounted) return;
    setState(() => _themeSaved = true);
  }

  @override
  Widget build(BuildContext context) {
    const seedColor = Colors.indigo;
    return MaterialApp(
      title: 'local_store',
      debugShowCheckedModeBanner: false,
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seedColor),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.dark,
        ),
      ),
      home: _settingsLoaded
          ? HomePage(
              darkMode: _darkMode,
              themeSaved: _themeSaved,
              onDarkModeChanged: _changeDarkMode,
            )
          : const _StartupPage(),
    );
  }
}

class _StartupPage extends StatelessWidget {
  const _StartupPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('正在读取本地设置…'),
          ],
        ),
      ),
    );
  }
}
