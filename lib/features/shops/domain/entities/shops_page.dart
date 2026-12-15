import 'package:jivodsr/features/shops/domain/entities/shop.dart';

class ShopPage {
  const ShopPage({
    required this.count,
    required this.results,
    this.next,
    this.previous,
  });

  final int count;
  final List<Shop> results;
  final String? next;
  final String? previous;

  bool get hasNextPage => next != null;

  factory ShopPage.fromJson(Map<String, dynamic> json) {
    return ShopPage(
      count: (json['count'] as num).toInt(),
      next: json['next'] as String?,
      previous: json['previous'] as String?,
      results: List<Shop>.unmodifiable(
        (json['results'] as List).map(
          (item) => Shop.fromJson(item as Map<String, dynamic>),
        ),
      ),
    );
  }
}
