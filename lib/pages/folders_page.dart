import 'package:flutter/material.dart';
import 'package:lpinyin/lpinyin.dart';

import '../theme/app_theme.dart';
import '../services/storage_service.dart';
import '../models/word.dart';

class FoldersPage extends StatefulWidget {
  const FoldersPage({super.key});

  @override
  State<FoldersPage> createState() => FoldersPageState();
}

class FoldersPageState extends State<FoldersPage> {
  final StorageService _storage = StorageService();
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _ready = false;

  // 缓存计数
  int _totalWords = 0;
  int _pendingCount = 0;
  int _completedCount = 0;
  final Map<String, int> _folderCounts = {};

  @override
  void initState() {
    super.initState();
    _storage.init().then((_) {
      _recount();
      if (mounted) setState(() => _ready = true);
    });
  }

  void _recount() {
    _totalWords = _storage.words.length;
    _pendingCount = _storage.getPendingWords().length;
    _completedCount = _storage.getCompletedWords().length;
    _folderCounts.clear();
    for (final f in _storage.folders) {
      _folderCounts[f.id] = _storage.getWordsByFolder(f.id).length;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    _recount();
    setState(() {});
  }

  // 供外部调用（如从其他页面导入后切换回来时刷新）
  void refresh() {
    _recount();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('分区'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.create_new_folder,
              color: AppTheme.textPrimary,
            ),
            tooltip: '新建分区',
            onPressed: _createFolder,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: _buildSearchField(),
          ),
          Expanded(
            child: q.isEmpty ? _buildFolderList() : _buildWordResults(q),
          ),
        ],
      ),
    );
  }

  Widget _buildFolderList() {
    if (!_ready) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 固定大分区
        _buildBigFolder(
          icon: Icons.menu_book,
          title: '全部单词',
          subtitle: '所有单词',
          color: AppTheme.primaryGreen,
          count: _totalWords,
          onTap: () => _openWordList(null, '全部单词'),
        ),
        const SizedBox(height: 12),
        _buildBigFolder(
          icon: Icons.star,
          title: '待背区',
          subtitle: '标记为重点复习',
          color: const Color(0xFFFF9500),
          count: _pendingCount,
          onTap: _openPendingList,
        ),
        const SizedBox(height: 12),
        _buildBigFolder(
          icon: Icons.check_circle,
          title: '完成区',
          subtitle: '已掌握，不参与抽卡',
          color: const Color(0xFF34C78B),
          count: _completedCount,
          onTap: _openCompletedList,
        ),
        const SizedBox(height: 24),

        // 自定义分区
        const Text(
          '我的分区',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        ..._storage.folders.map((folder) {
          final count = _folderCounts[folder.id] ?? 0;
          final createdDate = DateTime.fromMillisecondsSinceEpoch(folder.createdAt);
          final dateStr = '${createdDate.year}-${createdDate.month.toString().padLeft(2, '0')}-${createdDate.day.toString().padLeft(2, '0')}';
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildBigFolder(
              icon: Icons.folder,
              title: folder.name,
              subtitle: dateStr,
              color: AppTheme.mintGreen,
              count: count,
              onTap: () => _openWordList(folder.id, folder.name),
              onLongPress: () => _showFolderMenu(folder.id, folder.name),
            ),
          );
        }),
        if (_storage.folders.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.lightGreen),
            ),
            child: const Center(
              child: Text(
                '点击右上角 + 创建分区',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ),
          ),
        const SizedBox(height: 32),
      ],
    );
  }

  // 搜索单词（外语或中文），不属于任何分区的显示“无分区”
  Widget _buildWordResults(String q) {
    final matches = _storage.words
        .where(
          (w) =>
              w.foreign.toLowerCase().contains(q) ||
              w.chinese.toLowerCase().contains(q),
        )
        .toList();

    if (matches.isEmpty) {
      return const Center(
        child: Text('没有找到单词', style: TextStyle(color: AppTheme.textSecondary)),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '搜索结果（${matches.length}）',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        ...matches.map(_buildWordResultCard),
      ],
    );
  }

  Widget _buildWordResultCard(Word w) {
    final folderName = w.folderId == null
        ? '无分区'
        : (_storage.getFolderById(w.folderId!)?.name ?? '无分区');
    final statusLabel = w.status == 1
        ? '待背'
        : w.status == 2
        ? '完成'
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openWordList(
            w.folderId,
            w.folderId == null ? '全部单词' : folderName,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.lightGreen),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        w.foreign,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        w.chinese,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                if (statusLabel != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      statusLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.darkGreen,
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                Text(
                  folderName,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (v) => setState(() => _query = v),
      decoration: InputDecoration(
        hintText: '搜索单词（外语或中文）',
        hintStyle: const TextStyle(fontSize: 14, color: AppTheme.textSecondary),
        prefixIcon: const Icon(
          Icons.search,
          size: 20,
          color: AppTheme.textSecondary,
        ),
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.lightGreen),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.lightGreen),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: AppTheme.primaryGreen,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildBigFolder({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required int count,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: color.withOpacity(0.3), width: 1.2),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(color: color, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  void _createFolder() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (_) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: double.maxFinite,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AppTheme.lightGreen, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.lightGreen.withOpacity(0.5),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '新建分区',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: const InputDecoration(hintText: '分区名称'),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.textSecondary,
                          side: const BorderSide(color: AppTheme.lightGreen),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: const Text('取消'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final name = controller.text.trim();
                          if (name.isEmpty) return;
                          await _storage.addFolder(name);
                          if (context.mounted) {
                            Navigator.pop(context);
                            _recount();
                            setState(() {});
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryGreen,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: const Text('创建'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showFolderMenu(String folderId, String name) {
    final folder = _storage.getFolderById(folderId);
    final createdDate = folder != null
        ? DateTime.fromMillisecondsSinceEpoch(folder.createdAt)
        : DateTime.now();
    final dateStr = '${createdDate.year}-${createdDate.month.toString().padLeft(2, '0')}-${createdDate.day.toString().padLeft(2, '0')}';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // 分区信息
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.mintGreen.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.mintGreen.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '创建于 $dateStr',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // 改名按钮
              _buildMenuTile(
                icon: Icons.edit_outlined,
                label: '修改名称',
                color: AppTheme.primaryGreen,
                onTap: () {
                  Navigator.pop(context);
                  _renameFolder(folderId, name);
                },
              ),
              const SizedBox(height: 8),
              // 删除按钮
              _buildMenuTile(
                icon: Icons.delete_outline,
                label: '删除分区',
                color: Colors.redAccent,
                onTap: () {
                  Navigator.pop(context);
                  _confirmDeleteFolder(folderId, name);
                },
              ),
              const SizedBox(height: 8),
              // 取消按钮
              _buildMenuTile(
                icon: Icons.close,
                label: '取消',
                color: AppTheme.textSecondary,
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _renameFolder(String folderId, String currentName) {
    final controller = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('修改分区名'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: '新名称'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isEmpty || newName == currentName) {
                Navigator.pop(context);
                return;
              }
              await _storage.updateFolder(folderId, name: newName);
              if (context.mounted) {
                Navigator.pop(context);
                _refresh();
              }
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteFolder(String folderId, String name) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('删除分区'),
        content: Text(
          '确定删除"$name"？该分区内的单词会变成无分区，不会被删除。',
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              Navigator.pop(context);
              await _storage.deleteFolder(folderId);
              _refresh();
            },
            child: const Text('删除', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _openWordList(String? folderId, String title) {
    List<Word> words;
    if (title == '全部单词') {
      words = _storage.words;
    } else {
      words = _storage.getWordsByFolder(folderId);
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _WordListPage(
          words: words,
          title: title,
          storage: _storage,
          onChanged: _refresh,
          folderId: folderId,
        ),
      ),
    );
  }

  void _openPendingList() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _WordListPage(
          words: _storage.getPendingWords(),
          title: '待背区',
          storage: _storage,
          onChanged: _refresh,
          folderId: null,
        ),
      ),
    );
  }

  void _openCompletedList() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _WordListPage(
          words: _storage.getCompletedWords(),
          title: '完成区',
          storage: _storage,
          onChanged: _refresh,
          folderId: null,
        ),
      ),
    );
  }
}

class _WordListPage extends StatefulWidget {
  final List<Word> words;
  final String title;
  final StorageService storage;
  final VoidCallback onChanged;
  final String? folderId;

  const _WordListPage({
    required this.words,
    required this.title,
    required this.storage,
    required this.onChanged,
    this.folderId,
  });

  @override
  State<_WordListPage> createState() => _WordListPageState();
}

enum _WordSort { none, foreignAZ, chineseAZ }

class _UndoEntry {
  final Word before;
  const _UndoEntry(this.before);
}

class _WordListPageState extends State<_WordListPage> {
  late final List<Word> _words = List<Word>.of(widget.words);
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _listScrollController = ScrollController();
  final Map<String, String> _pinyinCache = {};
  String _query = '';
  _WordSort _sort = _WordSort.none;
  String? _letterFilter;
  bool _isProcessing = false;
  String? _selectedWordId; // 单选高亮（标记颜色后，点击一下高亮）

  // 批量选择模式
  bool _isBatchMode = false;
  final Set<String> _batchSelected = {};

  // 撤回栈
  final List<_UndoEntry> _undoStack = [];

  @override
  void initState() {
    super.initState();
    // 读取上次选择的排序方式（固定住）
    final mode = widget.storage.sortMode;
    if (mode >= 0 && mode < _WordSort.values.length) {
      _sort = _WordSort.values[mode];
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _listScrollController.dispose();
    super.dispose();
  }

  void _pushUndo(Word before) {
    _undoStack.add(_UndoEntry(before));
    if (_undoStack.length > 50) _undoStack.removeAt(0);
  }

  void _showToast(String text) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _undo() async {
    if (_undoStack.isEmpty) {
      _showToast('没有可撤回的操作');
      return;
    }
    final entry = _undoStack.removeLast();
    final before = entry.before;
    await widget.storage.upsertWord(before);
    if (!mounted) return;
    setState(() {
      final idx = _words.indexWhere((w) => w.id == before.id);
      if (idx == -1) {
        _words.insert(0, before);
      } else {
        _words[idx] = before;
      }
    });
    widget.onChanged();
    _showToast('已撤回：${before.foreign}');
  }

  String _pinyinOf(String text) {
    return _pinyinCache.putIfAbsent(
      text,
      () => PinyinHelper.getPinyinE(text, separator: '', defPinyin: '#'),
    );
  }

  String _initialOf(Word w) {
    final base = _sort == _WordSort.chineseAZ
        ? _pinyinOf(w.chinese)
        : w.foreign;
    final t = base.trim();
    if (t.isEmpty) return '#';
    final c = t[0].toUpperCase();
    return RegExp(r'[A-Z]').hasMatch(c) ? c : '#';
  }

  List<Word> get _visibleWords {
    final q = _query.trim().toLowerCase();
    var list = _words.where((w) {
      if (q.isEmpty) return true;
      return w.foreign.toLowerCase().contains(q) ||
          w.chinese.toLowerCase().contains(q);
    }).toList();

    if (_letterFilter != null) {
      list = list.where((w) => _initialOf(w) == _letterFilter).toList();
    }

    switch (_sort) {
      case _WordSort.foreignAZ:
        list.sort(
          (a, b) => a.foreign.toLowerCase().compareTo(b.foreign.toLowerCase()),
        );
        break;
      case _WordSort.chineseAZ:
        list.sort(
          (a, b) =>
              _pinyinOf(a.chinese)
                  .toLowerCase()
                  .compareTo(_pinyinOf(b.chinese).toLowerCase()),
        );
        break;
      case _WordSort.none:
        break;
    }
    return list;
  }

  Future<void> _handleAction(Word word, String action) async {
    if (_isProcessing) return;
    _isProcessing = true;
    try {
      if (action == 'delete') {
        _pushUndo(word);
        await widget.storage.deleteWord(word.id);
        if (mounted) {
          setState(() => _words.removeWhere((w) => w.id == word.id));
        }
        _showToast('已移到回收站（7 天后彻底删除）');
      } else {
        final status = switch (action) {
          'pending' => 1,
          'complete' => 2,
          _ => 0,
        };
        _pushUndo(word);
        await widget.storage.setWordStatus(word.id, status);
        if (mounted) {
          setState(() {
            final idx = _words.indexWhere((w) => w.id == word.id);
            if (idx != -1) _words[idx] = _words[idx].copyWith(status: status);
          });
        }
        _showToast(switch (action) {
          'pending' => '已标为待背',
          'complete' => '已标为完成',
          _ => '已恢复普通',
        });
      }
      widget.onChanged();
    } finally {
      _isProcessing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: _isBatchMode
          ? AppBar(
              title: Text('已选 ${_batchSelected.length}'),
              backgroundColor: Colors.white,
              elevation: 0.5,
              leading: IconButton(
                icon: const Icon(Icons.close, color: AppTheme.textPrimary),
                onPressed: () {
                  setState(() {
                    _isBatchMode = false;
                    _batchSelected.clear();
                  });
                },
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    if (_batchSelected.length == _visibleWords.length) {
                      setState(() => _batchSelected.clear());
                    } else {
                      setState(() => _batchSelected
                          .addAll(_visibleWords.map((w) => w.id)));
                    }
                  },
                  child: Text(
                    _batchSelected.length == _visibleWords.length
                        ? '取消全选'
                        : '全选',
                    style: const TextStyle(color: AppTheme.primaryGreen),
                  ),
                ),
                IconButton(
                  tooltip: '移动到分区',
                  icon: const Icon(Icons.drive_file_move_outline,
                      color: AppTheme.primaryGreen),
                  onPressed: _batchSelected.isEmpty ? null : _showBatchMove,
                ),
              ],
            )
          : AppBar(
              title: Text(widget.title),
              backgroundColor: Colors.transparent,
              elevation: 0,
              actions: [
                PopupMenuButton<String>(
                  tooltip: '功能',
                  icon: const Icon(Icons.tune, color: AppTheme.textPrimary),
                  color: Colors.white,
                  position: PopupMenuPosition.under,
                  elevation: 8,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: AppTheme.lightGreen),
                  ),
                  onSelected: (value) {
                    switch (value) {
                      case 'sort':
                        _showSortDialog();
                        break;
                      case 'batch':
                        setState(() {
                          _isBatchMode = true;
                          _batchSelected.clear();
                        });
                        break;
                      case 'undo':
                        _undo();
                        break;
                      case 'clearLetter':
                        setState(() => _letterFilter = null);
                        break;
                    }
                  },
                  itemBuilder: (_) => [
                    _buildPopupItem(
                      'sort',
                      Icons.sort,
                      '排序',
                      trailing: _sortLabel(),
                    ),
                    _buildPopupItem(
                      'batch',
                      Icons.check_box_outlined,
                      '批量选择 / 移动',
                    ),
                    _buildPopupItem(
                      'undo',
                      Icons.undo,
                      '撤回',
                      enabled: _undoStack.isNotEmpty,
                    ),
                    if (_letterFilter != null)
                      _buildPopupItem(
                        'clearLetter',
                        Icons.filter_alt_off,
                        '清除字母筛选',
                      ),
                  ],
                ),
              ],
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: _buildSearchField(),
          ),
          Expanded(
            child: _words.isEmpty
                ? const Center(child: Text('还没有单词'))
                : Row(
                    children: [
                      Expanded(
                        child: _visibleWords.isEmpty
                            ? const Center(child: Text('没有找到单词'))
                            : Scrollbar(
                                controller: _listScrollController,
                                thumbVisibility: true,
                                radius: const Radius.circular(4),
                                thickness: 5,
                                child: ListView.separated(
                                  controller: _listScrollController,
                                padding: const EdgeInsets.all(16),
                                itemCount: _visibleWords.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (_, idx) {
                                  final w = _visibleWords[idx];
                                  final isSelected = _selectedWordId == w.id;
                                  final isBatchSelected = _batchSelected.contains(w.id);
                                  final bgColor = w.flagColor ??
                                      (isSelected
                                          ? AppTheme.primaryGreen.withOpacity(0.18)
                                          : Colors.white);
                                  final borderColor = w.colorFlag != null
                                      ? const Color(0xFFE0E0E0)
                                      : (isSelected
                                          ? AppTheme.primaryGreen
                                          : AppTheme.lightGreen);
                                  return GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onDoubleTap: _isBatchMode
                                        ? null
                                        : () => _showEditWordDialog(w),
                                    onTap: () {
                                      if (_isBatchMode) {
                                        setState(() {
                                          if (_batchSelected.contains(w.id)) {
                                            _batchSelected.remove(w.id);
                                          } else {
                                            _batchSelected.add(w.id);
                                          }
                                        });
                                      } else {
                                        setState(() {
                                          _selectedWordId = isSelected ? null : w.id;
                                        });
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: bgColor,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: _isBatchMode && isBatchSelected
                                              ? const Color(0xFF3478F6)
                                              : borderColor,
                                          width: (_isBatchMode && isBatchSelected) || isSelected || w.colorFlag != null ? 1.5 : 1,
                                        ),
                                      ),
                                      child: Row(
                                      children: [
                                        if (_isBatchMode)
                                          Padding(
                                            padding: const EdgeInsets.only(right: 4),
                                            child: Checkbox(
                                              value: isBatchSelected,
                                              onChanged: (_) {
                                                setState(() {
                                                  if (_batchSelected.contains(w.id)) {
                                                    _batchSelected.remove(w.id);
                                                  } else {
                                                    _batchSelected.add(w.id);
                                                  }
                                                });
                                              },
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              activeColor: const Color(0xFF3478F6),
                                            ),
                                          ),
                                        Expanded(
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  w.foreign,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 15,
                                                    color: AppTheme.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    if (w.partOfSpeech != null)
                                                      Container(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 8,
                                                              vertical: 2,
                                                            ),
                                                        decoration: BoxDecoration(
                                                          color: AppTheme
                                                              .primaryGreen
                                                              .withOpacity(
                                                                0.12,
                                                              ),
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                8,
                                                              ),
                                                        ),
                                                        child: Text(
                                                          w.partOfSpeech!,
                                                          style:
                                                              const TextStyle(
                                                                color: AppTheme
                                                                    .darkGreen,
                                                                fontSize: 11,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                        ),
                                                      ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      w.chinese,
                                                      style: const TextStyle(
                                                        color: AppTheme
                                                            .textSecondary,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        PopupMenuButton<String>(
                                          tooltip: '更多操作',
                                          icon: const Icon(
                                            Icons.more_vert,
                                            color: AppTheme.textSecondary,
                                          ),
                                          color: Colors.white,
                                          elevation: 8,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                            side: BorderSide(
                                              color: AppTheme.lightGreen,
                                            ),
                                          ),
                                          onSelected: (value) {
                                            if (value == 'color') {
                                              _showColorPicker(w);
                                            } else {
                                              _handleAction(w, value);
                                            }
                                          },
                                          itemBuilder: (_) => [
                                            _buildMenuItem(
                                              'color',
                                              Icons.palette,
                                              '标记颜色',
                                              const Color(0xFF3478F6),
                                            ),
                                            if (w.status != 1)
                                              _buildMenuItem(
                                                'pending',
                                                Icons.star_border,
                                                '标为待背',
                                                const Color(0xFFFF9500),
                                              ),
                                            if (w.status != 2)
                                              _buildMenuItem(
                                                'complete',
                                                Icons.check_circle,
                                                '标为完成',
                                                AppTheme.primaryGreen,
                                              ),
                                            if (w.status != 0)
                                              _buildMenuItem(
                                                'normal',
                                                Icons.refresh,
                                                '恢复普通',
                                                AppTheme.textSecondary,
                                              ),
                                            _buildMenuItem(
                                              'delete',
                                              Icons.delete_outline,
                                              '删除',
                                              Colors.redAccent,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                              ),
                            ),
                      ),
                      if (_sort != _WordSort.none) _buildAlphabetBar(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  // ===== 图6: 颜色标记 =====
  void _showColorPicker(Word w) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4, margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
              ),
              const Text('标记颜色', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildColorCircle(0, null, w.colorFlag, onPick: (flag) => _applyColor(w, flag)),
                  ...List.generate(6, (i) {
                    final flag = i + 1;
                    return _buildColorCircle(flag, Word.presetColors[i], w.colorFlag,
                        onPick: (f) => _applyColor(w, f));
                  }),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  // 双击单词：修改外语 / 中文 / 词性
  Future<void> _showEditWordDialog(Word w) async {
    final foreignCtrl = TextEditingController(text: w.foreign);
    final chineseCtrl = TextEditingController(text: w.chinese);
    final posCtrl = TextEditingController(text: w.partOfSpeech ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('编辑单词'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: foreignCtrl,
                decoration: const InputDecoration(labelText: '外语'),
              ),
              TextField(
                controller: chineseCtrl,
                decoration: const InputDecoration(labelText: '中文'),
              ),
              TextField(
                controller: posCtrl,
                decoration: const InputDecoration(
                  labelText: '词性（可选）',
                  hintText: '如 n. v. adj. adv.',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('保存'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final foreign = foreignCtrl.text.trim();
      final chinese = chineseCtrl.text.trim();
      final pos = posCtrl.text.trim();
      if (foreign.isNotEmpty && chinese.isNotEmpty) {
        final updated = w.copyWith(
          foreign: foreign,
          chinese: chinese,
          partOfSpeech: pos.isEmpty ? null : pos,
        );
        _pushUndo(w);
        await widget.storage.updateWord(updated);
        if (mounted) {
          setState(() {
            final idx = _words.indexWhere((x) => x.id == w.id);
            if (idx != -1) _words[idx] = updated;
          });
        }
        widget.onChanged();
        _showToast('已修改「$foreign」');
      }
    }

    foreignCtrl.dispose();
    chineseCtrl.dispose();
    posCtrl.dispose();
  }

  Future<void> _applyColor(Word w, int flag) async {
    final newFlag = flag == 0 ? null : flag;
    final updated = w.copyWith(colorFlag: newFlag);
    _pushUndo(w);
    await widget.storage.updateWord(updated);
    if (!mounted) return;
    setState(() {
      final idx = _words.indexWhere((x) => x.id == w.id);
      if (idx != -1) _words[idx] = updated;
    });
    widget.onChanged();
    Navigator.pop(context);
    _showToast(newFlag == null ? '已取消标记' : '已标记颜色');
  }

  Widget _buildColorCircle(int flag, int? argb, int? currentFlag, {required ValueChanged<int> onPick}) {
    final isSelected = currentFlag == flag;
    final color = argb == null ? Colors.white : Color(argb);
    return GestureDetector(
      onTap: () => onPick(flag),
      child: Column(
        children: [
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              color: color, shape: BoxShape.circle,
              border: Border.all(color: isSelected ? AppTheme.primaryGreen : Colors.grey[300]!, width: isSelected ? 2.5 : 1.5),
            ),
            child: flag == 0 ? const Icon(Icons.close, size: 18, color: Colors.grey) :
                   (isSelected ? const Icon(Icons.check, size: 20, color: AppTheme.primaryGreen) : null),
          ),
          const SizedBox(height: 4),
          if (flag == 0) Text('取消', style: TextStyle(fontSize: 10, color: Colors.grey[600])),
        ],
      ),
    );
  }

  // ===== 批量移动 =====
  void _showBatchMove() {
    if (_batchSelected.isEmpty) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
              Text('移动 ${_batchSelected.length} 个单词到', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
              const SizedBox(height: 16),
              _buildMoveOption(null, '无分区', Icons.inbox),
              const SizedBox(height: 8),
              ...widget.storage.folders.map((folder) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildMoveOption(folder.id, folder.name, Icons.folder),
              )),
              const SizedBox(height: 12),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.grey[300]!)),
                    child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.close, color: Colors.grey, size: 18), SizedBox(width: 8),
                      Text('取消', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMoveOption(String? folderId, String label, IconData icon) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          final count = _batchSelected.length;
          for (final wid in _batchSelected) {
            final idx = _words.indexWhere((w) => w.id == wid);
            if (idx != -1) {
              _pushUndo(_words[idx]);
              final updated = _words[idx].copyWith(folderId: folderId);
              await widget.storage.updateWord(updated);
              _words[idx] = updated;
            }
          }
          setState(() {
            _isBatchMode = false;
            _batchSelected.clear();
            // 分区内部列表：移走的单词不再显示
            if (widget.folderId != null) {
              _words.removeWhere((w) => w.folderId != widget.folderId);
            }
          });
          widget.onChanged();
          if (context.mounted) Navigator.pop(context);
          _showToast('已移动 $count 个单词到「$label」');
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.lightGreen)),
          child: Row(children: [
            Icon(icon, color: AppTheme.primaryGreen, size: 20), const SizedBox(width: 12),
            Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          ]),
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (v) => setState(() => _query = v),
      decoration: InputDecoration(
        hintText: '搜索单词（外语或中文）',
        hintStyle: const TextStyle(fontSize: 14, color: AppTheme.textSecondary),
        prefixIcon: const Icon(
          Icons.search,
          size: 20,
          color: AppTheme.textSecondary,
        ),
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.lightGreen),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.lightGreen),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: AppTheme.primaryGreen,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  // 功能菜单底部弹窗
  PopupMenuItem<String> _buildPopupItem(
    String value,
    IconData icon,
    String label, {
    String? trailing,
    bool enabled = true,
  }) {
    return PopupMenuItem<String>(
      value: value,
      enabled: enabled,
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: enabled ? AppTheme.primaryGreen : Colors.grey[400],
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: enabled ? AppTheme.textPrimary : Colors.grey[400],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            Text(
              trailing,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _sortLabel() {
    return switch (_sort) {
      _WordSort.none => '默认',
      _WordSort.foreignAZ => '外语 A-Z',
      _WordSort.chineseAZ => '中文 A-Z',
    };
  }

  // 美化后的排序弹窗（底部弹窗样式，替换原来的丑小窗）
  void _showSortDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Text(
                '排序方式',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              _buildSortOption(_WordSort.none, '默认排序', Icons.auto_awesome),
              const SizedBox(height: 8),
              _buildSortOption(_WordSort.foreignAZ, '外语 A-Z', Icons.translate),
              const SizedBox(height: 8),
              _buildSortOption(_WordSort.chineseAZ, '中文 A-Z', Icons.language),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSortOption(_WordSort value, String label, IconData icon) {
    final selected = _sort == value;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _sort = value;
            _letterFilter = null;
          });
          widget.storage.setSortMode(value.index);
          Navigator.pop(context);
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected ? AppTheme.primaryGreen.withOpacity(0.1) : Colors.transparent,
            border: Border.all(
              color: selected ? AppTheme.primaryGreen : AppTheme.lightGreen,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: selected ? AppTheme.primaryGreen : AppTheme.textSecondary,
                size: 22,
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: selected ? AppTheme.primaryGreen : AppTheme.textPrimary,
                ),
              ),
              const Spacer(),
              if (selected)
                const Icon(Icons.check_circle,
                    color: AppTheme.primaryGreen, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAlphabetBar() {
    final available = <String>{for (final w in _words) _initialOf(w)};
    final letters = [...'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split(''), '#'];
    return Padding(
      padding: const EdgeInsets.only(right: 4, top: 6, bottom: 6),
      child: SizedBox(
        width: 28,
        child: Scrollbar(
          thumbVisibility: true,
          radius: const Radius.circular(3),
          thickness: 3,
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: letters.map((letter) {
                final enabled = available.contains(letter);
                final selected = _letterFilter == letter;
                return InkWell(
                  onTap: enabled
                      ? () =>
                            setState(() => _letterFilter = selected ? null : letter)
                      : null,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 1.5),
                    child: Text(
                      letter,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected
                            ? AppTheme.primaryGreen
                            : enabled
                            ? AppTheme.textSecondary
                            : AppTheme.textSecondary.withOpacity(0.25),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  PopupMenuItem<String> _buildMenuItem(
    String value,
    IconData icon,
    String label,
    Color color,
  ) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
