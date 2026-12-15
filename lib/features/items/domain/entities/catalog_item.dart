class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.name,
    this.code,
    this.groupName,
    this.unitName,
    this.price,
    this.mrp,
  });

  final int id;
  final String name;
  final String? code;
  final String? groupName;
  final String? unitName;
  final String? price;
  final String? mrp;

  factory CatalogItem.fromJson(Map<String, dynamic> json) => CatalogItem(
    id: (json['id'] as num).toInt(),
    name: (json['itemName'] ?? json['name'] ?? json['label']) as String,
    code: json['itemCode'] as String?,
    groupName: json['itemGroupName'] as String?,
    unitName: (json['unitName'] ?? json['unit']) as String?,
    price: json['price'] as String?,
    mrp: json['MRP'] as String?,
  );
}

class CatalogPage {
  const CatalogPage({
    required this.count,
    required this.items,
    required this.hasNext,
  });

  final int count;
  final List<CatalogItem> items;
  final bool hasNext;

  factory CatalogPage.fromJson(Map<String, dynamic> json) => CatalogPage(
    count: (json['count'] as num).toInt(),
    items: List.unmodifiable(
      (json['results'] as List).map(
        (item) => CatalogItem.fromJson(item as Map<String, dynamic>),
      ),
    ),
    hasNext: json['next'] != null,
  );
}
