import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/storage_service.dart';
import '../models/word.dart';
import 'about_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final StorageService _storage = StorageService();

  @override
  void initState() {
    super.initState();
    _storage.init().then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          children: [
            const SizedBox(height: 24),

            // 设置
            _buildMenuButton(
              icon: Icons.settings_outlined,
              title: '设置',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AboutPage()),
              ),
            ),
            const SizedBox(height: 20),

            // 回收站
            _buildMenuButton(
              icon: Icons.delete_outline,
              title: '回收站',
              subtitle:
                  '已删除 ${_storage.trashCount} 个单词，7 天后自动彻底删除',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => _TrashPage(
                      storage: _storage,
                      onChanged: () => setState(() {}),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 28),

            // 数据统计
            _buildGroupTitle('数据统计'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.lightGreen),
              ),
              child: Column(
                children: [
                  _buildStatRow('总单词数', _storage.words.length),
                  _buildStatRow('总分区数', _storage.folders.length),
                  _buildStatRow('待背', _storage.getPendingWords().length),
                  _buildStatRow('已完成', _storage.getCompletedWords().length),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // 危险操作
            _buildGroupTitle('危险操作', isDanger: true),
            const SizedBox(height: 10),
            _buildDangerCard(
              title: '清空完成区',
              subtitle: '只清空标为完成的单词',
              onTap: _clearCompleted,
            ),
            const SizedBox(height: 10),
            _buildDangerCard(
              title: '清空全部数据',
              subtitle: '删除所有单词和分区，不可恢复',
              onTap: _clearAll,
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupTitle(String text, {bool isDanger = false}) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: isDanger ? Colors.redAccent : AppTheme.textSecondary,
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, int value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
          Text(
            '$value',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: AppTheme.primaryGreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuButton({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.lightGreen, width: 1.2),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppTheme.primaryGreen),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDangerCard({
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.delete_outline, color: Colors.redAccent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.redAccent,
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
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _clearCompleted() async {
    final confirmed = await _confirmDialog(
      title: '清空完成区？',
      content: '所有标为"完成"的单词会被删除，确定吗？',
    );
    if (!confirmed) return;
    final completed = _storage.getCompletedWords();
    for (final w in completed) {
      await _storage.deleteWord(w.id);
    }
    await _storage.init();
    if (mounted) setState(() {});
  }

  Future<void> _clearAll() async {
    final confirmed = await _confirmDialog(
      title: '清空全部数据？',
      content: '将删除所有单词和分区，此操作不可恢复！',
      danger: true,
    );
    if (!confirmed) return;
    for (final w in List.from(_storage.words)) {
      await _storage.deleteWord(w.id);
    }
    for (final f in List.from(_storage.folders)) {
      await _storage.deleteFolder(f.id);
    }
    await _storage.init();
    if (mounted) setState(() {});
  }

  Future<bool> _confirmDialog({
    required String title,
    required String content,
    bool danger = false,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Text(title),
            content: Text(content),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('取消'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: danger ? Colors.redAccent : AppTheme.primaryGreen,
                ),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('确定'),
              ),
            ],
          ),
        ) ??
        false;
  }
}

class _TrashPage extends StatefulWidget {
  final StorageService storage;
  final VoidCallback onChanged;

  const _TrashPage({required this.storage, required this.onChanged});

  @override
  State<_TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<_TrashPage> {
  static const int _retentionMs = 7 * 24 * 60 * 60 * 1000;

  int _remainingDays(Word w) {
    final deletedAt = w.deletedAt ?? 0;
    final elapsed = DateTime.now().millisecondsSinceEpoch - deletedAt;
    final left = _retentionMs - elapsed;
    if (left <= 0) return 0;
    return (left / (24 * 60 * 60 * 1000)).ceil();
  }

  Future<void> _restore(Word w) async {
    await widget.storage.restoreWord(w.id);
    if (!mounted) return;
    setState(() {});
    widget.onChanged();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已恢复「${w.foreign}」'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _purge(Word w) async {
    await widget.storage.permanentlyDeleteWord(w.id);
    if (!mounted) return;
    setState(() {});
    widget.onChanged();
  }

  Future<void> _emptyTrash() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('清空回收站'),
        content: const Text('清空后无法恢复，确定吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.storage.emptyTrash();
    if (!mounted) return;
    setState(() {});
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final words = widget.storage.getDeletedWords();
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('回收站'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (words.isNotEmpty)
            TextButton(
              onPressed: _emptyTrash,
              child: const Text(
                '清空',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
        ],
      ),
      body: words.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.delete_outline,
                      size: 56, color: Colors.grey[400]),
                  const SizedBox(height: 12),
                  const Text(
                    '回收站是空的',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: words.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, idx) {
                final w = words[idx];
                final days = _remainingDays(w);
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.redAccent.withOpacity(0.2)),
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
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              w.chinese,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$days 天后彻底删除',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.redAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: '恢复',
                        icon: const Icon(Icons.restore,
                            color: AppTheme.primaryGreen),
                        onPressed: () => _restore(w),
                      ),
                      IconButton(
                        tooltip: '彻底删除',
                        icon: const Icon(Icons.close,
                            color: Colors.redAccent, size: 20),
                        onPressed: () => _purge(w),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
