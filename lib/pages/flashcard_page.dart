import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/storage_service.dart';
import '../models/word.dart';

class FlashcardPage extends StatefulWidget {
  final bool showForeignFirst;
  final Set<String> scopeKeys; // 'all' | 'pending' | 'completed' | 'folder:<id>'
  final String sourceLabel;
  final VoidCallback? onBack;
  final List<Word>? initialWords;

  const FlashcardPage({
    super.key,
    required this.showForeignFirst,
    this.scopeKeys = const {'all'},
    this.sourceLabel = '全部单词',
    this.onBack,
    this.initialWords,
  });

  @override
  State<FlashcardPage> createState() => _FlashcardPageState();
}

class _FlashcardPageState extends State<FlashcardPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _flipController;
  final StorageService _storage = StorageService();

  List<Word> _deck = [];
  int _currentIndex = 0;
  bool _isFlipped = false;
  bool _isSwiping = false;
  bool _isStatusChanging = false;
  int _deckVersion = 0; // 牌堆结构变化时重建 PageView，避免索引错乱

  Word? get _currentWord =>
      (_currentIndex >= 0 && _currentIndex < _deck.length)
          ? _deck[_currentIndex]
          : null;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _pageController = PageController();
    _initDeck();
  }

  Future<void> _initDeck() async {
    await _storage.init();
    if (widget.initialWords != null) {
      setState(() {
        _deck = List<Word>.of(widget.initialWords!);
        _currentIndex = 0;
      });
      return;
    }
    // fallback：按 scopeKeys 合并
    final all = <Word>[];
    for (final key in widget.scopeKeys) {
      if (key == 'all') {
        all.addAll(_storage.getActiveWords());
      } else if (key == 'pending') {
        all.addAll(_storage.getPendingWords());
      } else if (key == 'completed') {
        all.addAll(_storage.getCompletedWords());
      } else if (key.startsWith('folder:')) {
        final folderId = key.substring('folder:'.length);
        all.addAll(_storage.getActiveWords(folderId: folderId));
      }
    }
    all.shuffle(Random());
    setState(() {
      _deck = all;
      _currentIndex = 0;
    });
  }

  late PageController _pageController;

  @override
  void dispose() {
    _flipController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _flipCard() {
    setState(() => _isFlipped = !_isFlipped);
    if (_isFlipped) {
      _flipController.forward(from: 0);
    } else {
      _flipController.reverse(from: 1);
    }
  }

  Future<void> _prepSwipe() async {
    _isSwiping = true;
    _flipController.value = 0; // 直接设值，无动画，避免新卡片闪
    setState(() => _isFlipped = false);
  }

  // 上一张 - 卡片向左滑，显示之前的
  Future<void> _prevCard() async {
    if (_isSwiping || _isStatusChanging || _deck.isEmpty) return;
    await _prepSwipe();

    if (_currentIndex > 0) {
      await _pageController.previousPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    } else {
      // 第一张了，跳到最后一张
      await _pageController.animateToPage(
        _deck.length - 1,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
    _isSwiping = false;
  }

  // 下一张 - 卡片向右滑，显示下一张
  Future<void> _nextCard() async {
    if (_isSwiping || _isStatusChanging || _deck.isEmpty) return;
    await _prepSwipe();

    if (_currentIndex < _deck.length - 1) {
      await _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    } else {
      // 最后一张，循环回第一张（不洗牌，保持顺序稳定）
      await _pageController.animateToPage(
        0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
    _isSwiping = false;
  }

  // 当前单词是否仍属于当前抽卡范围
  bool _matchesScope(Word w) {
    for (final key in widget.scopeKeys) {
      if (key == 'all') {
        if (w.status != 2) return true;
      } else if (key == 'pending') {
        if (w.status == 1) return true;
      } else if (key == 'completed') {
        if (w.status == 2) return true;
      } else if (key.startsWith('folder:')) {
        final folderId = key.substring('folder:'.length);
        if (w.status != 2 && w.folderId == folderId) return true;
      }
    }
    return false;
  }

  // 状态变化后，如果该单词不再属于当前范围，就把它从牌堆中移除
  void _removeCurrentFromDeck() {
    if (_deck.isEmpty) return;
    final old = _pageController;
    setState(() {
      final idx = _currentIndex;
      if (idx >= 0 && idx < _deck.length) {
        _deck.removeAt(idx);
      }
      if (_deck.isEmpty) {
        _currentIndex = 0;
      } else if (_currentIndex >= _deck.length) {
        _currentIndex = _deck.length - 1;
      }
      _isFlipped = false;
      _flipController.value = 0;
      _deckVersion++;
      _pageController = PageController(initialPage: _currentIndex);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      old.dispose();
    });
  }

  // 中心 toast
  void _showToast(String text, {Color color = AppTheme.primaryGreen}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              text,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(top: 120, left: 80, right: 80, bottom: 0),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // 待背 / 完成 均为开关：再点一次同一单词即取消
  Future<void> _addToPending() async {
    final word = _currentWord;
    if (word == null || _isSwiping || _isStatusChanging) return;
    _isStatusChanging = true;
    final newStatus = word.status == 1 ? 0 : 1;
    await _storage.setWordStatus(word.id, newStatus);
    if (!mounted) {
      _isStatusChanging = false;
      return;
    }
    final updated = word.copyWith(status: newStatus);
    if (!_matchesScope(updated)) {
      // 已经不属于当前范围（比如在待背区取消待背），从牌堆移除
      _removeCurrentFromDeck();
    } else {
      setState(() {
        final idx = _deck.indexWhere((w) => w.id == word.id);
        if (idx != -1) _deck[idx] = updated;
      });
    }
    _isStatusChanging = false;
    _showToast(
      newStatus == 1 ? '已加入待背 ⭐' : '已取消待背',
      color: newStatus == 1 ? AppTheme.primaryGreen : AppTheme.textSecondary,
    );
  }

  Future<void> _markCompleted() async {
    final word = _currentWord;
    if (word == null || _isSwiping || _isStatusChanging) return;
    _isStatusChanging = true;
    final newStatus = word.status == 2 ? 0 : 2;
    await _storage.setWordStatus(word.id, newStatus);
    if (!mounted) {
      _isStatusChanging = false;
      return;
    }
    final updated = word.copyWith(status: newStatus);
    if (!_matchesScope(updated)) {
      _removeCurrentFromDeck();
    } else {
      setState(() {
        final idx = _deck.indexWhere((w) => w.id == word.id);
        if (idx != -1) _deck[idx] = updated;
      });
    }
    _isStatusChanging = false;
    _showToast(
      newStatus == 2 ? '已移入完成区 ✅' : '已取消完成',
      color: newStatus == 2 ? AppTheme.primaryGreen : AppTheme.textSecondary,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
                onPressed: widget.onBack,
              )
            : null,
        title: const Text('抽卡', style: TextStyle(color: AppTheme.textPrimary)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _deck.isEmpty
          ? _buildEmpty()
          : SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: _buildProgress(),
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: _buildSourceTag(),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.45,
                    child: _buildCardSwiper(),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: _buildActionButtons(),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.menu_book_outlined, size: 64, color: AppTheme.lightGreen),
          const SizedBox(height: 16),
          const Text(
            '没有单词了 🎉',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text('所有单词都已完成，去导入更多吧~'),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('返回首页'),
          ),
        ],
      ),
    );
  }

  Widget _buildProgress() {
    final total = _deck.length;
    final current = _currentIndex + 1;
    return Row(
      children: [
        Text(
          '$current / $total',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppTheme.primaryGreen,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: total > 0 ? current / total : 0,
              backgroundColor: AppTheme.lightGreen.withOpacity(0.3),
              valueColor: const AlwaysStoppedAnimation(AppTheme.primaryGreen),
              minHeight: 6,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSourceTag() {
    final sourceLabel = _currentWord?.folderId != null
        ? (_storage.getFolderById(_currentWord!.folderId!)?.name ?? widget.sourceLabel)
        : widget.sourceLabel;
    final status = _currentWord?.status ?? 0;
    String statusText = '';
    Color statusColor = AppTheme.textSecondary;
    if (status == 1) {
      statusText = ' 待背';
      statusColor = const Color(0xFFFF9500);
    } else if (status == 2) {
      statusText = ' 完成';
      statusColor = const Color(0xFF34C78B);
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.source_outlined,
            size: 12, color: AppTheme.textSecondary),
        const SizedBox(width: 4),
        Text(
          '$sourceLabel$statusText',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: statusText.isEmpty ? AppTheme.textSecondary : statusColor,
          ),
        ),
      ],
    );
  }

  Widget _buildCardSwiper() {
    return PageView.builder(
      key: ValueKey(_deckVersion),
      controller: _pageController,
      physics: const PageScrollPhysics(),
      onPageChanged: (index) {
        _flipController.value = 0; // 直接设值，避免新卡片闪
        setState(() {
          _currentIndex = index;
          _isFlipped = false;
        });
      },
      itemCount: _deck.length,
      itemBuilder: (context, index) {
        final word = _deck[index];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: _buildFlipCard(word),
        );
      },
    );
  }

  Widget _buildFlipCard(Word word) {
    return GestureDetector(
      onTap: _flipCard,
      child: AnimatedBuilder(
        animation: _flipController,
        builder: (_, child) {
          final angle = _flipController.value * 3.14159265;
          final isFront = angle <= 1.57079632;

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.002)
              ..rotateY(angle),
            child: isFront
                ? _buildCardFront(word)
                : Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(3.14159265),
                    child: _buildCardBack(word),
                  ),
          );
        },
      ),
    );
  }

  Widget _buildCardFront(Word word) {
    final mainText = widget.showForeignFirst ? word.foreign : word.chinese;
    final label = widget.showForeignFirst ? '外语' : '中文';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE8F7EF), Color(0xFFD0EEDC)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
            color: AppTheme.primaryGreen.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppTheme.lightGreen.withOpacity(0.6),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.darkGreen,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            mainText,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            '点击翻转',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardBack(Word word) {
    final translation =
        widget.showForeignFirst ? word.chinese : word.foreign;
    final backLabel = widget.showForeignFirst ? '中文' : '外语';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
            color: AppTheme.primaryGreen.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppTheme.lightGreen.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              backLabel,
              style: const TextStyle(
                color: AppTheme.darkGreen,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (word.partOfSpeech != null)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                word.partOfSpeech!,
                style: const TextStyle(
                  color: AppTheme.darkGreen,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (word.partOfSpeech != null) const SizedBox(height: 16),
          Text(
            translation,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: widget.showForeignFirst ? 28 : 32,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 上一张 / 下一张
        Row(
          children: [
            Expanded(
              child: _actionBtn(
                icon: Icons.chevron_left,
                label: '上一张',
                color: AppTheme.textSecondary,
                onTap: _prevCard,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _actionBtn(
                icon: Icons.chevron_right,
                label: '下一张',
                color: AppTheme.textSecondary,
                onTap: _nextCard,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // 待背 / 完成
        Row(
          children: [
            Expanded(
              child: _actionBtn(
                icon: Icons.star_border,
                label: '待背',
                color: const Color(0xFFFF9500),
                onTap: _addToPending,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _actionBtn(
                icon: Icons.check_circle,
                label: '完成',
                color: AppTheme.primaryGreen,
                onTap: _markCompleted,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _actionBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: color.withOpacity(0.4), width: 1.2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
