import 'package:dio/dio.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/domain/entities/item_category.dart';

class ItemsRemoteDatasource {
  const ItemsRemoteDatasource(this._dio);

  final Dio _dio;

  Future<List<ItemCategory>> getCategories() async {
    final response = await _dio.get<List<dynamic>>('items/types/');
    final data = response.data;
    if (data == null) {
      throw const FormatException('Categories response is empty.');
    }
    return List.unmodifiable(
      data.map((item) => ItemCategory.fromJson(item as Map<String, dynamic>)),
    );
  }

  Future<CatalogPage> getItems({required int categoryId, int page = 1}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      'items/',
      queryParameters: {
        'itemType': categoryId,
        'status': true,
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
