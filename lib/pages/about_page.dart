import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../services/storage_service.dart';
import '../models/word.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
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

            // 图标 + 名字
            Center(
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.lightGreen.withOpacity(0.5),
                      blurRadius: 20,
                      spreadRadius: 2,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset('3.jpg', fit: BoxFit.cover),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Center(
              child: Text(
                'Memory',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                  letterSpacing: 2,
                ),
              ),
            ),
            const SizedBox(height: 28),

            // 四个大按钮
            _buildItem(
              icon: Icons.info_outline,
              title: '关于',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AboutDetailPage()),
              ),
            ),
            const SizedBox(height: 10),

            // 回收站
            _buildItem(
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
            const SizedBox(height: 10),

            // 数据统计 按钮
            _buildItem(
              icon: Icons.bar_chart,
              title: '数据统计',
              subtitle: '${_storage.words.length} 单词，${_storage.folders.length} 分区',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const StatsPage()),
              ),
            ),
            const SizedBox(height: 10),
            // 危险操作 按钮
            _buildItem(
              icon: Icons.warning,
              title: '危险操作',
              subtitle: '清空完成区 / 全部数据',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DangerPage()),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    String? subtitle,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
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
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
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
}

// ========== 子页面 ==========

class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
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
      appBar: AppBar(
        title: const Text('数据统计', style: TextStyle(color: AppTheme.textPrimary)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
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
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, int value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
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
}

class DangerPage extends StatefulWidget {
  const DangerPage({super.key});

  @override
  State<DangerPage> createState() => _DangerPageState();
}

class _DangerPageState extends State<DangerPage> {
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
      appBar: AppBar(
        title: const Text('危险操作', style: TextStyle(color: AppTheme.textPrimary)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            _buildDangerCard(
              title: '清空完成区',
              subtitle: '只清空标为完成的单词',
              onTap: _clearCompleted,
            ),
            const SizedBox(height: 12),
            _buildDangerCard(
              title: '清空全部数据',
              subtitle: '删除所有单词和分区，不可恢复',
              onTap: _clearAll,
            ),
          ],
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
                  backgroundColor:
                      danger ? Colors.redAccent : AppTheme.primaryGreen,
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

class AboutDetailPage extends StatelessWidget {
  const AboutDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('关于', style: TextStyle(color: AppTheme.textPrimary)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.lightGreen.withOpacity(0.5),
                      blurRadius: 20,
                      spreadRadius: 2,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset('3.jpg', fit: BoxFit.cover),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'Memory',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.lightGreen),
              ),
              child: const Text(
                'Memory 是一款简洁纯粹的背单词工具。随机抽卡、分区管理、翻卡记忆，让背诵变得简单高效。',
                style: TextStyle(fontSize: 15, color: AppTheme.textSecondary, height: 1.7),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.lightGreen),
              ),
              child: const Row(
                children: [
                  Icon(Icons.person_outline, color: AppTheme.primaryGreen),
                  SizedBox(width: 12),
                  Text(
                    '作者：2282090729@qq.com',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _buildLink(
              icon: Icons.help_outline,
              title: '常见问题',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FAQPage()),
              ),
            ),
            const SizedBox(height: 10),
            _buildLink(
              icon: Icons.email_outlined,
              title: '反馈',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FeedbackPage()),
              ),
            ),
            const SizedBox(height: 10),
            _buildLink(
              icon: Icons.system_update_outlined,
              title: '检查更新',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const UpdatePage()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLink({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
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
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class FAQPage extends StatelessWidget {
  const FAQPage({super.key});

  @override
  Widget build(BuildContext context) {
    final faqs = [
      ('如何导入单词？', '工具页 → 导入 → 选择 txt 文件，格式为"外语,中文"（逗号分隔），每行一个单词。'),
      ('导入的单词在哪？', '导入的单词会自动归入"导入"分区，也可以在首页抽卡时选择全部或指定分区。'),
      ('待背和完成有什么区别？', '待背的单词仍然参与随机抽卡，完成的单词不再出现，相当于"我会了"。'),
      ('可以手动添加单词吗？', '可以，首页右上角"+"按钮，填写外语、中文、词性（选填）、分区（选填）即可。'),
      ('同义词怎么看？', '工具页 → 同义近义词，系统会自动把中文完全相同的单词归到一起。'),
      ('导出的格式是什么？', 'txt 文件，每行"外语,中文"（逗号分隔），可以直接再次导入。'),
    ];

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('常见问题', style: TextStyle(color: AppTheme.textPrimary)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView.builder(
          padding: const EdgeInsets.all(24),
          itemCount: faqs.length,
          itemBuilder: (context, index) {
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.lightGreen),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryGreen,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Center(
                          child: Text(
                            'Q',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          faqs[index].$1,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: AppTheme.lightGreen.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Center(
                          child: Text(
                            'A',
                            style: TextStyle(color: AppTheme.darkGreen, fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          faqs[index].$2,
                          style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary, height: 1.7),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class FeedbackPage extends StatelessWidget {
  const FeedbackPage({super.key});

  @override
  Widget build(BuildContext context) {
    const email = '2282090729@qq.com';

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('反馈', style: TextStyle(color: AppTheme.textPrimary)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 60),
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(Icons.email_outlined, size: 40, color: AppTheme.primaryGreen),
              ),
              const SizedBox(height: 24),
              const Text(
                '有问题或建议？',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                '欢迎发邮件联系作者',
                style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 32),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(const ClipboardData(text: email));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('邮箱已复制到剪贴板')),
                  );
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.primaryGreen, width: 1.5),
                  ),
                  child: const Column(
                    children: [
                      Text(
                        email,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        '点击复制邮箱',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class UpdatePage extends StatelessWidget {
  const UpdatePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('检查更新', style: TextStyle(color: AppTheme.textPrimary)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 80),
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Icon(Icons.check_circle, size: 56, color: AppTheme.primaryGreen),
              ),
              const SizedBox(height: 28),
              const Text(
                '已是最新版本',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                '当前版本 v1.0.0',
                style: TextStyle(fontSize: 14, color: AppTheme.textSecondary.withOpacity(0.8)),
              ),
              const SizedBox(height: 40),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.lightGreen),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: AppTheme.primaryGreen),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '有新版本时会在此提示，敬请期待~',
                        style: TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.6),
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
