import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_controller.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_providers.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/domain/entities/item_category.dart';
import 'package:jivodsr/features/items/domain/repositories/items_repository.dart';
import 'package:jivodsr/features/items/presentation/providers/items_providers.dart';

class _Authenticated extends AuthController {
  @override
  AuthStatus build() => AuthStatus.authenticated;
}

CatalogPage _page(List<int> ids, {bool hasNext = true}) => CatalogPage(
  count: 3,
  items: [for (final id in ids) CatalogItem(id: id, name: 'Item $id')],
  hasNext: hasNext,
);

class _Repository implements ItemsRepository {
  final requests = <({int? categoryId, int page})>[];
  final responses = <Future<CatalogPage>>[];

  @override
  Future<CatalogPage> getItems({int? categoryId, int page = 1}) {
    requests.add((categoryId: categoryId, page: page));
    return responses.removeAt(0);
  }

  @override
  Future<List<ItemCategory>> getCategories() async => [];
}

ProviderContainer _container(_Repository repository) {
  final container = ProviderContainer(
    overrides: [
      itemsRepositoryProvider.overrideWithValue(repository),
      authControllerProvider.overrideWith(_Authenticated.new),
    ],
  );
  container.listen(itemsListProvider, (_, next) {});
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('category changes restart pagination and ignore the previous filter’s request', () async {
    final oldPage = Completer<CatalogPage>();
    final repository = _Repository()
      ..responses.addAll([
        Future.value(_page([1])),
        oldPage.future,
        Future.value(_page([10])),
        Future.value(_page([11], hasNext: false)),
        Future.value(_page([2], hasNext: false)),
      ]);
    final container = _container(repository);
    await container.read(itemsListProvider.future);
    final pending = container.read(itemsListProvider.notifier).loadMore();

    container.read(itemsCategoryFilterProvider.notifier).select(9);
    await container.read(itemsListProvider.future);
    oldPage.complete(_page([99]));
    await pending;
    expect(container.read(itemsListProvider).requireValue.items.single.id, 10);
    await container.read(itemsListProvider.notifier).loadMore();
    expect(
      container
          .read(itemsListProvider)
          .requireValue
          .items
          .map((item) => item.id),
      [10, 11],
    );

    container.read(itemsCategoryFilterProvider.notifier).select(null);
    await container.read(itemsListProvider.future);
    expect(container.read(itemsListProvider).requireValue.items.single.id, 2);
    expect(repository.requests, [
      (categoryId: null, page: 1),
      (categoryId: null, page: 2),
      (categoryId: 9, page: 1),
      (categoryId: 9, page: 2),
      (categoryId: null, page: 1),
    ]);
  });

  test(
    'appends all-category pages, deduplicates IDs and stops at the last page',
    () async {
      final next = Completer<CatalogPage>();
      final repository = _Repository()
        ..responses.addAll([
          Future.value(_page([1, 2])),
          next.future,
        ]);
      final container = _container(repository);
      await container.read(itemsListProvider.future);
      final controller = container.read(itemsListProvider.notifier);

      final loading = controller.loadMore();
      await controller
          .loadMore(); // A second scroll event must not request twice.
      expect(repository.requests.length, 2);
      expect(container.read(itemsListProvider).requireValue.items.length, 2);
      next.complete(_page([2, 3], hasNext: false));
      await loading;

      final result = container.read(itemsListProvider).requireValue;
      expect(result.items.map((item) => item.id), [1, 2, 3]);
      expect(result.hasNext, isFalse);
      await controller.loadMore();
      expect(repository.requests, [
        (categoryId: null, page: 1),
        (categoryId: null, page: 2),
      ]);
    },
  );

  test('retains items after a failed page and retries the same page', () async {
    final next = Completer<CatalogPage>();
    final repository = _Repository()
      ..responses.addAll([
        Future.value(_page([1])),
        next.future,
        Future.value(_page([2, 3], hasNext: false)),
      ]);
    final container = _container(repository);
    await container.read(itemsListProvider.future);
    final controller = container.read(itemsListProvider.notifier);
    final loading = controller.loadMore();
    next.completeError(Exception('Offline'));
    await loading;
    final failed = container.read(itemsListProvider).requireValue;
    expect(failed.items.single.id, 1);
    expect(failed.loadMoreError, isNotNull);
    await controller.loadMore();
    expect(container.read(itemsListProvider).requireValue.items.length, 3);
    expect(repository.requests.map((request) => request.page), [1, 2, 2]);
  });

  test('refresh ignores an older page request still in progress', () async {
    final next = Completer<CatalogPage>();
    final repository = _Repository()
      ..responses.addAll([
        Future.value(_page([1])),
        next.future,
        Future.value(_page([3], hasNext: false)),
      ]);
    final container = _container(repository);
    await container.read(itemsListProvider.future);
    final loading = container.read(itemsListProvider.notifier).loadMore();
    container.invalidate(itemsListProvider);
    await container.read(itemsListProvider.future);
    next.complete(_page([2]));
    await loading;
    expect(container.read(itemsListProvider).requireValue.items.single.id, 3);
  });
}
