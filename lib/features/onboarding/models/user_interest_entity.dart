import '../../posts/models/category_entity.dart';

class UserInterestEntity {
  final int id;
  final int userId;
  final CategoryEntity category;

  UserInterestEntity({required this.id, required this.userId, required this.category});

  factory UserInterestEntity.fromJson(Map<String, dynamic> json) {
    final idRaw = json['id'];
    final id = int.tryParse(idRaw.toString()) ?? (idRaw is int ? idRaw : 0);

    final user = json['user'];
    final userIdRaw = (user is Map) ? (user['id'] ?? user['userId']) : json['userId'] ?? json['user_id'];
    final userId = int.tryParse(userIdRaw.toString()) ?? (userIdRaw is int ? userIdRaw : 0);

    final catMap = (json['category'] is Map) ? Map<String, dynamic>.from(json['category']) : (json['category']);

    final category = CategoryEntity.fromJson(Map<String, dynamic>.from(catMap));

    return UserInterestEntity(id: id, userId: userId, category: category);
  }

  Map<String, dynamic> toJson() => {'id': id, 'userId': userId, 'category': category.toJson()};
}
