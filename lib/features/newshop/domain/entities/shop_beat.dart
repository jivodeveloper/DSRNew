class ShopBeat {
  const ShopBeat({required this.id, required this.name});

  final int id;
  final String name;

  factory ShopBeat.fromJson(Map<String, dynamic> json) => ShopBeat(
    id: (json['beatId'] as num).toInt(),
    name: json['beatName'] as String,
  );
}
