class Shop {
  const Shop({
    required this.retailerId,
    required this.retailerName,
    required this.visitedThisMonth,
    this.address,
    this.latitude,
    this.longitude,
    this.mobileNo,
    this.typeId,
    this.typeName,
    this.lastVisitAt,
  });

  final int retailerId;
  final String retailerName;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? mobileNo;
  final int? typeId;
  final String? typeName;
  final bool visitedThisMonth;
  final DateTime? lastVisitAt;

  factory Shop.fromJson(Map<String, dynamic> json) {
    return Shop(
      retailerId: (json['retailerId'] as num).toInt(),
      retailerName: json['retailerName'] as String,
      address: json['address'] as String?,
      latitude: double.tryParse('${json['latitude']}'),
      longitude: double.tryParse('${json['longitude']}'),
      mobileNo: json['mobileNo'] as String?,
      typeId: (json['typeId'] as num?)?.toInt(),
      typeName: json['typeName'] as String?,
      visitedThisMonth: json['visitedThisMonth'] as bool,
      lastVisitAt: json['lastVisitAt'] == null
          ? null
          : DateTime.parse(json['lastVisitAt'] as String),
    );
  }
}
