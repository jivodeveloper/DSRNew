import 'package:dio/dio.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/domain/entities/item_category.dart';

class ItemsRemoteDatasource {
  const ItemsRemoteDatasource(
    this._dio, {
    this.promoterSales = false,
    this.primaryStock = false,
  });

  final Dio _dio;
  final bool promoterSales;
  final bool primaryStock;

  Future<List<ItemCategory>> getCategories() async {
    if (!promoterSales && !primaryStock) {
      final response = await _dio.get<List<dynamic>>('items/types/');
      final data = response.data;
      if (data == null) {
        throw const FormatException('Categories response is empty.');
      }
      return List.unmodifiable(
        data.map((item) => ItemCategory.fromJson(item as Map<String, dynamic>)),
      );
    }
    final categories = <int, ItemCategory>{};
    var page = 1;
    while (true) {
      final response = await _dio.get<Map<String, dynamic>>(
        promoterSales
            ? 'sales/user/promoter/categories/'
            : 'distributor/user/primary-categories/',
        queryParameters: primaryStock && page == 1 ? null : {'page': page},
      );
      final data = response.data;
      final results = data?['results'];
      if (results is! List) {
        throw const FormatException('Categories response is invalid.');
      }
      final previousCount = categories.length;
      for (final item in results) {
        final category = ItemCategory.fromJson(item as Map<String, dynamic>);
        categories[category.id] = category;
      }
      if (data?['next'] == null) break;
      if (categories.length == previousCount) {
        throw const FormatException('Category pagination did not advance.');
      }
      // Keep using the configured API host; the server's next URL may be local.
      page++;
    }
    return List.unmodifiable(categories.values);
  }

  Future<CatalogPage> getItems({int? categoryId, int page = 1}) async {
    if ((promoterSales || primaryStock) && categoryId == null) {
      throw ArgumentError.notNull('categoryId');
    }
    final response = await _dio.get<Map<String, dynamic>>(
      promoterSales
          ? 'sales/user/promoter/items/'
          : primaryStock
          ? 'distributor/user/primary-items/'
          : 'items/',
      queryParameters: {
        if (promoterSales || primaryStock) 'categoryId': categoryId,
        if (!promoterSales && !primaryStock) ...{
          'itemType': ?categoryId,
          'status': true,
        },
        if (!primaryStock) ...{'page': page, 'page_size': 15},
      },
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('Items response is empty.');
    }
    return CatalogPage.fromJson(data);
  }
}
