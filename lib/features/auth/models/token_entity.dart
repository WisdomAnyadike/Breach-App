class TokenEntity {
  final String token;
  final int userId;

  TokenEntity({required this.token, required this.userId});

  factory TokenEntity.fromJson(Map<String, dynamic> json) {
    final token = json['token']?.toString();
    final userIdRaw = json['userId'] ?? json['user_id'] ?? json['user']['id'];

    if (token == null || userIdRaw == null) {
      throw FormatException('Invalid TokenEntity JSON: missing token or userId');
    }

    final userId = int.tryParse(userIdRaw.toString()) ?? (userIdRaw is int ? userIdRaw : 0);

    return TokenEntity(token: token, userId: userId);
  }

  Map<String, dynamic> toJson() => {'token': token, 'userId': userId};
}
