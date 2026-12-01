import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/core/network/dio_client.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_providers.dart';
import 'package:jivodsr/features/items/data/datasources/items_remote_datasource.dart';
import 'package:jivodsr/features/items/data/repositories/items_repository_impl.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/domain/entities/item_category.dart';
import 'package:jivodsr/features/items/domain/repositories/items_repository.dart';

final itemsRepositoryProvider = Provider<ItemsRepository>((ref) {
  return ItemsRepositoryImpl(ItemsRemoteDatasource(ref.watch(dioProvider)));
});

final itemCategoriesProvider = FutureProvider.autoDispose<List<ItemCategory>>((
  ref,
) {
  ref.watch(authControllerProvider);
  return ref.watch(itemsRepositoryProvider).getCategories();
});

final categoryItemsProvider = FutureProvider.autoDispose
    .family<CatalogPage, ({int categoryId, int page})>((ref, query) {
      ref.watch(authControllerProvider);
      return ref
          .watch(itemsRepositoryProvider)
          .getItems(categoryId: query.categoryId, page: query.page);
    });
