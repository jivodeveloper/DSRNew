import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/distributor.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/repositories/distributor_stock_repo.dart';
import 'package:jivodsr/features/distributorStock/opening/presentation/provider/ope_stock_provider.dart';
import 'package:jivodsr/features/distributorStock/opening/presentation/screens/distributorscreen.dart';

class _Repository implements DistributorStockRepo {
  final requestedPages = <int>[];
  bool fail = false;
  bool empty = false;

  @override
  Future<DistributorPage> getDistributor({int page = 1}) async {
    requestedPages.add(page);
    if (fail) throw const NetworkException();
    return DistributorPage(
      count: empty ? 0 : 2,
      next: !empty && page == 1 ? '?page=2' : null,
      previous: page > 1 ? '?page=1' : null,
      results: empty
          ? []
          : [
              Distributor(
                id: page,
                label: 'D$page',
                name: 'Distributor $page',
                state: 'Punjab',
                stockLocked: page == 2,
              ),
            ],
    );
  }
}

Widget _app(_Repository repository) => ProviderScope(
  overrides: [openingRepositoryProvider.overrideWithValue(repository)],
  child: const MaterialApp(home: Distributorscreen()),
);

void main() {
  testWidgets('shows distributor details and navigates through API pages', (
    tester,
  ) async {
    final repository = _Repository();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Distributor 1'), findsOneWidget);
    expect(find.text('D1 · Punjab'), findsOneWidget);
    expect(find.text('Stock unlocked'), findsOneWidget);
    expect(find.text('2 distributors'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Distributor 2'), findsOneWidget);
    expect(find.text('Stock locked'), findsOneWidget);
    expect(find.text('Distributor 1'), findsNothing);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    await tester.tap(find.text('Previous'));
    await tester.pumpAndSettle();
    expect(find.text('Distributor 1'), findsOneWidget);
    expect(repository.requestedPages, containsAllInOrder([1, 2]));
  });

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
    expect(repository.requestedPages, [1, 1]);
  });
}
