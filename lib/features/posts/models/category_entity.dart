class CategoryEntity {
  final int id;
  final String name;
  final String? icon;

  CategoryEntity({required this.id, required this.name, this.icon});

  factory CategoryEntity.fromJson(Map<String, dynamic> json) {
    final idRaw = json['id'];
    final id = int.tryParse(idRaw.toString()) ?? (idRaw is int ? idRaw : 0);
    final name = json['name']?.toString() ?? '';
    final icon = json['icon']?.toString();
    return CategoryEntity(id: id, name: name, icon: icon);
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'icon': icon};
}
