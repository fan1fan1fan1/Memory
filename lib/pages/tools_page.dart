import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../services/storage_service.dart';
import '../models/word.dart';

// 全局：用系统编码解码（中文 Windows 默认 GBK）
String decodeGBK(List<int> bytes) {
  try {
    return systemEncoding.decode(bytes);
  } catch (_) {
    return utf8.decode(bytes, allowMalformed: true);
  }
}

class ToolsPage extends StatefulWidget {
  const ToolsPage({super.key});

  @override
  State<ToolsPage> createState() => _ToolsPageState();
}

class _ToolsPageState extends State<ToolsPage> {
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
        title: const Text('工具'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildToolCard(
            icon: Icons.upload_file,
            title: '导入单词',
            subtitle: '从 txt 文件导入\n格式：外语,中文 逗号分隔',
            color: AppTheme.primaryGreen,
            onTap: _importWords,
          ),
          const SizedBox(height: 12),
          _buildToolCard(
            icon: Icons.download_done,
            title: '导出单词',
            subtitle: '导出为 txt 文件',
            color: AppTheme.darkGreen,
            onTap: _exportWords,
          ),
          const SizedBox(height: 12),
          _buildToolCard(
            icon: Icons.content_paste,
            title: '粘贴文本导入',
            subtitle: '直接粘贴文本内容进行导入',
            color: AppTheme.mintGreen,
            onTap: _importFromClipboard,
          ),
          const SizedBox(height: 12),
          _buildToolCard(
            icon: Icons.auto_awesome,
            title: '同义近义词',
            subtitle: '中文意思相近的单词自动分组',
            color: AppTheme.primaryGreen,
            onTap: _showSynonyms,
          ),
        ],
      ),
    );
  }

  Widget _buildToolCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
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
                child: Icon(icon, color: color, size: 26),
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
                    const SizedBox(height: 4),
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
              const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _importWords() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt'],
      );
      if (result == null || result.files.single.path == null) return;

      final file = File(result.files.single.path!);
      // 尝试多种编码读取（UTF-8 和 GBK）
      String content;
      final bytes = await file.readAsBytes();
      try {
        content = utf8.decode(bytes);
        // 检查是否包含替换字符，说明 UTF-8 解析失败
        if (content.contains('\uFFFD')) {
          content = decodeGBK(bytes);
        }
      } catch (_) {
        content = decodeGBK(bytes);
      }

      if (!mounted) return;
      final folderId = await _askImportFolder();
      if (!mounted) return;
      final res = await _storage.importFromText(content, folderId: folderId);
      if (!mounted) return;
      _showImportResult(res);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('导入失败：$e')),
      );
    }
  }

  /// 统一的导入结果弹窗：显示成功数、更新数、跳过数，以及被跳过的具体内容
  void _showImportResult(Map<String, dynamic> res) {
    final skippedLines = (res['skippedLines'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
    final added = res['added'] as int? ?? 0;
    final updated = res['updated'] as int? ?? 0;
    final skippedCount = res['skipped'] as int? ?? 0;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('导入完成'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_buildSummary(added, updated, skippedCount)),
              if (skippedLines.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  '被跳过的内容：',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Flexible(
                  child: Container(
                    constraints: const BoxConstraints(maxHeight: 220),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (int i = 0; i < skippedLines.length; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Text(
                                '${i + 1}. ${skippedLines[i]}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {});
            },
            child: const Text('好的'),
          ),
        ],
      ),
    );
  }

  String _buildSummary(int added, int updated, int skipped) {
    final parts = <String>[];
    if (added > 0) parts.add('新增 $added 条');
    if (updated > 0) parts.add('归位 $updated 条');
    if (skipped > 0) parts.add('跳过 $skipped 条');
    return parts.isEmpty ? '没有任何变化' : parts.join('，');
  }

  /// 让用户选择：加入已有分区 or 新建分区 or 无分区
  /// 返回 folderId（null 表示无分区），用户取消返回 null 也表示取消
  Future<String?> _askImportFolder() async {
    final folders = _storage.folders;
    String? chosenFolderId; // 最终结果
    String? tempExistingId; // 临时标记：选中的已有分区 id
    final newNameController = TextEditingController();
    bool confirmed = false;

    await showDialog<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialog) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Text('导入到哪个分区？'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 无分区
                    _folderOpt(
                      label: '无分区',
                      selected: tempExistingId == '__none__',
                      onTap: () => setDialog(() {
                        tempExistingId = '__none__';
                        newNameController.clear();
                      }),
                    ),
                    // 已有分区
                    for (final f in folders)
                      _folderOpt(
                        label: f.name,
                        selected: tempExistingId == f.id,
                        onTap: () => setDialog(() {
                          tempExistingId = f.id;
                          newNameController.clear();
                        }),
                      ),
                    const SizedBox(height: 16),
                    const Text(
                      '或新建分区：',
                      style: TextStyle(
                          fontSize: 13, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: newNameController,
                      decoration: const InputDecoration(
                        hintText: '输入新分区名（留空则不新建）',
                        isDense: true,
                      ),
                      onChanged: (_) {
                        if (newNameController.text.trim().isNotEmpty) {
                          setDialog(() => tempExistingId = null);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('取消'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final newName = newNameController.text.trim();
                  if (newName.isNotEmpty) {
                    // 按名字匹配已有分区，没有就新建
                    final match = _storage.folders
                        .where((f) => f.name == newName)
                        .toList();
                    if (match.isNotEmpty) {
                      chosenFolderId = match.first.id;
                    } else {
                      final f = await _storage.addFolder(newName);
                      chosenFolderId = f.id;
                    }
                  } else if (tempExistingId == null) {
                    // 啥也没选 → 默认新建 "导入"
                    final match = _storage.folders
                        .where((f) => f.name == '导入')
                        .toList();
                    if (match.isNotEmpty) {
                      chosenFolderId = match.first.id;
                    } else {
                      final f = await _storage.addFolder('导入');
                      chosenFolderId = f.id;
                    }
                  } else if (tempExistingId == '__none__') {
                    chosenFolderId = null; // 无分区
                  } else {
                    chosenFolderId = tempExistingId;
                  }
                  confirmed = true;
                  Navigator.pop(ctx);
                },
                child: const Text('确定'),
              ),
            ],
          );
        },
      ),
    );
    if (!confirmed) return null; // 用户取消
    return chosenFolderId;
  }

  Widget _folderOpt({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primaryGreen.withOpacity(0.12) : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppTheme.primaryGreen : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.check_circle : Icons.radio_button_unchecked,
                color: selected ? AppTheme.primaryGreen : AppTheme.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  color: selected ? AppTheme.primaryGreen : AppTheme.textPrimary,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportWords() async {
    try {
      final content = await _storage.exportToText();
      final now = DateTime.now();
      final defaultName =
          'memory_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}.txt';
      final bytes = Uint8List.fromList(utf8.encode(content));

      // 弹出保存位置选择（传入 bytes 让 Android/iOS 能正确写入）
      final result = await FilePicker.platform.saveFile(
        dialogTitle: '选择导出位置',
        fileName: defaultName,
        type: FileType.custom,
        allowedExtensions: ['txt'],
        bytes: bytes,
      );

      if (result == null) return; // 用户取消

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已导出到：$result')),
      );
    } catch (e) {
      if (!mounted) return;
      // fallback：写入应用文档目录
      try {
        final content = await _storage.exportToText();
        final dir = await getApplicationDocumentsDirectory();
        final now = DateTime.now();
        final fallbackPath = '${dir.path}${Platform.pathSeparator}memory_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}.txt';
        await File(fallbackPath).writeAsString(content, encoding: utf8);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('已导出到应用目录：$fallbackPath'),
            duration: const Duration(seconds: 4),
          ),
        );
      } catch (e2) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导出失败：$e2')),
        );
      }
    }
  }

  Future<void> _importFromClipboard() async {
    final controller = TextEditingController();
    // 尝试读取剪贴板
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      if (data?.text != null && data!.text!.isNotEmpty) {
        controller.text = data.text!;
      }
    } catch (_) {}

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('粘贴导入'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF5E0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFF9500).withOpacity(0.3)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: Color(0xFFFF9500), size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '不建议在此处输入，误触后容易丢失，只建议粘贴',
                        style: TextStyle(
                          color: Color(0xFFB87700),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 12,
                decoration: const InputDecoration(
                  hintText: '格式：外语,中文\n每行一个词，例如：\ninattention,难以专注',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () async {
              final text = controller.text.trim();
              if (text.isEmpty) return;
              final folderId = await _askImportFolder();
              if (!mounted) return;

              final res =
                  await _storage.importFromText(text, folderId: folderId);
              if (!mounted) return;

              Navigator.pop(context);
              _showImportResult(res);
            },
            child: const Text('导入'),
          ),
        ],
      ),
    );
  }

  void _showSynonyms() {
    final groups = _storage.getSynonymGroups();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _SynonymsPage(groups: groups),
      ),
    );
  }
}

class _SynonymsPage extends StatelessWidget {  final List<List<dynamic>> groups; // 实际上是 List<List<Word>>

  const _SynonymsPage({required this.groups});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('同义近义词'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: groups.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.auto_awesome,
                      size: 56, color: AppTheme.lightGreen),
                  const SizedBox(height: 12),
                  const Text('暂无同义词组',
                      style: TextStyle(
                          color: AppTheme.textSecondary, fontSize: 14)),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: groups.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, idx) {
                final group = groups[idx];
                // 收集组内所有不同的中文释义
                final chineseList = group
                    .map((w) => (w as dynamic).chinese as String)
                    .toSet()
                    .toList();
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: AppTheme.primaryGreen.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.primaryGreen.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              chineseList.length == 1 ? chineseList.first : '近义',
                              style: const TextStyle(
                                color: AppTheme.darkGreen,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              chineseList.join(' / '),
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${group.length} 个词',
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...group.map((w) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const Icon(Icons.arrow_forward,
                                  size: 14, color: AppTheme.primaryGreen),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (w as dynamic).foreign,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      w.chinese,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (w.partOfSpeech != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppTheme.mintGreen.withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    w.partOfSpeech!,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.darkGreen,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
