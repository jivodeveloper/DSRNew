import 'package:dio/dio.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/domain/entities/item_category.dart';

class ItemsRemoteDatasource {
  const ItemsRemoteDatasource(this._dio, {this.promoterSales = false});

  final Dio _dio;
  final bool promoterSales;

  Future<List<ItemCategory>> getCategories() async {
    if (!promoterSales) {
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
        'sales/user/promoter/categories/',
        queryParameters: {'page': page},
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
    if (promoterSales && categoryId == null) {
      throw ArgumentError.notNull('categoryId');
    }
    final response = await _dio.get<Map<String, dynamic>>(
      promoterSales ? 'sales/user/promoter/items/' : 'items/',
      queryParameters: {
        if (promoterSales) 'categoryId': categoryId,
        if (!promoterSales) ...{'itemType': ?categoryId, 'status': true},
        'page': page,
        'page_size': 15,
      },
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('Items response is empty.');
    }
    return CatalogPage.fromJson(data);
  }
}
