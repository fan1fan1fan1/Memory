import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/storage_service.dart';
import '../models/word.dart';

/// 背诵 / 模拟考页面（嵌入在首页，保留底部导航栏）
/// 背诵：A4 纸样式，左侧外语、右侧中文
/// 模拟考：左侧提示（中文或外语），右侧输入答案
class RecitePage extends StatefulWidget {
  final List<Word> words;
  final String sourceLabel;
  final StorageService storage;
  final VoidCallback onBack;

  const RecitePage({
    super.key,
    required this.words,
    required this.sourceLabel,
    required this.storage,
    required this.onBack,
  });

  @override
  State<RecitePage> createState() => _RecitePageState();
}

class _RecitePageState extends State<RecitePage> {
  static const Color _paperColor = Colors.white;
  static const Color _lineColor = Color(0xFFEEEFF1);

  /// false = 背诵列表；true = 模拟考
  bool _examMode = false;

  /// true = 提示中文（写外语）；false = 提示外语（写中文）
  bool _promptIsChinese = true;

  bool _submitted = false;

  final Map<String, TextEditingController> _controllers = {};
  final Set<String> _revealed = {};

  TextEditingController _controllerFor(String id) {
    return _controllers.putIfAbsent(id, () => TextEditingController());
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _promptOf(Word w) => _promptIsChinese ? w.chinese : w.foreign;

  String _answerOf(Word w) => _promptIsChinese ? w.foreign : w.chinese;

  bool _isCorrect(Word w) {
    final input = _controllerFor(w.id).text.trim().toLowerCase();
    final answer = _answerOf(w).trim().toLowerCase();
    if (input.isEmpty) return false;
    return input == answer;
  }

  int get _correctCount =>
      widget.words.where((w) => _isCorrect(w)).length;

  List<Word> get _wrongWords =>
      widget.words.where((w) => !_isCorrect(w)).toList();

  Future<void> _startExam() async {
    final choice = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                '选择考察方式',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '题目会显示一种语言，你需要写出另一种',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 18),
              _buildChoiceTile(
                icon: Icons.menu_book_outlined,
                title: '看中文 → 写外语',
                subtitle: '左侧显示中文，右侧填写外语',
                onTap: () => Navigator.pop(context, true),
              ),
              const SizedBox(height: 10),
              _buildChoiceTile(
                icon: Icons.translate,
                title: '看外语 → 写中文',
                subtitle: '左侧显示外语，右侧填写中文',
                onTap: () => Navigator.pop(context, false),
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !mounted) return;
    setState(() {
      _promptIsChinese = choice;
      _examMode = true;
      _submitted = false;
      _revealed.clear();
      for (final c in _controllers.values) {
        c.clear();
      }
    });
  }

  Widget _buildChoiceTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppTheme.primaryGreen.withOpacity(0.06),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppTheme.primaryGreen.withOpacity(0.25),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppTheme.primaryGreen, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right,
                  color: AppTheme.primaryGreen, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            _examMode ? Icons.arrow_back : Icons.arrow_back_ios_new,
            color: AppTheme.textPrimary,
          ),
          onPressed: () {
            if (_examMode) {
              setState(() => _examMode = false);
            } else {
              widget.onBack();
            }
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_examMode ? '模拟考' : '背诵',
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary)),
            Text(widget.sourceLabel,
                style: const TextStyle(
                    fontSize: 11, color: AppTheme.textSecondary)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: !_examMode
                ? ElevatedButton.icon(
                    onPressed: widget.words.isEmpty ? null : _startExam,
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('考察'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  )
                : _submitted
                    ? const SizedBox.shrink()
                    : ElevatedButton(
                        onPressed: () => setState(() => _submitted = true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryGreen,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('提交'),
                      ),
          ),
        ],
      ),
      body: widget.words.isEmpty
          ? const Center(child: Text('没有可背诵的单词'))
          : _buildPaper(),
    );
  }

  Widget _buildPaper() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
      child: Container(
        decoration: BoxDecoration(
          color: _paperColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFEDEDED)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            if (_examMode && _submitted) _buildSummary(),
            _buildHeaderRow(),
            ...List.generate(widget.words.length, (i) {
              final w = widget.words[i];
              return Column(
                children: [
                  _examMode ? _buildExamRow(w, i + 1) : _buildReciteRow(w, i + 1),
                  Divider(height: 1, color: _lineColor, thickness: 1),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _lineColor, width: 1)),
      ),
      child: Row(
        children: [
          const SizedBox(width: 26),
          Expanded(
            child: Text(
              _examMode
                  ? (_promptIsChinese ? '中文（提示）' : '外语（提示）')
                  : '外语',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.grey[600],
              ),
            ),
          ),
          Container(width: 1, height: 16, color: _lineColor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _examMode
                  ? (_promptIsChinese ? '外语（作答）' : '中文（作答）')
                  : '中文',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.grey[600],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReciteRow(Word w, int index) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 26,
            child: Text(
              '$index',
              style: TextStyle(fontSize: 11, color: Colors.grey[400]),
            ),
          ),
          Expanded(
            child: Text(
              w.foreign,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
                height: 1.35,
              ),
            ),
          ),
          Container(width: 1, height: 20, color: _lineColor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              w.chinese,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF4A4A4A),
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExamRow(Word w, int index) {
    final correct = _isCorrect(w);
    final revealed = _revealed.contains(w.id) || _submitted;
    final answerText = _answerOf(w);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      color: _submitted && !correct
          ? const Color(0xFFFFF1F1)
          : Colors.transparent,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 26,
            child: Text(
              '$index',
              style: TextStyle(fontSize: 11, color: Colors.grey[400]),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                _promptOf(w),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                  height: 1.35,
                ),
              ),
            ),
          ),
          Container(width: 1, height: 24, color: _lineColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_submitted)
                  Row(
                    children: [
                      Icon(
                        correct ? Icons.check_circle : Icons.cancel,
                        size: 18,
                        color: correct
                            ? const Color(0xFF34C78B)
                            : Colors.redAccent,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          answerText,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: correct
                                ? const Color(0xFF34C78B)
                                : Colors.redAccent,
                          ),
                        ),
                      ),
                    ],
                  )
                else ...[
                  TextField(
                    controller: _controllerFor(w.id),
                    enabled: !_submitted,
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: '输入答案',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[400],
                      ),
                      border: UnderlineInputBorder(
                        borderSide: BorderSide(color: _lineColor),
                      ),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: _lineColor),
                      ),
                    ),
                  ),
                  if (revealed)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '答案：$answerText',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                    )
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 26),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () =>
                            setState(() => _revealed.add(w.id)),
                        child: const Text(
                          '看答案',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    final total = widget.words.length;
    final correct = _correctCount;
    final wrong = _wrongWords;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: wrong.isEmpty
            ? const Color(0xFFE8F5E9)
            : const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '答对 $correct / $total',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: wrong.isEmpty
                  ? const Color(0xFF2E7D32)
                  : const Color(0xFFE65100),
            ),
          ),
          if (wrong.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              '答错的单词：',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              wrong
                  .map((w) => '${w.foreign}（${w.chinese}）')
                  .join('、'),
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textPrimary,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
