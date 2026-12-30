import 'package:lecture10/models/note.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// 集中处理 notes 表的建库、查询和增删改操作。
class NoteDatabase {
  NoteDatabase({this.databasePath});

  final String? databasePath;
  Database? _database;

  Future<Database> _open() async {
    final existing = _database;
    if (existing != null) {
      return existing;
    }

    final path =
        databasePath ?? join(await getDatabasesPath(), 'local_store.db');
    final database = await openDatabase(
      path,
      version: 1,
      onCreate: _createSchema,
    );
    _database = database;
    return database;
  }

  static Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        body TEXT NOT NULL DEFAULT '',
        pinned INTEGER NOT NULL DEFAULT 0,
        updatedAt INTEGER NOT NULL
      )
    ''');
  }

  Future<void> init() async {
    await _open();
  }

  Future<List<Note>> queryNotes([String keyword = '']) async {
    final database = await _open();
    final normalizedKeyword = keyword.trim();
    final List<Map<String, Object?>> rows;

    if (normalizedKeyword.isEmpty) {
      rows = await database.query(
        'notes',
        orderBy: 'pinned DESC, updatedAt DESC',
      );
    } else {
      // LIKE 使用参数绑定，用户输入不会直接拼接进 SQL。
      final likeValue = '%$normalizedKeyword%';
      rows = await database.query(
        'notes',
        where: 'title LIKE ? OR body LIKE ?',
        whereArgs: [likeValue, likeValue],
        orderBy: 'pinned DESC, updatedAt DESC',
      );
    }

    return rows.map(Note.fromMap).toList();
  }

  Future<int> insertNote(Note note) async {
    final database = await _open();
    final id = await database.insert('notes', note.toMap());
    return id;
  }

  Future<int> updateNote(Note note) async {
    final database = await _open();
    final count = await database.update(
      'notes',
      note.toMap(),
      where: 'id = ?',
      whereArgs: [note.id],
    );
    return count;
  }

  Future<int> deleteNote(int id) async {
    final database = await _open();
    final count = await database.delete(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
    );
    return count;
  }

  Future<void> close() async {
    final database = _database;
    if (database != null) {
      await database.close();
      _database = null;
    }
  }
}
