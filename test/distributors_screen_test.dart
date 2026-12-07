import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_day.dart';
import 'package:jivodsr/features/attendance/presentation/providers/attendance_providers.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_controller.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_providers.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/distributor.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/repositories/distributor_stock_repo.dart';
import 'package:jivodsr/features/distributorStock/opening/presentation/provider/ope_stock_provider.dart';
import 'package:jivodsr/features/distributorStock/opening/presentation/screens/distributorscreen.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/domain/entities/item_category.dart';
import 'package:jivodsr/features/items/domain/repositories/items_repository.dart';
import 'package:jivodsr/features/items/presentation/providers/items_providers.dart';
import 'package:jivodsr/features/items/presentation/screens/items_screen.dart';

class _Authenticated extends AuthController {
  @override
  AuthStatus build() => AuthStatus.authenticated;
}

class _ItemsRepository implements ItemsRepository {
  @override
  Future<List<ItemCategory>> getCategories() async => [
    const ItemCategory(id: 1, name: 'Oils'),
  ];

  @override
  Future<CatalogPage> getItems({int? categoryId, int page = 1}) async =>
      const CatalogPage(
        count: 1,
        items: [CatalogItem(id: 1, name: 'Sample item')],
        hasNext: false,
      );
}

class _Repository implements DistributorStockRepo {
  int requestCount = 0;
  bool fail = false;
  bool empty = false;

  @override
  Future<DistributorPage> saveOpeningStock(Map<String, dynamic> data) async =>
      const DistributorPage(count: 0, results: []);

  @override
  Future<DistributorPage> getDistributor() async {
    requestCount++;
    if (fail) throw const NetworkException();
    return DistributorPage(
      count: empty ? 0 : 2,
      results: empty
          ? []
          : [
              for (var id = 1; id <= 2; id++)
                Distributor(
                  id: id,
                  label: 'D$id',
                  name: 'Distributor $id',
                  state: 'Punjab',
                  stockLocked: id == 2,
                ),
            ],
    );
  }
}

Widget _app(
  _Repository repository, {
  int? attendanceId = 101,
  bool attendanceFails = false,
}) => ProviderScope(
  // Riverpod 3 automatically retries failed providers (up to 10 times).
  // Turn that off so the test only counts the manual "Retry" tap.
  retry: (retryCount, error) => null,
  overrides: [
    attendanceTodayProvider.overrideWith((ref) async {
      if (attendanceFails) throw const NetworkException();
      return AttendanceDay(
        date: DateTime(2026, 12, 7),
        attendanceId: attendanceId,
      );
    }),
    openingRepositoryProvider.overrideWithValue(repository),
    itemsRepositoryProvider.overrideWithValue(_ItemsRepository()),
    authControllerProvider.overrideWith(_Authenticated.new),
  ],
  child: const MaterialApp(home: Distributorscreen()),
);

// The item cards now have quantity TextFields too, so target the
// search box inside the picker bottom sheet specifically.
final _dialogSearch = find.descendant(
  of: find.byType(BottomSheet),
  matching: find.byType(TextField),
);

Finder _option(int id) => find.byKey(ValueKey('distributor-option-$id'));

final _allOptions = find.byWidgetPredicate(
  (widget) =>
      widget.key is ValueKey<String> &&
      (widget.key! as ValueKey<String>).value.startsWith('distributor-option-'),
);

void main() {
  testWidgets('blocks opening stock when today has no attendance ID', (
    tester,
  ) async {
    final repository = _Repository();
    await tester.pumpWidget(_app(repository, attendanceId: null));
    await tester.pumpAndSettle();

    expect(find.text('Mark attendance first'), findsOneWidget);
    expect(find.text('Mark attendance'), findsOneWidget);
    expect(find.byKey(const ValueKey('distributor-selector')), findsNothing);
    expect(repository.requestCount, 0);
  });

  testWidgets('blocks opening stock when checking attendance fails', (
    tester,
  ) async {
    final repository = _Repository();
    await tester.pumpWidget(_app(repository, attendanceFails: true));
    await tester.pumpAndSettle();

    expect(find.text('Unable to check today’s attendance.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(repository.requestCount, 0);
  });

  testWidgets(
    'dropdown filters the returned distributors and shows the selection',
    (tester) async {
      final repository = _Repository();
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      expect(find.text('Select a distributor to get started'), findsOneWidget);
      expect(find.byType(ItemsScreen), findsNothing);
      expect(repository.requestCount, 1);

      await tester.tap(find.byKey(const ValueKey('distributor-selector')));
      await tester.pumpAndSettle();
      await tester.enterText(_dialogSearch, 'd2');
      await tester.pumpAndSettle();
      expect(_option(1), findsNothing);
      expect(_option(2), findsOneWidget);
      await tester.tap(_option(2));
      await tester.pumpAndSettle();
      expect(find.text('Distributor 2'), findsOneWidget);
      expect(find.text('D2 · Punjab'), findsOneWidget);
      expect(find.byType(ItemsScreen), findsOneWidget);
      expect(find.text('Category filter'), findsOneWidget);

      await tester.tap(find.byType(DropdownButtonFormField<int?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oils').last);
      await tester.pumpAndSettle();
      expect(find.text('Filtered items'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('distributor-selector')));
      await tester.pumpAndSettle();
      await tester.enterText(_dialogSearch, 'no match');
      await tester.pumpAndSettle();
      expect(
        find.text('No matching distributors.\nTry another search.'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(_allOptions, findsNWidgets(2));
      await tester.enterText(_dialogSearch, 'PUNJAB');
      await tester.pumpAndSettle();
      expect(_allOptions, findsNWidgets(2));
      await tester.tap(_option(1));
      await tester.pumpAndSettle();
      expect(find.text('Distributor 1'), findsOneWidget);
      expect(find.text('All items'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('distributor-selector')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Distributor 1'), findsOneWidget);
    },
  );

  testWidgets('retries a failed request and displays an empty result', (
    tester,
  ) async {
    final repository = _Repository()..fail = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    expect(find.text('No internet connection'), findsOneWidget);

    repository
      ..fail = false
      ..empty = true;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('No distributors found.'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    expect(repository.requestCount, 2);
  });
}
