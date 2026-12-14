import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_day.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_status.dart';
import 'package:jivodsr/features/attendance/presentation/providers/attendance_providers.dart';
import 'package:jivodsr/features/dashboard/domain/entities/user_details.dart';
import 'package:jivodsr/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_controller.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_providers.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/domain/entities/item_category.dart';
import 'package:jivodsr/features/items/domain/repositories/items_repository.dart';
import 'package:jivodsr/features/items/presentation/providers/items_providers.dart';
import 'package:jivodsr/features/salesentry/presentation/screens/promotersalesentry.dart';
import 'package:jivodsr/features/salesentry/presentation/widgets/sales_photos.dart';
import 'package:jivodsr/features/salesentry/domain/entities/status.dart';
import 'package:jivodsr/features/salesentry/domain/entities/sales_image.dart';
import 'package:jivodsr/features/salesentry/domain/entities/sales_report.dart';
import 'package:jivodsr/features/salesentry/domain/repositories/sales_repository.dart';
import 'package:jivodsr/features/salesentry/presentation/providers/sales_providers.dart';

class _Sales implements SalesRepository {
  int calls = 0;
  int? person;
  int? retailer;
  List<Map<String, dynamic>>? items;
  List<SalesImage?> images = [];
  bool fail = false;
  Completer<void>? pending;

  @override
  Future<List<SalesStatus>> getStatuses() async => [];

  @override
  Future<SalesReportPage> getSalesReport({int page = 1}) async =>
      const SalesReportPage(
        count: 0,
        entries: [],
        hasNext: false,
        hasPrevious: false,
      );

  @override
  Future<void> savePromoterSales({
    required int personId,
    required int retailerId,
    required List<Map<String, dynamic>> items,
    required SalesImage image1,
    required SalesImage image2,
    SalesImage? image3,
  }) async {
    calls++;
    person = personId;
    retailer = retailerId;
    this.items = items;
    images = [image1, image2, image3];
    if (pending != null) await pending!.future;
    if (fail) throw const ServerException('Sale rejected.');
  }
}

class _Auth extends AuthController {
  @override
  AuthStatus build() => AuthStatus.authenticated;
}

class _Items implements ItemsRepository {
  @override
  Future<List<ItemCategory>> getCategories() async => [
    const ItemCategory(id: 1, name: 'Oils'),
    const ItemCategory(id: 13, name: 'Beverages'),
  ];

  @override
  Future<CatalogPage> getItems({int? categoryId, int page = 1}) async =>
      CatalogPage(
        count: 2,
        items: [
          const CatalogItem(id: 1, name: 'Sample item'),
          const CatalogItem(id: 2, name: 'Another item'),
        ],
        hasNext: false,
      );
}

class _Picker extends ImagePicker {
  bool fail = false;
  bool cancel = false;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    if (fail) throw StateError('Denied');
    if (cancel) return null;
    return XFile.fromData(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
      ),
      path: 'sale.png',
      name: 'sale.png',
    );
  }
}

Widget _app(_Picker picker, {_Sales? sales, int? retailerId = 456}) =>
    ProviderScope(
      retry: (count, error) => null,
      overrides: [
        authControllerProvider.overrideWith(_Auth.new),
        itemsRepositoryProvider.overrideWithValue(_Items()),
        salesImagePickerProvider.overrideWithValue(picker),
        if (sales != null) ...[
          salesRepositoryProvider.overrideWithValue(sales),
          userDetailsProvider.overrideWith(
            (ref) async => UserDetails.fromJson({
              'id': 1,
              'personId': 123,
              'username': 'promoter',
              'organization': 1,
              'organization_name': 'Test',
            }),
          ),
          attendanceTodayProvider.overrideWith(
            (ref) async => AttendanceDay(
              date: DateTime.now(),
              retailerId: retailerId,
              status: AttendanceStatus.present,
            ),
          ),
        ],
      ],
      child: const MaterialApp(home: Scaffold(body: PromoterSalesentry())),
    );

