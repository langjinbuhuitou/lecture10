import 'package:flutter/material.dart';
import 'package:lecture10/models/note.dart';
import 'package:lecture10/services/note_database.dart';
import 'package:lecture10/services/note_export_service.dart';
import 'package:lecture10/widgets/note_editor_dialog.dart';

/// 单页整合设置、搜索和笔记操作，便于课堂演示。
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.darkMode,
    required this.themeSaved,
    required this.onDarkModeChanged,
  });

  final bool darkMode;
  final bool themeSaved;
  final ValueChanged<bool> onDarkModeChanged;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _database = NoteDatabase();
  final _exportService = NoteExportService();
  final _searchController = TextEditingController();

  List<Note> _notes = [];
  String _keyword = '';
  String? _errorMessage;
  bool _isLoading = true;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _initializeDatabase();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initializeDatabase() async {
    try {
      await _database.init();
      await _refreshNotes();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = '本地数据库初始化失败：$error';
      });
    }
  }

  Future<void> _refreshNotes() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final notes = await _database.queryNotes(_keyword);
      if (!mounted) return;
      setState(() {
        _notes = notes;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = '笔记读取失败：$error';
      });
    }
  }

  Future<void> _onSearchChanged(String value) async {
    setState(() => _keyword = value);
    await _refreshNotes();
  }

  Future<void> _clearSearch() async {
    _searchController.clear();
    setState(() => _keyword = '');
    await _refreshNotes();
  }

  Future<void> _showEditor([Note? note]) async {
    final editedNote = await showDialog<Note>(
      context: context,
      builder: (context) => NoteEditorDialog(note: note),
    );
    if (editedNote == null || !mounted) return;

    try {
      if (note == null) {
        await _database.insertNote(editedNote);
      } else {
        await _database.updateNote(editedNote);
      }
      await _refreshNotes();
      if (!mounted) return;
      _showMessage(note == null ? '新增笔记已保存' : '笔记修改已保存');
    } catch (error) {
      if (!mounted) return;
      _showMessage('保存失败：$error');
    }
  }

  Future<void> _togglePinned(Note note) async {
    final updatedNote = Note(
      id: note.id,
      title: note.title,
      body: note.body,
      pinned: !note.pinned,
      updatedAt: DateTime.now(),
    );

    try {
      await _database.updateNote(updatedNote);
      await _refreshNotes();
      if (!mounted) return;
      _showMessage(updatedNote.pinned ? '笔记已置顶' : '已取消置顶');
    } catch (error) {
      if (!mounted) return;
      _showMessage('置顶状态保存失败：$error');
    }
  }

  Future<void> _deleteNote(Note note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除笔记'),
        content: Text('确定删除“${note.title}”吗？此操作无法撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _database.deleteNote(note.id!);
      await _refreshNotes();
      if (!mounted) return;
      _showMessage('笔记已删除');
    } catch (error) {
      if (!mounted) return;
      _showMessage('删除失败：$error');
    }
  }

  Future<void> _exportNotes() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    try {
      // 导出全部笔记，不受当前搜索条件影响。
      final allNotes = await _database.queryNotes();
      final path = await _exportService.exportNotes(allNotes);
      if (!mounted) return;
      _showMessage(
        '导出JSON保存成功，共 ${allNotes.length} 条记录\n保存路径：$path',
        duration: const Duration(seconds: 8),
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage('导出失败：$error');
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  void _showMessage(String message, {Duration? duration}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: duration ?? const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('课堂作业 10 · local_store'),
        actions: [
          TextButton.icon(
            onPressed: _isExporting ? null : _exportNotes,
            icon: _isExporting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_alt_outlined),
            label: Text(_isExporting ? '正在导出' : '导出JSON'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            children: [
              _buildSettingsCard(),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  labelText: '搜索笔记',
                  hintText: '输入标题或正文关键词',
                  prefixIcon: const Icon(Icons.search),
                  border: const OutlineInputBorder(),
                  suffixIcon: _keyword.isEmpty
                      ? null
                      : IconButton(
                          tooltip: '清空搜索',
                          onPressed: _clearSearch,
                          icon: const Icon(Icons.clear),
                        ),
                ),
                onChanged: _onSearchChanged,
              ),
              const SizedBox(height: 12),
              _buildStorageStatus(),
              const SizedBox(height: 8),
              Expanded(child: _buildNoteArea()),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showEditor(),
        icon: const Icon(Icons.add),
        label: const Text('新增笔记'),
      ),
    );
  }

  Widget _buildSettingsCard() {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            const Icon(Icons.settings_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '设置 · ${widget.darkMode ? '深色主题' : '浅色主题'}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'SharedPreferences 键 darkMode · '
                    '${widget.themeSaved ? '已保存，重启保持' : '正在保存…'}',
                  ),
                ],
              ),
            ),
            const Text('深色主题'),
            const SizedBox(width: 8),
            Switch(value: widget.darkMode, onChanged: widget.onDarkModeChanged),
          ],
        ),
      ),
    );
  }

  Widget _buildStorageStatus() {
    final status = _errorMessage != null
        ? '本地存储异常'
        : _isLoading
        ? '正在读取 SQLite 数据…'
        : 'SQLite 已连接 · SharedPreferences 已加载';
    return Row(
      children: [
        Icon(
          _errorMessage == null ? Icons.storage_outlined : Icons.error_outline,
          size: 20,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(status)),
        Text(
          '当前显示 ${_notes.length} 条记录',
          style: Theme.of(context).textTheme.titleSmall,
        ),
      ],
    );
  }

  Widget _buildNoteArea() {
    if (_isLoading && _notes.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null && _notes.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _initializeDatabase,
              icon: const Icon(Icons.refresh),
              label: const Text('重试'),
            ),
          ],
        ),
      );
    }
    if (_notes.isEmpty) {
      final searching = _keyword.trim().isNotEmpty;
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              searching ? Icons.search_off : Icons.note_add_outlined,
              size: 44,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text(
              searching
                  ? '没有找到与“${_keyword.trim()}”相关的笔记\n可尝试其他关键词或清空搜索。'
                  : '还没有笔记，点击右下角“新增笔记”开始。',
              textAlign: TextAlign.center,
            ),
            if (searching) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _clearSearch,
                icon: const Icon(Icons.clear),
                label: const Text('清空搜索'),
              ),
            ],
          ],
        ),
      );
    }

    return ListView.separated(
      itemCount: _notes.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) => _buildNoteCard(_notes[index]),
    );
  }

  Widget _buildNoteCard(Note note) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          child: Icon(note.pinned ? Icons.push_pin : Icons.notes_outlined),
        ),
        title: Row(
          children: [
            if (note.pinned) ...[
              Text(
                '置顶',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                note.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (note.body.isNotEmpty) ...[
                Text(note.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 6),
              ],
              Text('更新于：${_formatDateTime(note.updatedAt)}'),
            ],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: note.pinned ? '取消置顶' : '置顶',
              onPressed: () => _togglePinned(note),
              icon: Icon(
                note.pinned ? Icons.push_pin : Icons.push_pin_outlined,
              ),
            ),
            IconButton(
              tooltip: '编辑',
              onPressed: () => _showEditor(note),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: '删除',
              onPressed: () => _deleteNote(note),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime value) {
    String twoDigits(int number) => number.toString().padLeft(2, '0');
    return '${value.year}-${twoDigits(value.month)}-${twoDigits(value.day)} '
        '${twoDigits(value.hour)}:${twoDigits(value.minute)}';
  }
}
