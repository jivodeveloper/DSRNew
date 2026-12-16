import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/core/router/routes.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_day.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_status.dart';
import 'package:jivodsr/features/attendance/presentation/providers/attendance_providers.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_controller.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_providers.dart';
import 'package:jivodsr/features/newshop/presentation/screens/new_shop_screen.dart';
import 'package:jivodsr/features/newshop/domain/entities/new_shop_request.dart';
import 'package:jivodsr/features/newshop/domain/entities/shop_beat.dart';
import 'package:jivodsr/features/newshop/domain/repositories/new_shop_repository.dart';
import 'package:jivodsr/features/newshop/presentation/providers/new_shop_providers.dart';
import 'package:jivodsr/features/shops/domain/entities/shops_page.dart';
import 'package:jivodsr/features/shops/presentation/providers/shops_provider.dart';
import 'package:jivodsr/features/shops/presentation/screens/shops.dart';

class _Auth extends AuthController {
  @override
  AuthStatus build() => AuthStatus.authenticated;
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .descendant(
            of: find.byType(NewShopScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

class _Repository implements NewShopRepository {
  final requests = <NewShopRequest>[];
  Completer<void>? pending;
  bool fail = false;
  bool failBeats = false;

  @override
  Future<List<ShopBeat>> getBeats() async {
    if (failBeats) throw const NetworkException();
    return const [ShopBeat(id: 7, name: 'Central Beat')];
  }

  @override
  Future<void> submitRequest(NewShopRequest request) async {
    requests.add(request);
    if (pending != null) await pending!.future;
    if (fail) throw const ServerException('mobileNo: Already registered.');
  }
}

Position _position() => Position(
  latitude: 30.704600123,
  longitude: 76.717900123,
  accuracy: 5,
  timestamp: DateTime.now(),
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

Future<GoRouter> _app(
  WidgetTester tester, {
  _Repository? repository,
  Future<Position> Function()? locate,
}) async {
  final router = GoRouter(
    initialLocation: Routes.shops,
    routes: [
      GoRoute(path: Routes.shops, builder: (context, state) => const Shops()),
      GoRoute(
        path: Routes.newShop,
        builder: (context, state) => const NewShopScreen(),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authControllerProvider.overrideWith(_Auth.new),
        newShopRepositoryProvider.overrideWithValue(
          repository ?? _Repository(),
        ),
        newShopLocationProvider.overrideWithValue(
          locate ?? () async => _position(),
        ),
        attendanceTodayProvider.overrideWith(
          (ref) async => AttendanceDay(
            date: DateTime.now(),
            status: AttendanceStatus.present,
          ),
        ),
        shopsProvider.overrideWith(
          (ref, section) async => const ShopPage(count: 0, results: []),
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  Future<void> fillForm(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('new-shop-button')));
    await tester.pumpAndSettle();
    for (final field in [
      ('new-shop-name', 'Example new shop'),
      ('new-shop-contact', 'Example contact'),
      ('new-shop-mobile', '9000000000'),
      ('new-shop-address', 'Market road'),
    ]) {
      final finder = find.byKey(ValueKey(field.$1));
      await _reveal(tester, finder);
      await tester.enterText(finder, field.$2);
    }
    final beat = find.byKey(const ValueKey('new-shop-beat'));
    await _reveal(tester, beat);
    await tester.tap(beat);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Central Beat').last);
    await tester.pumpAndSettle();
  }

  Future<void> reviewForm(WidgetTester tester) async {
    final review = find.byKey(const ValueKey('review-new-shop'));
    await _reveal(tester, review);
    await tester.tap(review);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'submits the selected beat and GPS once and clears the draft after success',
    (tester) async {
      final repository = _Repository()..pending = Completer<void>();
      await _app(tester, repository: repository);
      await fillForm(tester);
      await reviewForm(tester);
      final submit = find.byKey(const ValueKey('submit-new-shop'));
      await _reveal(tester, submit);
      await tester.tap(submit);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      expect(repository.requests.length, 1);
      expect(repository.requests.single.toJson(), {
        'retailerName': 'Example new shop',
        'address': 'Market road',
        'contactPerson': 'Example contact',
        'mobileNo': '9000000000',
        'latitude': '30.704600',
        'longitude': '76.717900',
        'beat': 7,
      });
      repository.pending!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(NewShopScreen), findsNothing);
      expect(find.text('Shop request submitted.'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('new-shop-button')));
      await tester.pumpAndSettle();
      final name = find.descendant(
        of: find.byKey(const ValueKey('new-shop-name')),
        matching: find.byType(TextField),
      );
      expect(tester.widget<TextField>(name).controller!.text, isEmpty);
    },
  );

  testWidgets('server validation preserves the request and permits retry', (
    tester,
  ) async {
    final repository = _Repository()..fail = true;
    await _app(tester, repository: repository);
    await fillForm(tester);
    await reviewForm(tester);
    final submit = find.byKey(const ValueKey('submit-new-shop'));
    await _reveal(tester, submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('mobileNo: Already registered.'), findsOneWidget);
    expect(find.text('Review new shop'), findsOneWidget);
    repository.fail = false;
    await _reveal(tester, submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(repository.requests.length, 2);
    expect(find.text('Shop request submitted.'), findsOneWidget);
  });

  testWidgets(
    'a location failure prevents submission and keeps entered details',
    (tester) async {
      final repository = _Repository();
      await _app(
        tester,
        repository: repository,
        locate: () async =>
            throw Exception('Please turn on your phone’s location.'),
      );
      await fillForm(tester);
      await reviewForm(tester);
      expect(
        find.text('Please turn on your phone’s location.'),
        findsOneWidget,
      );
      expect(find.text('Review new shop'), findsNothing);
      expect(repository.requests, isEmpty);
    },
  );

  testWidgets('beat loading errors can be retried', (tester) async {
    final repository = _Repository()..failBeats = true;
    await _app(tester, repository: repository);
    await tester.tap(find.byKey(const ValueKey('new-shop-button')));
    await tester.pumpAndSettle();
    final retry = find.text('Retry beats');
    await _reveal(tester, retry);
    repository.failBeats = false;
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('new-shop-beat')), findsOneWidget);
  });

  testWidgets(
    'floating New shop button opens the form from an empty shops list',
    (tester) async {
      final router = await _app(tester);
      await tester.tap(find.byKey(const ValueKey('new-shop-button')));
      await tester.pumpAndSettle();
      expect(find.byType(NewShopScreen), findsOneWidget);
      expect(find.text('Shop name *'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('new-shop-button')), findsOneWidget);
    },
  );

  testWidgets('review requires a shop name', (tester) async {
    await _app(tester);
    await tester.tap(find.byKey(const ValueKey('new-shop-button')));
    await tester.pumpAndSettle();
    final review = find.byKey(const ValueKey('review-new-shop'));
    await _reveal(tester, review);
    await tester.tap(review);
    await tester.pumpAndSettle();
    expect(find.text('Enter the shop name'), findsOneWidget);
    expect(find.text('Review new shop'), findsNothing);
  });

  testWidgets('reviews entered details and retains the draft when reopening', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = await _app(tester);
    await tester.tap(find.byKey(const ValueKey('new-shop-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('new-shop-name')),
      '  Sample Store  ',
    );
    await tester.enterText(
      find.byKey(const ValueKey('new-shop-mobile')),
      '9876543210',
    );
    await tester.enterText(
      find.byKey(const ValueKey('new-shop-address')),
      'Main Road',
    );
    await _reveal(tester, find.byKey(const ValueKey('new-shop-contact')));
    await tester.enterText(
      find.byKey(const ValueKey('new-shop-contact')),
      'Example Contact',
    );
    await _reveal(tester, find.byKey(const ValueKey('new-shop-beat')));
    await tester.tap(find.byKey(const ValueKey('new-shop-beat')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Central Beat').last);
    await tester.pumpAndSettle();
    final review = find.byKey(const ValueKey('review-new-shop'));
    await _reveal(tester, review);
    await tester.tap(review);
    await tester.pumpAndSettle();
    expect(find.text('Review new shop'), findsOneWidget);
    expect(find.text('Sample Store'), findsOneWidget);
    expect(find.text('9876543210'), findsWidgets);
    await tester.tap(find.text('Back to editing'));
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('new-shop-button')));
    await tester.pumpAndSettle();
    final field = find.descendant(
      of: find.byKey(const ValueKey('new-shop-name')),
      matching: find.byType(TextField),
    );
    expect(
      tester.widget<TextField>(field).controller!.text,
      '  Sample Store  ',
    );
    expect(tester.takeException(), isNull);
  });
}