Finder _input(String label) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == label,
);

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> _attach(WidgetTester tester, int index) async {
  await tester.ensureVisible(find.byKey(ValueKey('sales-photo-$index')));
  await tester.tap(find.byKey(ValueKey('sales-photo-$index')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.tap(find.text('Choose from gallery'));
  await tester.pumpAndSettle();
}

Future<void> _openItems(WidgetTester tester) async {
  await _reveal(tester, find.byKey(const ValueKey('select-sale-items')));
  await tester.tap(find.byKey(const ValueKey('select-sale-items')));
  await tester.pumpAndSettle();
  expect(find.text('Select a category to load items.'), findsNothing);
  expect(find.byKey(const ValueKey('sale-category-null')), findsNothing);
  expect(
    tester
        .widget<ChoiceChip>(find.byKey(const ValueKey('sale-category-13')))
        .selected,
    isTrue,
  );
}

Future<void> _confirmItems(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('confirm-sale-items')));
  await tester.pumpAndSettle();
}

void main() {
  Future<void> openReview(
    WidgetTester tester,
    _Sales sales, {
    int? retailerId = 456,
    bool thirdPhoto = false,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _app(_Picker(), sales: sales, retailerId: retailerId),
    );
    await tester.pumpAndSettle();
    await _openItems(tester);
    await tester.tap(find.byKey(const ValueKey('pick-sale-item-1')));
    await _confirmItems(tester);
    await _reveal(tester, _input('Stock (PCS)'));
    await tester.enterText(_input('Stock (PCS)'), '0');
    await tester.enterText(_input('Sale quantity (PCS)'), '3');
    await _attach(tester, 0);
    await _attach(tester, 1);
    if (thirdPhoto) await _attach(tester, 2);
    await tester.tap(find.byKey(const ValueKey('review-sale')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('save-promoter-sale')),
    );
  }

  testWidgets(
    'save uses attendance shop, blocks duplicate taps, and confirms success',
    (tester) async {
      final sales = _Sales()..pending = Completer<void>();
      await openReview(tester, sales);
      final save = find.byKey(const ValueKey('save-promoter-sale'));
      await tester.tap(save);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      expect(sales.calls, 1);
      expect(sales.person, 123);
      expect(sales.retailer, 456);
      expect(sales.images[0]!.name, 'sale.png');
      expect(sales.images[0]!.bytes, isNotEmpty);
      expect(sales.images[1]!.name, 'sale.png');
      expect(sales.images[1]!.bytes, isNotEmpty);
      expect(sales.images[2], isNull);
      expect(sales.items, [
        {'itemId': 1, 'qty': 3, 'stock': 0},
      ]);
      sales.pending!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Sale saved successfully.'), findsOneWidget);
      expect(find.text('Review sale'), findsNothing);
    },
  );

  testWidgets('failed save preserves the review and allows retry', (
    tester,
  ) async {
    final sales = _Sales()..fail = true;
    await openReview(tester, sales, thirdPhoto: true);
    final save = find.byKey(const ValueKey('save-promoter-sale'));
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Sale rejected.'), findsOneWidget);
    expect(find.text('Stock: 0 PCS'), findsOneWidget);
    expect(sales.images[2]!.name, 'sale.png');
    final thirdBytes = sales.images[2]!.bytes;
    sales.fail = false;
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(sales.calls, 2);
    expect(sales.images[2]!.bytes, thirdBytes);
    expect(find.text('Sale saved successfully.'), findsOneWidget);
  });

  testWidgets('missing attendance shop prevents posting a sale', (
    tester,
  ) async {
    final sales = _Sales();
    await openReview(tester, sales, retailerId: null);
    await tester.tap(find.byKey(const ValueKey('save-promoter-sale')));
    await tester.pumpAndSettle();
    expect(sales.calls, 0);
    expect(
      find.text(
        'No shop found for today’s attendance. Please check your attendance.',
      ),
      findsOneWidget,
    );
  });
  testWidgets(
    'requires first two photos and stock, preserves entries across filters',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_app(_Picker()));
      await tester.pumpAndSettle();
      final review = find.byKey(const ValueKey('review-sale'));
      expect(tester.widget<FilledButton>(review).onPressed, isNull);
      expect(_input('Stock (PCS)'), findsNothing);
      await _openItems(tester);
      expect(find.text('Sample item'), findsOneWidget);
      expect(find.text('Another item'), findsOneWidget);
      expect(_input('Stock (PCS)'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('pick-sale-item-1')));
      await _confirmItems(tester);
      await _reveal(tester, _input('Sale quantity (PCS)'));
      await tester.pumpAndSettle();
      expect(find.text('Another item'), findsNothing);
      expect(_input('Sale quantity (PCS)').hitTestable(), findsOneWidget);
      expect(_input('Stock (PCS)').hitTestable(), findsOneWidget);
      await tester.enterText(_input('Sale quantity (PCS)'), '3');
      await tester.pumpAndSettle();
      await _attach(tester, 0);
      await _attach(tester, 2);
      expect(tester.widget<FilledButton>(review).onPressed, isNull);
      await _attach(tester, 1);
      expect(find.text('Enter stock for each sale item'), findsOneWidget);
      expect(tester.widget<FilledButton>(review).onPressed, isNull);
      await _reveal(tester, _input('Stock (PCS)'));
      await tester.enterText(_input('Stock (PCS)'), '0');
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(review).onPressed, isNotNull);

      await _openItems(tester);
      await tester.tap(find.byKey(const ValueKey('sale-category-1')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CheckboxListTile>(
              find.byKey(const ValueKey('pick-sale-item-1')),
            )
            .value,
        isTrue,
      );
      await _confirmItems(tester);
      await _reveal(tester, _input('Sale quantity (PCS)'));
      expect(
        tester
            .widget<TextField>(_input('Sale quantity (PCS)'))
            .controller!
            .text,
        '3',
      );
      expect(
        tester.widget<TextField>(_input('Stock (PCS)')).controller!.text,
        '0',
      );

      await tester.ensureVisible(find.byTooltip('Remove Photo 3'));
      await tester.tap(find.byTooltip('Remove Photo 3'));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(review).onPressed, isNotNull);
      await tester.tap(review);
      await tester.pumpAndSettle();
      expect(find.text('2 photos attached'), findsOneWidget);
      expect(find.text('Stock: 0 PCS'), findsOneWidget);
      expect(find.text('Sale quantity: 3 PCS'), findsOneWidget);
      await tester.tap(find.text('Back to editing'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byTooltip('Remove Photo 1'));
      await tester.tap(find.byTooltip('Remove Photo 1'));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(review).onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'canceling selection keeps the draft; removing an item clears its inputs',
    (tester) async {
      await tester.pumpWidget(_app(_Picker()));
      await tester.pumpAndSettle();
      await _openItems(tester);
      await tester.tap(find.byKey(const ValueKey('pick-sale-item-1')));
      await _confirmItems(tester);
      await _reveal(tester, _input('Stock (PCS)'));
      await tester.enterText(_input('Stock (PCS)'), '8');
      await tester.enterText(_input('Sale quantity (PCS)'), '3');
      await tester.pumpAndSettle();
      await _openItems(tester);
      await tester.tap(find.byKey(const ValueKey('pick-sale-item-1')));
      await tester.tap(find.byKey(const ValueKey('pick-sale-item-2')));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await _reveal(tester, _input('Stock (PCS)'));
      expect(
        tester.widget<TextField>(_input('Stock (PCS)')).controller!.text,
        '8',
      );
      expect(find.text('Another item'), findsNothing);
      await _reveal(tester, find.byKey(const ValueKey('remove-sale-item-1')));
      await tester.tap(find.byKey(const ValueKey('remove-sale-item-1')));
      await tester.pumpAndSettle();
      expect(_input('Stock (PCS)'), findsNothing);
      await _openItems(tester);
      await tester.tap(find.byKey(const ValueKey('pick-sale-item-1')));
      await _confirmItems(tester);
      await _reveal(tester, _input('Stock (PCS)'));
      expect(
        tester.widget<TextField>(_input('Stock (PCS)')).controller!.text,
        isEmpty,
      );
      expect(
        tester
            .widget<TextField>(_input('Sale quantity (PCS)'))
            .controller!
            .text,
        isEmpty,
      );
    },
  );

  testWidgets('canceling or failing to replace a photo preserves it', (
    tester,
  ) async {
    final picker = _Picker();
    await tester.pumpWidget(_app(picker));
    await tester.pumpAndSettle();
    await _attach(tester, 0);
    picker.cancel = true;
    await _attach(tester, 0);
    expect(find.byTooltip('Remove Photo 1'), findsOneWidget);
    picker
      ..cancel = false
      ..fail = true;
    await _attach(tester, 0);
    expect(
      find.text('Unable to attach photo. Please try again.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Remove Photo 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
