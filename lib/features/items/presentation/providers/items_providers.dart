import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/core/network/dio_client.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_providers.dart';
import 'package:jivodsr/features/items/data/datasources/items_remote_datasource.dart';
import 'package:jivodsr/features/items/data/repositories/items_repository_impl.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/domain/entities/item_category.dart';
import 'package:jivodsr/features/items/domain/repositories/items_repository.dart';

final promoterCatalogProvider = Provider<bool>(
  (ref) => false,
  dependencies: [],
);

final itemsRequireCategoryProvider = Provider<bool>(
  (ref) => false,
  dependencies: [],
);

final itemsRepositoryProvider = Provider<ItemsRepository>((ref) {
  return ItemsRepositoryImpl(
    ItemsRemoteDatasource(
      ref.watch(dioProvider),
      promoterSales: ref.watch(promoterCatalogProvider),
      primaryStock: ref.watch(itemsRequireCategoryProvider),
    ),
  );
}, dependencies: [promoterCatalogProvider, itemsRequireCategoryProvider]);

final itemCategoriesProvider = FutureProvider.autoDispose<List<ItemCategory>>((
  ref,
) {
  ref.watch(authControllerProvider);
  return ref.watch(itemsRepositoryProvider).getCategories();
}, dependencies: [itemsRepositoryProvider]);

final categoryItemsProvider = FutureProvider.autoDispose
    .family<CatalogPage, ({int categoryId, int page})>((ref, query) {
      ref.watch(authControllerProvider);
      return ref
          .watch(itemsRepositoryProvider)
          .getItems(categoryId: query.categoryId, page: query.page);
    }, dependencies: [itemsRepositoryProvider]);

final itemsCategoryFilterProvider =
    NotifierProvider.autoDispose<ItemsCategoryFilter, int?>(
      ItemsCategoryFilter.new,
      dependencies: [],
    );

class ItemsCategoryFilter extends Notifier<int?> {
  @override
  int? build() => null;

  void select(int? categoryId) => state = categoryId;
}

class ItemsListState {
  const ItemsListState({
    required this.items,
    required this.count,
    required this.hasNext,
    this.page = 1,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<CatalogItem> items;
  final int count;
  final bool hasNext;
  final int page;
  final bool isLoadingMore;
  final Object? loadMoreError;
}

final itemsListProvider =
    AsyncNotifierProvider.autoDispose<ItemsListController, ItemsListState>(
      ItemsListController.new,
      dependencies: [
        itemsRepositoryProvider,
        itemsCategoryFilterProvider,
        promoterCatalogProvider,
        itemsRequireCategoryProvider,
      ],
    );

class ItemsListController extends AsyncNotifier<ItemsListState> {
  @override
  Future<ItemsListState> build() async {
    ref.watch(authControllerProvider);
    final categoryId = ref.watch(itemsCategoryFilterProvider);
    final requiresCategory = ref.watch(itemsRequireCategoryProvider);
    if ((ref.watch(promoterCatalogProvider) || requiresCategory) &&
        categoryId == null) {
      return const ItemsListState(items: [], count: 0, hasNext: false);
    }
    final result = await ref
        .watch(itemsRepositoryProvider)
        .getItems(categoryId: categoryId);
    return ItemsListState(
      items: result.items,
      count: result.count,
      hasNext: result.hasNext && result.items.isNotEmpty,
    );
  }

  Future<void> loadMore() async {
    final current = state.asData?.value;
    if (current == null || current.isLoadingMore || !current.hasNext) return;

    final repository = ref.read(itemsRepositoryProvider);
    final categoryId = ref.read(itemsCategoryFilterProvider);
    final loading = ItemsListState(
      items: current.items,
      count: current.count,
      hasNext: current.hasNext,
      page: current.page,
      isLoadingMore: true,
    );
    state = AsyncData(loading);
    try {
      final result = await repository.getItems(
        categoryId: categoryId,
        page: current.page + 1,
      );
      // Ignore requests from before a refresh, sign-out, or disposal.
      if (!ref.mounted || !identical(state.asData?.value, loading)) return;
      final items = {for (final item in current.items) item.id: item};
      for (final item in result.items) {
        items[item.id] = item;
      }
      state = AsyncData(
        ItemsListState(
          items: List.unmodifiable(items.values),
          count: result.count,
          hasNext: result.hasNext && result.items.isNotEmpty,
          page: current.page + 1,
        ),
      );
    } catch (error) {
      if (!ref.mounted || !identical(state.asData?.value, loading)) return;
      state = AsyncData(
        ItemsListState(
          items: current.items,
          count: current.count,
          hasNext: current.hasNext,
          page: current.page,
          loadMoreError: error,
        ),
      );
    }
  }
}
