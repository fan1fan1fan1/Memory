class Folder {
  final String id;
  final String name;
  final String? description;
  final int createdAt;

  Folder({
    required this.id,
    required this.name,
    this.description,
    int? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  Folder copyWith({
    String? id,
    String? name,
    String? description,
    int? createdAt,
  }) {
    return Folder(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'createdAt': createdAt,
      };

  factory Folder.fromJson(Map<String, dynamic> json) => Folder(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        createdAt: json['createdAt'] as int? ?? 0,
      );
}
