import 'dart:convert';
import 'dart:io';

import 'package:lecture10/models/note.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

/// 将本地教学笔记导出到应用文档目录。
class NoteExportService {
  Future<String> exportNotes(List<Note> notes) async {
    final directory = await getApplicationDocumentsDirectory();
    final now = DateTime.now();
    final file = File(
      join(
        directory.path,
        'local_store_notes_${now.millisecondsSinceEpoch}.json',
      ),
    );
    final content = <String, Object?>{
      'exportedAt': now.toIso8601String(),
      'count': notes.length,
      'notes': notes.map((note) => note.toJson()).toList(),
    };

    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(content),
      flush: true,
    );
    return file.path;
  }
}
