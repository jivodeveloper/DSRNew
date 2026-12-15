import 'package:dio/dio.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/domain/entities/item_category.dart';

class ItemsRemoteDatasource {
  const ItemsRemoteDatasource(this._dio);

  final Dio _dio;

  Future<List<ItemCategory>> getCategories() async {
    final categories = <int, ItemCategory>{};
    var page = 1;
    while (true) {
      final response = await _dio.get<Map<String, dynamic>>(
        'distributor/user/primary-categories/',
        queryParameters: page == 1 ? null : {'page': page},
      );
      final data = response.data;
      final results = data?['results'];
      if (results is! List) {
        throw const FormatException('Categories response is invalid.');
      }
      final previousCount = categories.length;
      for (final row in results) {
        final category = ItemCategory.fromJson(row as Map<String, dynamic>);
        categories[category.id] = category;
      }
      if (data?['next'] == null) break;
      if (categories.length == previousCount) {
        throw const FormatException('Category pagination did not advance.');
      }
      page++;
    }
    return List.unmodifiable(categories.values);
  }

  Future<CatalogPage> getItems({int? categoryId, int page = 1}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      'distributor/user/primary-items/',
      queryParameters: {
        'categoryId': ?categoryId,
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
