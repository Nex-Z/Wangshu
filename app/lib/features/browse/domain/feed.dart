class Feed {
  const Feed({
    required this.id,
    required this.url,
    required this.title,
    required this.description,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String url;
  final String title;
  final String description;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Feed.fromJson(Map<String, dynamic> json) {
    return Feed(
      id: json['id'] as int,
      url: json['url'] as String? ?? '',
      title: json['title'] as String? ?? '未命名订阅源',
      description: json['description'] as String? ?? '',
      sortOrder: json['sort_order'] as int? ?? 0,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
