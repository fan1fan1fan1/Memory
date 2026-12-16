import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/storage_service.dart';
import '../models/word.dart';
import 'flashcard_page.dart';
import 'recite_page.dart';
import 'add_word_page.dart';

enum CardScope { all, pending, completed, folder }

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final StorageService _storage = StorageService();

  // 多选范围：唯一标识集合
  // 'all' | 'pending' | 'completed' | 'folder:<id>'
  final Set<String> _selectedScopes = {'all'};

  // 抽卡 / 背诵 公共配置
  int? _limit; // null = 全部
  int _order = 0; // 0 随机, 1 默认顺序, 2 外语 A-Z, 3 中文 A-Z

  // 抽卡状态：如果非 null，显示抽卡页面（保留底部导航栏）
  _FlashcardArgs? _flashcardArgs;

  // 背诵状态：如果非 null，显示背诵页面（保留底部导航栏）
  _ReciteArgs? _reciteArgs;

  String get _scopeLabel {
    if (_selectedScopes.isEmpty) return '选择范围';
    if (_selectedScopes.length == 1) {
      final key = _selectedScopes.first;
      if (key == 'all') return '全部单词';
      if (key == 'pending') return '待背区';
      if (key == 'completed') return '完成区';
      if (key.startsWith('folder:')) {
        final folderId = key.substring('folder:'.length);
        final folder = _storage.getFolderById(folderId);
        return folder?.name ?? '自定义分区';
      }
    }
    // 多选摘要
    final pending = <String>[];
    for (final key in _selectedScopes) {
      if (key == 'all') {
        pending.add('全部');
      } else if (key == 'pending') {
        pending.add('待背');
      } else if (key == 'completed') {
        pending.add('完成');
      } else if (key.startsWith('folder:')) {
        final folderId = key.substring('folder:'.length);
        final folder = _storage.getFolderById(folderId);
        pending.add(folder?.name ?? '分区');
      }
    }
    if (pending.length > 2) {
      return '${pending.sublist(0, 2).join('、')} 等 ${pending.length} 项';
    }
    return pending.join('、');
  }

  @override
  Widget build(BuildContext context) {
    // 如果正在抽卡，显示 FlashcardPage（底部导航栏保留）
    if (_flashcardArgs != null) {
      return FlashcardPage(
        showForeignFirst: _flashcardArgs!.showForeignFirst,
        scopeKeys: _flashcardArgs!.scopeKeys,
        sourceLabel: _flashcardArgs!.sourceLabel,
        initialWords: _flashcardArgs!.words,
        onBack: () {
          setState(() => _flashcardArgs = null);
        },
      );
    }

    // 如果正在背诵，显示 RecitePage（底部导航栏保留）
    if (_reciteArgs != null) {
      return RecitePage(
        words: _reciteArgs!.words,
        sourceLabel: _reciteArgs!.sourceLabel,
        storage: _storage,
        onBack: () {
          setState(() => _reciteArgs = null);
        },
      );
    }

    return _buildSelectionPage();
  }

  Widget _buildSelectionPage() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('抽卡'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SizedBox(
              width: 34,
              height: 34,
              child: Material(
                color: AppTheme.primaryGreen,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AddWordPage()),
                    );
                    setState(() {});
                  },
                  child: const Icon(Icons.add, color: Colors.white, size: 20),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 12),

                // 统计
                FutureBuilder(
                  future: _storage.init(),
                  builder: (_, __) {
                    final total = _storage.words.length;
                    final pending = _storage.getPendingWords().length;
                    final completed = _storage.getCompletedWords().length;
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildStatChip('全部 $total', AppTheme.primaryGreen),
                        const SizedBox(width: 8),
                        _buildStatChip('待背 $pending', const Color(0xFFFF9500)),
                        const SizedBox(width: 8),
                        _buildStatChip('完成 $completed', const Color(0xFF34C78B)),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 28),

                // 抽卡区域
                _buildStartSection(),
                const SizedBox(height: 16),
                // 背诵区域
                _buildReciteSection(),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildStartSection() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppTheme.lightGreen, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.style,
                    color: AppTheme.primaryGreen, size: 20),
              ),
              const SizedBox(width: 10),
              const Text(
                '开始抽卡',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildConfigControls(),
          const SizedBox(height: 18),

          // 两个按钮
          Row(
            children: [
              Expanded(
                child: _buildStartButton(
                  title: '选外语',
                  subtitle: '看外语想中文',
                  icon: Icons.translate,
                  onTap: () => _startFlashcard(true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStartButton(
                  title: '选中文',
                  subtitle: '看中文想外语',
                  icon: Icons.language,
                  onTap: () => _startFlashcard(false),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReciteSection() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppTheme.lightGreen, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.menu_book_outlined,
                    color: AppTheme.primaryGreen, size: 20),
              ),
              const SizedBox(width: 10),
              const Text(
                '背诵',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildConfigControls(),
          const SizedBox(height: 16),
          // 开始背诵按钮放在下边
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _startRecite,
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              label: const Text('开始背诵'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===== 抽卡 / 背诵 公共配置：范围 + 数量 + 顺序 =====
  Widget _buildConfigControls() {
    return FutureBuilder(
      future: _storage.init(),
      builder: (_, __) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildScopeSelectorRow(),
          const SizedBox(height: 14),
          _buildLimitSelector(),
          const SizedBox(height: 14),
          _buildOrderSelector(),
        ],
      ),
    );
  }

  Widget _buildScopeSelectorRow() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _showScopePicker,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.backgroundLight,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.primaryGreen),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.folder,
                    color: AppTheme.primaryGreen, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _scopeLabel,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right,
                  color: AppTheme.primaryGreen, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLimitSelector() {
    return _buildConfigRow(
      icon: Icons.format_list_numbered,
      label: '数量',
      value: _limit == null ? '全部' : '$_limit 个',
      color: AppTheme.primaryGreen,
      onTap: _showLimitPicker,
    );
  }

  Widget _buildOrderSelector() {
    const labels = ['随机', '默认顺序', '外语 A-Z', '中文 A-Z'];
    return _buildConfigRow(
      icon: Icons.sort,
      label: '顺序',
      value: labels[_order],
      color: AppTheme.primaryGreen,
      onTap: _showOrderPicker,
    );
  }

  // 与范围选择同一套样式的按钮行
  Widget _buildConfigRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.backgroundLight,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, color: color, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  void _showLimitPicker() {
    final isCustom = _limit != null && ![50, 100, 300].contains(_limit);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Center(
                child: Text(
                  '选择数量',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildScopeOption(
                icon: Icons.all_inclusive,
                label: '全部',
                color: AppTheme.primaryGreen,
                selected: _limit == null,
                onTap: () {
                  setState(() => _limit = null);
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 8),
              for (final n in [50, 100, 300])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _buildScopeOption(
                    icon: Icons.format_list_numbered,
                    label: '$n 个单词',
                    color: AppTheme.primaryGreen,
                    selected: _limit == n,
                    onTap: () {
                      setState(() => _limit = n);
                      Navigator.pop(context);
                    },
                  ),
                ),
              _buildScopeOption(
                icon: Icons.edit_outlined,
                label: isCustom ? '自定义（$_limit 个）' : '自定义数量',
                color: AppTheme.primaryGreen,
                selected: isCustom,
                onTap: () {
                  Navigator.pop(context);
                  _askCustomLimit();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOrderPicker() {
    const labels = ['随机', '默认顺序', '外语 A-Z', '中文 A-Z'];
    const icons = [
      Icons.shuffle,
      Icons.list_alt,
      Icons.sort_by_alpha,
      Icons.sort_by_alpha,
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Center(
                child: Text(
                  '选择顺序',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              for (int i = 0; i < labels.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _buildScopeOption(
                    icon: icons[i],
                    label: labels[i],
                    color: AppTheme.primaryGreen,
                    selected: _order == i,
                    onTap: () {
                      setState(() => _order = i);
                      Navigator.pop(context);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _askCustomLimit() async {
    final ctrl = TextEditingController(text: _limit?.toString() ?? '');
    final result = await showDialog<int>(
      context: context,
      barrierColor: Colors.black26,
      builder: (_) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 36),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.edit_outlined,
                        color: AppTheme.primaryGreen, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    '自定义数量',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                '输入本次要抽取的单词数量',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: '20',
                  hintStyle: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey[300],
                  ),
                  filled: true,
                  fillColor: AppTheme.backgroundLight,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        backgroundColor: AppTheme.backgroundLight,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        '取消',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final n = int.tryParse(ctrl.text.trim());
                        Navigator.pop(context, n);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        '确定',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    ctrl.dispose();
    if (result != null && result > 0) {
      setState(() => _limit = result);
    }
  }

  // 按顺序规则排序，再按数量截取
  List<Word> _prepareWords(List<Word> source) {
    final list = List<Word>.of(source);
    switch (_order) {
      case 1:
        break;
      case 2:
        list.sort((a, b) =>
            a.foreign.toLowerCase().compareTo(b.foreign.toLowerCase()));
        break;
      case 3:
        list.sort((a, b) => a.chinese.compareTo(b.chinese));
        break;
      default:
        list.shuffle();
    }
    if (_limit != null && _limit! < list.length) {
      return list.sublist(0, _limit!);
    }
    return list;
  }

  void _showScopePicker() {
    showModalBottomSheet<Set<String>>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      isScrollControlled: true,
      builder: (_) {
        final Set<String> temp = Set.of(_selectedScopes);
        // 全部 与 其他 互斥逻辑：选了全部就清空其他，选了非全部就取消全部
        return StatefulBuilder(
          builder: (ctx, setSheet) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const Center(
                    child: Text(
                      '选择范围（可多选）',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Center(
                    child: Text(
                      '选了「全部」会覆盖其他',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildScopeOption(
                    icon: Icons.menu_book,
                    label: '全部单词',
                    color: AppTheme.primaryGreen,
                    selected: temp.contains('all'),
                    onTap: () {
                      setSheet(() {
                        if (temp.contains('all')) {
                          temp.remove('all');
                        } else {
                          temp
                            ..clear()
                            ..add('all');
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  _buildScopeOption(
                    icon: Icons.star,
                    label: '待背区',
                    color: AppTheme.primaryGreen,
                    selected: temp.contains('pending'),
                    onTap: () {
                      setSheet(() {
                        if (temp.contains('all')) temp.remove('all');
                        if (temp.contains('pending')) {
                          temp.remove('pending');
                        } else {
                          temp.add('pending');
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  _buildScopeOption(
                    icon: Icons.check_circle,
                    label: '完成区',
                    color: AppTheme.primaryGreen,
                    selected: temp.contains('completed'),
                    onTap: () {
                      setSheet(() {
                        if (temp.contains('all')) temp.remove('all');
                        if (temp.contains('completed')) {
                          temp.remove('completed');
                        } else {
                          temp.add('completed');
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    child: const Text(
                      '我的分区',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  ..._storage.folders.map((folder) {
                    final key = 'folder:${folder.id}';
                    final selected = temp.contains(key);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _buildScopeOption(
                        icon: Icons.folder,
                        label: folder.name,
                        color: AppTheme.primaryGreen,
                        selected: selected,
                        onTap: () {
                          setSheet(() {
                            if (temp.contains('all')) temp.remove('all');
                            if (selected) {
                              temp.remove(key);
                            } else {
                              temp.add(key);
                            }
                          });
                        },
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (temp.isEmpty) return;
                        setState(() => _selectedScopes
                          ..clear()
                          ..addAll(temp));
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        '确定（已选 ${temp.length} 项）',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// 按多选范围合并并去重所有单词
  List<Word> _collectSelectedWords() {
    final all = <Word>[];
    for (final key in _selectedScopes) {
      if (key == 'all') {
        all.addAll(_storage.getActiveWords());
      } else if (key == 'pending') {
        all.addAll(_storage.getPendingWords());
      } else if (key == 'completed') {
        all.addAll(_storage.getCompletedWords());
      } else if (key.startsWith('folder:')) {
        final folderId = key.substring('folder:'.length);
        all.addAll(_storage.getWordsByFolder(folderId));
      }
    }
    // 按 id 去重
    final seen = <String>{};
    return all.where((w) => seen.add(w.id)).toList();
  }

  Widget _buildScopeOption({
    required IconData icon,
    required String label,
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected ? color.withOpacity(0.1) : Colors.transparent,
            border: Border.all(
              color: selected ? color : color.withOpacity(0.3),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: selected ? color : AppTheme.textPrimary,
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

  Widget _buildStartButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppTheme.primaryGreen,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: Colors.white, size: 28),
              const SizedBox(height: 6),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _startFlashcard(bool showForeignFirst) {
    final words = _collectSelectedWords();
    final sourceLabel = _scopeLabel;

    final prepared = _prepareWords(words);

    if (prepared.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('没有可抽卡的单词，请先添加或导入！')),
      );
      return;
    }

    setState(() {
      _flashcardArgs = _FlashcardArgs(
        showForeignFirst: showForeignFirst,
        scopeKeys: Set.of(_selectedScopes),
        sourceLabel: sourceLabel,
        words: prepared,
      );
    });
  }

  void _startRecite() {
    final words = _collectSelectedWords();
    final sourceLabel = _scopeLabel;

    final prepared = _prepareWords(words);

    if (prepared.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('没有可背诵的单词，请先添加或导入！')),
      );
      return;
    }

    setState(() {
      _reciteArgs = _ReciteArgs(words: prepared, sourceLabel: sourceLabel);
    });
  }
}

class _ReciteArgs {
  final List<Word> words;
  final String sourceLabel;

  _ReciteArgs({required this.words, required this.sourceLabel});
}

class _FlashcardArgs {
  final bool showForeignFirst;
  final Set<String> scopeKeys;
  final String sourceLabel;
  final List<Word> words;

  _FlashcardArgs({
    required this.showForeignFirst,
    required this.scopeKeys,
    required this.sourceLabel,
    required this.words,
  });
}
