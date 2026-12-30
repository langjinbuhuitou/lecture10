/// 笔记模型：同时负责 SQLite 字段与 JSON 字段的转换。
class Note {
  const Note({
    this.id,
    required this.title,
    required this.body,
    required this.pinned,
    required this.updatedAt,
  });

  final int? id;
  final String title;
  final String body;
  final bool pinned;
  final DateTime updatedAt;

  /// SQLite 使用整数保存布尔值和毫秒时间戳。
  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'pinned': pinned ? 1 : 0,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory Note.fromMap(Map<String, Object?> map) {
    return Note(
      id: map['id'] as int?,
      title: map['title']! as String,
      body: map['body']! as String,
      pinned: map['pinned']! as int == 1,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updatedAt']! as int),
    );
  }

  /// 导出的 JSON 使用易读的 ISO 8601 时间格式。
  Map<String, Object?> toJson() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'pinned': pinned,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
