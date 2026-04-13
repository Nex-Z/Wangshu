class Article {
  const Article({
    required this.id,
    required this.feedId,
    required this.sourceTitle,
    required this.sourceUrl,
    required this.title,
    required this.content,
    required this.summary,
    required this.url,
    required this.createdAt,
    this.publishedAt,
  });

  final int id;
  final int feedId;
  final String sourceTitle;
  final String sourceUrl;
  final String title;
  final String content;
  final String summary;
  final String url;
  final DateTime? publishedAt;
  final DateTime createdAt;

  factory Article.fromJson(Map<String, dynamic> json) {
    return Article(
      id: json['id'] as int,
      feedId: json['feed_id'] as int,
      sourceTitle: json['source_title'] as String? ?? '',
      sourceUrl: json['source_url'] as String? ?? '',
      title: json['title'] as String? ?? '无标题',
      content: json['content'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      url: json['url'] as String? ?? '',
      publishedAt: DateTime.tryParse(json['published_at'] as String? ?? ''),
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
