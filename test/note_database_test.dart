import 'package:flutter_test/flutter_test.dart';
import 'package:lecture10/models/note.dart';
import 'package:lecture10/services/note_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    // 测试同样使用 FFI，并为每组用例打开独立的内存数据库。
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late NoteDatabase database;

  setUp(() async {
    database = NoteDatabase(databasePath: inMemoryDatabasePath);
    await database.init();
  });

  tearDown(() async {
    await database.close();
  });

  test('Note 模型保留 SQLite 与 JSON 所需字段', () {
    final original = Note(
      id: 7,
      title: '课堂练习',
      body: '本地虚构数据',
      pinned: true,
      updatedAt: DateTime(2026, 12, 27, 10, 30),
    );

    final restored = Note.fromMap(original.toMap());
    expect(restored.id, 7);
    expect(restored.title, '课堂练习');
    expect(restored.body, '本地虚构数据');
    expect(restored.pinned, isTrue);
    expect(restored.updatedAt, original.updatedAt);
    expect(
      original.toJson()['updatedAt'],
      original.updatedAt.toIso8601String(),
    );
  });

  test('新增和列表查询按置顶、更新时间倒序排列', () async {
    final baseTime = DateTime(2026, 12, 27, 8);
    await database.insertNote(
      Note(title: '较早', body: '', pinned: false, updatedAt: baseTime),
    );
    await database.insertNote(
      Note(
        title: '较新',
        body: '',
        pinned: false,
        updatedAt: baseTime.add(const Duration(hours: 1)),
      ),
    );
    await database.insertNote(
      Note(
        title: '置顶',
        body: '',
        pinned: true,
        updatedAt: baseTime.subtract(const Duration(hours: 1)),
      ),
    );

    final notes = await database.queryNotes();
    expect(notes.map((note) => note.title), ['置顶', '较新', '较早']);
    expect(notes.every((note) => note.id != null), isTrue);
  });

  test('编辑、置顶切换和删除均按 id 更新目标记录', () async {
    final id = await database.insertNote(
      Note(
        title: '原标题',
        body: '原正文',
        pinned: false,
        updatedAt: DateTime(2026, 12, 27, 8),
      ),
    );
    final updated = Note(
      id: id,
      title: '新标题',
      body: '新正文',
      pinned: true,
      updatedAt: DateTime(2026, 12, 27, 9),
    );

    expect(await database.updateNote(updated), 1);
    final afterUpdate = await database.queryNotes();
    expect(afterUpdate.single.title, '新标题');
    expect(afterUpdate.single.body, '新正文');
    expect(afterUpdate.single.pinned, isTrue);

    expect(await database.deleteNote(id), 1);
    expect(await database.queryNotes(), isEmpty);
  });

  test('关键词可同时搜索标题和正文，空关键词返回全部', () async {
    await database.insertNote(
      Note(
        title: '购物清单',
        body: '牛奶和面包',
        pinned: false,
        updatedAt: DateTime(2026, 12, 27, 8),
      ),
    );
    await database.insertNote(
      Note(
        title: '学习计划',
        body: '整理本地存储笔记',
        pinned: false,
        updatedAt: DateTime(2026, 12, 27, 9),
      ),
    );

    final titleResult = await database.queryNotes('购物');
    final bodyResult = await database.queryNotes('存储');
    final emptyResult = await database.queryNotes('不存在');
    final allResult = await database.queryNotes('   ');

    expect(titleResult.single.title, '购物清单');
    expect(bodyResult.single.title, '学习计划');
    expect(emptyResult, isEmpty);
    expect(allResult, hasLength(2));
  });
}
