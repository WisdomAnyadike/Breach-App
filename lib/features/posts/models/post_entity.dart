import 'named_entity.dart';
import 'category_entity.dart';

class PostEntity {
  final String? slug;
  final int id;
  final String title;
  final String content;
  final String? imageUrl;
  final NamedEntity author;
  final CategoryEntity? category;
  final NamedEntity? series;
  final DateTime createdAt;

  PostEntity({
    this.slug,
    required this.id,
    required this.title,
    required this.content,
    this.imageUrl,
    required this.author,
    this.category,
    this.series,
    required this.createdAt,
  });

  factory PostEntity.fromJson(Map<String, dynamic> json) {
    final slug = json['slug']?.toString();
    final idRaw = json['id'];
    final id = int.tryParse(idRaw.toString()) ?? (idRaw is int ? idRaw : 0);
    final title = json['title']?.toString() ?? '';
    final content =
        json['content']?.toString() ?? (json['body']?.toString() ?? '');
    final imageUrl = json['imageUrl'] ??
        json['image'] ??
        json['image_url'] ??
        json['imageUrl'];
    final authorMap = (json['author'] is Map)
        ? Map<String, dynamic>.from(json['author'])
        : null;
    final author = authorMap != null
        ? NamedEntity.fromJson(authorMap)
        : NamedEntity(id: 0, name: 'Unknown');

    final catMap = (json['category'] is Map)
        ? Map<String, dynamic>.from(json['category'])
        : null;
    final category = catMap != null ? CategoryEntity.fromJson(catMap) : null;

    final seriesMap = (json['series'] is Map)
        ? Map<String, dynamic>.from(json['series'])
        : null;
    final series = seriesMap != null ? NamedEntity.fromJson(seriesMap) : null;

    final createdAtStr = json['createdAt'] ?? json['created_at'] ?? '';
    DateTime parsedCreatedAt;
    try {
      parsedCreatedAt = DateTime.parse(createdAtStr.toString());
    } catch (_) {
      parsedCreatedAt = DateTime.now();
    }

    return PostEntity(
      id: id,
      title: title,
      content: content,
      imageUrl: imageUrl?.toString(),
      author: author,
      slug: slug,
      category: category,
      series: series,
      createdAt: parsedCreatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'slug': slug,
        'content': content,
        'imageUrl': imageUrl,
        'author': author.toJson(),
        'category': category?.toJson(),
        'series': series?.toJson(),
        'createdAt': createdAt.toIso8601String(),
      };
}
