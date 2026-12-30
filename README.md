# 课堂作业10：local_store（主题记忆与本地备忘录）

- 课程：移动应用开发
- 学号：20251060075　姓名：林金豪
- 对应实践指南：第10课（第12周）本地数据存储

## 一、运行方式

```bash
flutter pub get
flutter run -d windows
flutter build windows --release
```

可执行文件：`build/windows/x64/runner/Release/lecture10.exe`。

Windows 桌面端 sqflite 不能直接用，所以用 `sqflite_common_ffi` 初始化 `databaseFactoryFfi`，其他平台代码结构不变。

## 二、完成的要求

1. 主题记忆（shared_preferences）
   - 键名 `darkMode`，启动时读取，取不到（null）默认浅色。
   - 界面上的开关切换后立即 `setBool` 写入，`MaterialApp` 的明暗主题马上跟着变。
   - 关掉程序重新打开，深色主题仍然生效。
2. sqflite 备忘录增删改查
   - `notes` 表字段：`id`、`title`、`body`、`pinned`、`updatedAt`，`openDatabase` 版本 1，在 `onCreate` 里建表。
   - 新增、编辑共用同一个对话框，标题必填并校验；置顶可切换；删除前有确认。
   - 列表按 `pinned DESC, updatedAt DESC` 排序，置顶的排在前面且带“置顶”标签。
   - 所有数据库操作都 `await`，更新和删除使用 `where` + `whereArgs` 参数化。
3. 关键词搜索
   - 一个搜索框同时查标题和正文，`LIKE` 参数化查询，没有结果时给出友好提示，可一键清空。
4. JSON 导出
   - 按指南案例加了“导出JSON”，写到应用文档目录，用 SnackBar 显示保存结果和路径。
5. 状态提示
   - 页面顶部显示“SQLite 已连接 · SharedPreferences 已加载”和当前显示的记录数。

## 三、目录结构

```
lib/
  main.dart                        # 入口与主题切换
  models/note.dart                 # 笔记模型与字段转换
  services/settings_service.dart   # shared_preferences 主题读写
  services/note_database.dart      # sqflite 建表与增删改查、搜索
  services/note_export_service.dart# 导出 JSON
  pages/home_page.dart             # 列表、搜索、置顶、记录数
  widgets/note_editor_dialog.dart  # 新增/编辑对话框
test/
  note_database_test.dart
  settings_service_test.dart
```

## 四、运行截图

两条笔记（第一条置顶，第二条改过标题）：

![增删改查](docs/screenshots/10-01-crud.png)

按正文关键词 Provider 搜索，只剩一条：

![关键词搜索](docs/screenshots/10-02-search.png)

关掉程序重新打开，深色主题和两条笔记都还在：

![重启保持](docs/screenshots/10-03-theme-restart.png)

## 五、验证结果

- `flutter analyze`：No issues found
- `flutter test`：6 项通过（模型字段转换、新增与排序、编辑/置顶/删除、标题与正文搜索、主题默认值、主题持久化读取）
- 手工验证：新增“Flutter复习”“购物清单”两条；第一条置顶；第二条标题改为“购物清单（已修改）”；搜索 Provider 后记录数由 2 变 1；重启后深色主题与两条记录都保留。

## 六、AI 使用说明

使用 TraeCode AI 辅助编写数据库服务、设置服务、界面和测试。删除功能由自动化测试覆盖，界面删除也保留了确认框。README 中所有结果都来自本机实际运行。
