class SalesReportItem {
  const SalesReportItem({
    required this.itemId,
    required this.name,
    required this.qty,
    required this.stock,
  });

  final int itemId;
  final String name;
  final num qty;
  final num stock;

  factory SalesReportItem.fromJson(Map<String, dynamic> json) =>
      SalesReportItem(
        itemId: (json['itemId'] as num).toInt(),
        name: json['name'] as String,
        qty: json['qty'] as num,
        stock: json['stock'] as num,
      );
}

class SalesReportEntry {
  const SalesReportEntry({
    required this.id,
    required this.date,
    required this.submittedAt,
    required this.retailerId,
    required this.retailerName,
    required this.saleStatus,
    required this.active,
    required this.items,
  });

  final int id;
  final DateTime date;
  final DateTime submittedAt;
  final int retailerId;
  final String retailerName;
  final String saleStatus;
  final bool active;
  final List<SalesReportItem> items;

  factory SalesReportEntry.fromJson(Map<String, dynamic> json) =>
      SalesReportEntry(
        id: (json['id'] as num).toInt(),
        date: DateTime.parse(json['date'] as String),
        submittedAt: DateTime.parse(json['submittedAt'] as String).toLocal(),
        retailerId: (json['retailerId'] as num).toInt(),
        retailerName: json['retailerName'] as String,
        saleStatus: json['saleStatus'] as String,
        active: json['active'] as bool,
        items: List.unmodifiable(
          (json['items'] as List).map(
            (item) => SalesReportItem.fromJson(item as Map<String, dynamic>),
          ),
        ),
      );
}

class SalesReportPage {
  const SalesReportPage({
    required this.count,
    required this.entries,
    required this.hasNext,
    required this.hasPrevious,
  });

  final int count;
  final List<SalesReportEntry> entries;
  final bool hasNext;
  final bool hasPrevious;

  factory SalesReportPage.fromJson(Map<String, dynamic> json) =>
      SalesReportPage(
        count: (json['count'] as num).toInt(),
        entries: List.unmodifiable(
          (json['results'] as List).map(
            (entry) => SalesReportEntry.fromJson(entry as Map<String, dynamic>),
          ),
        ),
        hasNext: json['next'] != null,
        hasPrevious: json['previous'] != null,
      );
}
