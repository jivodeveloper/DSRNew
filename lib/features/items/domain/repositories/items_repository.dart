import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/domain/entities/item_category.dart';

abstract interface class ItemsRepository {
  Future<List<ItemCategory>> getCategories();
  Future<CatalogPage> getItems({required int categoryId, int page = 1});
}
