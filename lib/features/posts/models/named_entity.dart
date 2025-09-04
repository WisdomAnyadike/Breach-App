class NamedEntity {
  final int id;
  final String name;

  NamedEntity({required this.id, required this.name});

  factory NamedEntity.fromJson(Map<String, dynamic> json) {
    final idRaw = json['id'];
    final id = int.tryParse(idRaw.toString()) ?? (idRaw is int ? idRaw : 0);
    final name = json['name']?.toString() ?? '';
    return NamedEntity(id: id, name: name);
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}
