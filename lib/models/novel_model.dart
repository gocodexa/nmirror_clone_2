
class Novel {
  final String id;
  final String title;
  final String author;
  final String description;
  final String category;
  final String coverUrl;
  final List<NovelChapter> chapters;

  const Novel({
    required this.id,
    required this.title,
    required this.author,
    required this.description,
    required this.category,
    required this.coverUrl,
    required this.chapters,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'author': author,
      'description': description,
      'category': category,
      'coverUrl': coverUrl,
      'chapters': chapters.map((c) => c.toJson()).toList(),
    };
  }

  factory Novel.fromJson(Map<String, dynamic> json) {
    return Novel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      author: json['author'] ?? '',
      description: json['description'] ?? '',
      category: json['category'] ?? '',
      coverUrl: json['coverUrl'] ?? '',
      chapters: (json['chapters'] as List? ?? [])
          .map(
            (chapter) => NovelChapter.fromJson(
          Map<String, dynamic>.from(chapter),
        ),
      )
          .toList(),
    );
  }
}

class NovelChapter {
  final String id;
  final String title;
  final String content;

  const NovelChapter({
    required this.id,
    required this.title,
    required this.content,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
    };
  }

  factory NovelChapter.fromJson(Map<String, dynamic> json) {
    return NovelChapter(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      content: json['content'] ?? '',
    );
  }
}
