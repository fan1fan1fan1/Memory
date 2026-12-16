import 'package:flutter/material.dart';

class Word {
  static const Object _unset = Object();

  final String id;
  final String foreign; // 外语
  final String chinese; // 中文
  final String? partOfSpeech; // 词性 v. n. adj. adv. 等
  final String? folderId; // 所属文件夹
  final int status; // 0=普通 1=待背 2=完成
  final int createdAt;
  final int? colorFlag; // 1-6 对应预设颜色, null=无标记
  final int? deletedAt; // 删除时间（回收站），null=未删除

  Word({
    required this.id,
    required this.foreign,
    required this.chinese,
    this.partOfSpeech,
    this.folderId,
    this.status = 0,
    int? createdAt,
    this.colorFlag,
    this.deletedAt,
  }) : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  bool get isDeleted => deletedAt != null;

  Word copyWith({
    String? id,
    String? foreign,
    String? chinese,
    Object? partOfSpeech = _unset,
    Object? folderId = _unset,
    int? status,
    int? createdAt,
    Object? colorFlag = _unset,
    Object? deletedAt = _unset,
  }) {
    return Word(
      id: id ?? this.id,
      foreign: foreign ?? this.foreign,
      chinese: chinese ?? this.chinese,
      partOfSpeech: identical(partOfSpeech, _unset)
          ? this.partOfSpeech
          : partOfSpeech as String?,
      folderId: identical(folderId, _unset) ? this.folderId : folderId as String?,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      colorFlag:
          identical(colorFlag, _unset) ? this.colorFlag : colorFlag as int?,
      deletedAt: identical(deletedAt, _unset) ? this.deletedAt : deletedAt as int?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'foreign': foreign,
        'chinese': chinese,
        'partOfSpeech': partOfSpeech,
        'folderId': folderId,
        'status': status,
        'createdAt': createdAt,
        'colorFlag': colorFlag,
        'deletedAt': deletedAt,
      };

  factory Word.fromJson(Map<String, dynamic> json) => Word(
        id: json['id'] as String,
        foreign: json['foreign'] as String,
        chinese: json['chinese'] as String,
        partOfSpeech: json['partOfSpeech'] as String?,
        folderId: json['folderId'] as String?,
        status: json['status'] as int? ?? 0,
        createdAt: json['createdAt'] as int? ?? 0,
        colorFlag: json['colorFlag'] as int?,
        deletedAt: json['deletedAt'] as int?,
      );

  // 预设标记颜色（colorFlag 1-6）
  static const List<int> presetColors = [
    0xFFFFEBEE, // 红
    0xFFFFF3E0, // 橙
    0xFFFFFDE7, // 黄
    0xFFE8F5E9, // 绿
    0xFFE3F2FD, // 蓝
    0xFFF3E5F5, // 紫
  ];

  Color? get flagColor {
    if (colorFlag == null || colorFlag == 0) return null;
    final idx = colorFlag! - 1;
    if (idx < 0 || idx >= presetColors.length) return null;
    return Color(presetColors[idx]);
  }
}
