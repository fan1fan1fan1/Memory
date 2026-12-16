import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/storage_service.dart';

class AddWordPage extends StatefulWidget {
  const AddWordPage({super.key});

  @override
  State<AddWordPage> createState() => _AddWordPageState();
}

class _AddWordPageState extends State<AddWordPage> {
  final StorageService _storage = StorageService();
  final _foreignController = TextEditingController();
  final _chineseController = TextEditingController();

  String? _selectedPos;
  String? _selectedFolderId;

  final List<String> _posOptions = const [
    'v.', 'n.', 'adj.', 'adv.', 'prep.', 'conj.', 'pron.', 'art.', 'num.', 'int.', 'aux.', 'vt.', 'vi.',
  ];

  @override
  void initState() {
    super.initState();
    _storage.init().then((_) => setState(() {}));
  }

  @override
  void dispose() {
    _foreignController.dispose();
    _chineseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('添加单词'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTextField(
              controller: _foreignController,
              label: '外语',
              hint: '例如: cultural pilgrimage',
            ),
            const SizedBox(height: 14),
            _buildTextField(
              controller: _chineseController,
              label: '中文',
              hint: '例如: 文化朝圣',
              maxLines: 2,
            ),
            const SizedBox(height: 14),

            // 词性
            const Text(
              '词性（选填）',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _posOptions.map((pos) {
                final selected = _selectedPos == pos;
                return ChoiceChip(
                  label: Text(pos),
                  selected: selected,
                  onSelected: (_) => setState(() {
                    _selectedPos = selected ? null : pos;
                  }),
                  selectedColor: AppTheme.primaryGreen,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : AppTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // 分区
            const Text(
              '分区（选填）',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.lightGreen),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String?>(
                  value: _selectedFolderId,
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('不分区'),
                    ),
                    ..._storage.folders.map((f) => DropdownMenuItem(
                          value: f.id,
                          child: Text(f.name),
                        )),
                  ],
                  onChanged: (v) => setState(() => _selectedFolderId = v),
                ),
              ),
            ),
            const SizedBox(height: 32),

            ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text('保存', style: TextStyle(fontSize: 17)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppTheme.textSecondary),
          ),
        ),
      ],
    );
  }

  Future<void> _save() async {
    final foreign = _foreignController.text.trim();
    final chinese = _chineseController.text.trim();
    if (foreign.isEmpty || chinese.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请填写外语和中文')),
      );
      return;
    }
    await _storage.addWord(
      foreign,
      chinese,
      partOfSpeech: _selectedPos,
      folderId: _selectedFolderId,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已添加 ✓')),
    );
    Navigator.pop(context);
  }
}
