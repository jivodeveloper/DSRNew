import 'package:jivodsr/features/items/data/datasources/items_remote_datasource.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/domain/entities/item_category.dart';
import 'package:jivodsr/features/items/domain/repositories/items_repository.dart';

class ItemsRepositoryImpl implements ItemsRepository {
  const ItemsRepositoryImpl(this._remote);

  final ItemsRemoteDatasource _remote;

  @override
  Future<List<ItemCategory>> getCategories() => _remote.getCategories();

  @override
  Future<CatalogPage> getItems({required int categoryId, int page = 1}) =>
      _remote.getItems(categoryId: categoryId, page: page);
}
