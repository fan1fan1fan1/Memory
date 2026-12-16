import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../models/word.dart';
import '../models/folder.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  final _uuid = const Uuid();

  // 数据
  List<Word> _words = [];
  List<Folder> _folders = [];
  bool _initialized = false;

  // 只返回未删除的单词
  List<Word> get words =>
      List.unmodifiable(_words.where((w) => !w.isDeleted).toList());
  List<Folder> get folders => List.unmodifiable(_folders);

  // ========== 设置项 ==========
  int _sortMode = 0;
  int get sortMode => _sortMode;

  Future<void> setSortMode(int mode) async {
    _sortMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sort_mode', mode);
  }

  Future<void> init() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();
    _sortMode = prefs.getInt('sort_mode') ?? 0;

    // 1. 常规读取
    final wordsJson = prefs.getString('words');
    final foldersJson = prefs.getString('folders');

    if (wordsJson != null && wordsJson.isNotEmpty) {
      try {
        final List<dynamic> list = jsonDecode(wordsJson);
        _words = list.map((e) => Word.fromJson(e as Map<String, dynamic>)).toList();
      } catch (_) {}
    }
    if (foldersJson != null && foldersJson.isNotEmpty) {
      try {
        final List<dynamic> list = jsonDecode(foldersJson);
        _folders =
            list.map((e) => Folder.fromJson(e as Map<String, dynamic>)).toList();
      } catch (_) {}
    }

    // 2. 暴力搜索：遍历 SharedPreferences 所有 key，尝试每个都解析
    if (_words.isEmpty && _folders.isEmpty) {
      await _bruteForceSearchPrefs(prefs);
    }

    // 3. 暴力搜索：尝试所有可能的旧版文件
    if (_words.isEmpty && _folders.isEmpty) {
      await _tryMigrateFromOldFiles();
      if (_words.isNotEmpty || _folders.isNotEmpty) {
        await _save();
      }
    }

    // 4. 清理回收站里超过 7 天的单词
    _purgeExpiredTrashInternal();

    // 5. 把找到的所有数据 dump 到下载目录（方便救援）
    await _dumpToPublicDownload();

    _initialized = true;
  }

  void _purgeExpiredTrashInternal() {
    final now = DateTime.now().millisecondsSinceEpoch;
    const sevenDays = 7 * 24 * 60 * 60 * 1000;
    final before = _words.length;
    _words.removeWhere(
      (w) => w.deletedAt != null && now - w.deletedAt! >= sevenDays,
    );
    if (_words.length != before) {
      // 异步保存，不阻塞启动
      _save();
    }
  }

  // 暴力搜索 SharedPreferences 的所有 key
  Future<void> _bruteForceSearchPrefs(SharedPreferences prefs) async {
    try {
      // Flutter SharedPreferences 没有直接 getAll 方法，
      // 但我们可以尝试常见的 key 名：
      final possibleKeys = [
        'words', 'folders', 'word_list', 'folder_list',
        'data', 'memory_data', 'app_data', 'storage',
        'Word', 'Folder', 'WORDS', 'FOLDERS',
        'words_v1', 'folders_v1', 'words_v2', 'folders_v2',
        'wordsJson', 'foldersJson',
        'memory_words', 'memory_folders',
      ];

      for (final key in possibleKeys) {
        if (_words.isNotEmpty && _folders.isNotEmpty) break;
        final raw = prefs.getString(key);
        if (raw == null || raw.isEmpty) continue;
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List && decoded.isNotEmpty) {
            final first = decoded[0];
            if (first is Map<String, dynamic>) {
              if (first.containsKey('foreign') && _words.isEmpty) {
                _words = decoded
                    .map((e) => Word.fromJson(e as Map<String, dynamic>))
                    .toList();
              } else if (first.containsKey('name') &&
                  !first.containsKey('foreign') &&
                  _folders.isEmpty) {
                _folders = decoded
                    .map((e) => Folder.fromJson(e as Map<String, dynamic>))
                    .toList();
              }
            }
          } else if (decoded is Map) {
            final map = decoded as Map<String, dynamic>;
            if (map['words'] != null && _words.isEmpty) {
              final List<dynamic> list = map['words'] as List;
              _words = list
                  .map((e) => Word.fromJson(e as Map<String, dynamic>))
                  .toList();
            }
            if (map['folders'] != null && _folders.isEmpty) {
              final List<dynamic> list = map['folders'] as List;
              _folders = list
                  .map((e) => Folder.fromJson(e as Map<String, dynamic>))
                  .toList();
            }
          }
        } catch (_) {}
      }
    } catch (_) {}
  }

  // 把当前内存数据 dump 到公共下载目录（用户可直接看到的救援副本）
  Future<void> _dumpToPublicDownload() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final now = DateTime.now();
      final timestamp = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour}${now.minute}${now.second}';

      // dump 1: JSON 格式完整备份
      final backupFile = File('${dir.path}${Platform.pathSeparator}backup_$timestamp.json');
      await backupFile.writeAsString(
        jsonEncode({
          'words': _words.map((e) => e.toJson()).toList(),
          'folders': _folders.map((e) => e.toJson()).toList(),
          '_comment': '自动救援备份，APP 启动时生成',
          '_timestamp': now.toIso8601String(),
        }),
        encoding: utf8,
      );

      // dump 2: 文本格式（纯英文,中文，方便人工查看）
      if (_words.isNotEmpty) {
        final textBackup =
            File('${dir.path}${Platform.pathSeparator}backup_$timestamp.txt');
        final buffer = StringBuffer();
        for (final w in _words) {
          buffer.writeln('${w.foreign},${w.chinese}');
        }
        await textBackup.writeAsString(buffer.toString(), encoding: utf8);
      }
    } catch (_) {}
  }

  // 兼容旧版本：从可能的文件存储位置读取 JSON
  Future<void> _tryMigrateFromOldFiles() async {
    try {
      final dir = await getApplicationDocumentsDirectory();

      // 尝试几个可能的旧文件名
      final candidates = [
        'words.json',
        'folders.json',
        'memory.json',
        'data.json',
      ];

      for (final filename in candidates) {
        final file = File('${dir.path}${Platform.pathSeparator}$filename');
        if (await file.exists()) {
          try {
            final content = await file.readAsString(encoding: utf8);
            final decoded = jsonDecode(content);

            // 可能是数组，也可能是 {"words": [...], "folders": [...]}
            if (decoded is List) {
              // 判断是 Word 还是 Folder 的数组
              if (decoded.isNotEmpty &&
                  decoded[0] is Map<String, dynamic> &&
                  decoded[0].containsKey('foreign')) {
                _words = decoded
                    .map((e) => Word.fromJson(e as Map<String, dynamic>))
                    .toList();
              } else if (decoded.isNotEmpty &&
                  decoded[0] is Map<String, dynamic> &&
                  decoded[0].containsKey('name') &&
                  !decoded[0].containsKey('foreign')) {
                _folders = decoded
                    .map((e) => Folder.fromJson(e as Map<String, dynamic>))
                    .toList();
              }
            } else if (decoded is Map) {
              final map = decoded as Map<String, dynamic>;
              if (map['words'] != null) {
                final List<dynamic> list = map['words'] as List;
                _words = list
                    .map((e) => Word.fromJson(e as Map<String, dynamic>))
                    .toList();
              }
              if (map['folders'] != null) {
                final List<dynamic> list = map['folders'] as List;
                _folders = list
                    .map((e) => Folder.fromJson(e as Map<String, dynamic>))
                    .toList();
              }
            }

            // 如果只找到了 words.json 或 folders.json 之一，继续找另一个
            if (_words.isNotEmpty && _folders.isNotEmpty) break;
          } catch (_) {
            // 这个文件格式不对，跳过
          }
        }
      }

      // 还要尝试子目录
      final subdirs = ['data', 'storage', '.memory'];
      for (final sub in subdirs) {
        if (_words.isNotEmpty && _folders.isNotEmpty) break;
        for (final filename in ['words.json', 'folders.json', 'data.json']) {
          final file =
              File('${dir.path}${Platform.pathSeparator}$sub${Platform.pathSeparator}$filename');
          if (await file.exists()) {
            try {
              final content = await file.readAsString(encoding: utf8);
              final decoded = jsonDecode(content);
              if (decoded is Map) {
                final map = decoded as Map<String, dynamic>;
                if (map['words'] != null && _words.isEmpty) {
                  final List<dynamic> list = map['words'] as List;
                  _words = list
                      .map((e) => Word.fromJson(e as Map<String, dynamic>))
                      .toList();
                }
                if (map['folders'] != null && _folders.isEmpty) {
                  final List<dynamic> list = map['folders'] as List;
                  _folders = list
                      .map((e) => Folder.fromJson(e as Map<String, dynamic>))
                      .toList();
                }
              }
            } catch (_) {}
          }
        }
      }
    } catch (_) {
      // 迁移失败不影响正常启动
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'words', jsonEncode(_words.map((e) => e.toJson()).toList()));
    await prefs.setString(
        'folders', jsonEncode(_folders.map((e) => e.toJson()).toList()));
  }

  // ========== Folder ==========
  Future<Folder> addFolder(String name, {String? description}) async {
    final folder = Folder(
      id: _uuid.v4(),
      name: name,
      description: description,
    );
    _folders.add(folder);
    await _save();
    return folder;
  }

  Future<void> updateFolder(String folderId, {String? name, String? description}) async {
    final idx = _folders.indexWhere((f) => f.id == folderId);
    if (idx != -1) {
      _folders[idx] = _folders[idx].copyWith(name: name, description: description);
      await _save();
    }
  }

  Future<void> deleteFolder(String folderId) async {
    _folders.removeWhere((f) => f.id == folderId);
    // 把该文件夹的单词移到无分区
    _words = _words.map((w) {
      if (w.folderId == folderId) return w.copyWith(folderId: null);
      return w;
    }).toList();
    await _save();
  }

  Folder? getFolderById(String id) {
    try {
      return _folders.firstWhere((f) => f.id == id);
    } catch (e) {
      return null;
    }
  }

  // ========== Word ==========
  Future<Word> addWord(
    String foreign,
    String chinese, {
    String? partOfSpeech,
    String? folderId,
  }) async {
    final word = Word(
      id: _uuid.v4(),
      foreign: foreign.trim(),
      chinese: chinese.trim(),
      partOfSpeech: partOfSpeech?.trim(),
      folderId: folderId,
      status: 0,
    );
    _words.add(word);
    await _save();
    return word;
  }

  Future<void> updateWord(Word word) async {
    final idx = _words.indexWhere((w) => w.id == word.id);
    if (idx != -1) {
      _words[idx] = word;
      await _save();
    }
  }

  /// 存在则替换，不存在则插入（用于撤回操作）
  Future<void> upsertWord(Word word) async {
    final idx = _words.indexWhere((w) => w.id == word.id);
    if (idx != -1) {
      _words[idx] = word;
    } else {
      _words.add(word);
    }
    await _save();
  }

  /// 删除 = 移入回收站（7 天后自动彻底删除）
  Future<void> deleteWord(String wordId) async {
    final idx = _words.indexWhere((w) => w.id == wordId);
    if (idx != -1) {
      _words[idx] = _words[idx].copyWith(
        deletedAt: DateTime.now().millisecondsSinceEpoch,
      );
      await _save();
    }
  }

  // ========== 回收站 ==========
  List<Word> getDeletedWords() {
    final list = _words.where((w) => w.isDeleted).toList();
    list.sort((a, b) => (b.deletedAt ?? 0).compareTo(a.deletedAt ?? 0));
    return list;
  }

  int get trashCount => _words.where((w) => w.isDeleted).length;

  Future<void> restoreWord(String wordId) async {
    final idx = _words.indexWhere((w) => w.id == wordId);
    if (idx != -1) {
      _words[idx] = _words[idx].copyWith(deletedAt: null);
      await _save();
    }
  }

  Future<void> permanentlyDeleteWord(String wordId) async {
    _words.removeWhere((w) => w.id == wordId);
    await _save();
  }

  Future<void> emptyTrash() async {
    _words.removeWhere((w) => w.isDeleted);
    await _save();
  }

  Future<void> setWordStatus(String wordId, int status) async {
    final idx = _words.indexWhere((w) => w.id == wordId);
    if (idx != -1) {
      _words[idx] = _words[idx].copyWith(status: status);
      await _save();
    }
  }

  // ========== Query ==========
  List<Word> getActiveWords({String? folderId}) {
    // 不包含已完成的、已删除的
    return _words.where((w) {
      if (w.isDeleted) return false;
      if (w.status == 2) return false;
      if (folderId != null && w.folderId != folderId) return false;
      return true;
    }).toList();
  }

  List<Word> getPendingWords() {
    return _words.where((w) => !w.isDeleted && w.status == 1).toList();
  }

  List<Word> getCompletedWords() {
    return _words.where((w) => !w.isDeleted && w.status == 2).toList();
  }

  List<Word> getWordsByFolder(String? folderId) {
    if (folderId == null) {
      return _words.where((w) => !w.isDeleted && w.folderId == null).toList();
    }
    return _words.where((w) => !w.isDeleted && w.folderId == folderId).toList();
  }

  // ========== 导入导出 ==========
  /// 导入文本，格式：外语,中文
  /// [folderId] 可为 null（表示无分区），也可以是已有分区的 id
  Future<Map<String, dynamic>> importFromText(String text,
      {String? folderId}) async {
    final lines = text
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    int added = 0;
    int updated = 0;
    int skipped = 0;
    final List<String> skippedLines = [];

    for (final line in lines) {
      // 用逗号分隔：外语,中文（同时支持英文逗号和中文逗号）
      int commaIndex = line.indexOf(',');
      if (commaIndex == -1) {
        commaIndex = line.indexOf('，'); // 中文逗号
      }
      if (commaIndex == -1) {
        skipped++;
        skippedLines.add(line);
        continue;
      }

      final foreign = line.substring(0, commaIndex).trim();
      final chinese = line.substring(commaIndex + 1).trim();

      if (foreign.isEmpty || chinese.isEmpty) {
        skipped++;
        skippedLines.add(line);
        continue;
      }

      // 找同 foreign 的已有单词（忽略大小写）
      final idx = _words.indexWhere((w) =>
          w.foreign.toLowerCase() == foreign.toLowerCase());

      if (idx != -1) {
        final existing = _words[idx];

        // 情况1：活跃且有有效分区 → 真正的重复 → 跳过
        final hasValidFolder = existing.folderId != null &&
            _folders.any((f) => f.id == existing.folderId);
        if (!existing.isDeleted && existing.status != 2 && hasValidFolder) {
          skipped++;
          skippedLines.add(line);
          continue;
        }

        // 情况2：已存在但不活跃/无分区/分区已删除 → "重新归位"，更新它
        _words[idx] = existing.copyWith(
          foreign: foreign,
          chinese: chinese,
          folderId: folderId, // 直接用传入的 folderId
          status: 0, // 重置为普通（不是待背区！）
          deletedAt: null, // 从回收站恢复
        );
        updated++;
        continue;
      }

      // 全新单词
      await addWord(foreign, chinese, folderId: folderId);
      added++;
    }

    await _save();

    return {
      'added': added,
      'updated': updated,
      'skipped': skipped,
      'skippedLines': skippedLines,
    };
  }

  Future<String> exportToText({List<Word>? words}) async {
    final list = words ?? this.words;
    final buffer = StringBuffer();
    for (final w in list) {
      buffer.writeln('${w.foreign},${w.chinese}');
    }
    return buffer.toString();
  }

  Future<String> getExportFilePath() async {
    final dir = await getApplicationDocumentsDirectory();
    final now = DateTime.now();
    final filename =
        'memory_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour}${now.minute}.txt';
    return '${dir.path}${Platform.pathSeparator}$filename';
  }

  Future<void> saveExportToFile(String content, String path) async {
    final file = File(path);
    await file.writeAsString(content, encoding: utf8);
  }

  // ========== 同义词/近义词分组 ==========

  // 计算两个中文字符串的相似度（0~1）
  double _similarity(String a, String b) {
    final s1 = a.replaceAll(RegExp(r'[\s，。、；：！？,\.!?;:"\(\)（）]'), '');
    final s2 = b.replaceAll(RegExp(r'[\s，。、；：！？,\.!?;:"\(\)（）]'), '');
    if (s1.isEmpty || s2.isEmpty) return 0;
    if (s1 == s2) return 1.0;
    // 包含关系：一个完全包含另一个
    if (s1.contains(s2) || s2.contains(s1)) {
      final shorter = s1.length < s2.length ? s1.length : s2.length;
      final longer = s1.length > s2.length ? s1.length : s2.length;
      return shorter / longer;
    }
    // 字符级 Jaccard 相似度
    final set1 = s1.split('').toSet();
    final set2 = s2.split('').toSet();
    final intersection = set1.intersection(set2).length;
    final union = set1.union(set2).length;
    return union == 0 ? 0 : intersection / union;
  }

  List<List<Word>> getSynonymGroups({double threshold = 0.5}) {
    final live = _words.where((w) => !w.isDeleted).toList();
    if (live.isEmpty) return [];

    // 并查集处理传递性：A~B, B~C => A,B,C 同组
    final parent = List<int>.generate(live.length, (i) => i);
    int find(int x) {
      while (parent[x] != x) {
        parent[x] = parent[parent[x]];
        x = parent[x];
      }
      return x;
    }

    void union(int x, int y) {
      final rx = find(x);
      final ry = find(y);
      if (rx != ry) parent[rx] = ry;
    }

    // 两两比较，相似度超过阈值则合并
    for (int i = 0; i < live.length; i++) {
      for (int j = i + 1; j < live.length; j++) {
        if (_similarity(live[i].chinese, live[j].chinese) >= threshold) {
          union(i, j);
        }
      }
    }

    // 按根节点分组
    final Map<int, List<Word>> groups = {};
    for (int i = 0; i < live.length; i++) {
      final root = find(i);
      groups.putIfAbsent(root, () => []).add(live[i]);
    }

    // 只保留有多个词的组
    return groups.values.where((list) => list.length > 1).toList();
  }

  // 找和给定单词中文相近的其他单词
  List<Word> findSynonyms(String chinese, {double threshold = 0.5}) {
    return _words
        .where((w) =>
            !w.isDeleted && _similarity(w.chinese, chinese) >= threshold)
        .toList();
  }
}
