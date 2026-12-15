class ItemCategory {
  const ItemCategory({required this.id, required this.name});

  final int id;
  final String name;

  factory ItemCategory.fromJson(Map<String, dynamic> json) => ItemCategory(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String,
  );
}
