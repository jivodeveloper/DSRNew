import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/distributor.dart';
import 'package:jivodsr/features/distributorStock/opening/presentation/provider/ope_stock_provider.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_controller.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_providers.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/domain/entities/item_category.dart';
import 'package:jivodsr/features/items/domain/repositories/items_repository.dart';
import 'package:jivodsr/features/items/presentation/providers/items_providers.dart';
import 'package:jivodsr/features/salesentry/presentation/screens/so_salesentry.dart';
import 'package:jivodsr/features/salesentry/presentation/widgets/sales_photos.dart';
import 'package:jivodsr/features/salesentry/domain/entities/status.dart';
import 'package:jivodsr/features/salesentry/presentation/providers/sales_providers.dart';
import 'package:jivodsr/features/shops/domain/entities/shop.dart';

class _Auth extends AuthController {
  @override
  AuthStatus build() => AuthStatus.authenticated;
}

class _Items implements ItemsRepository {
  @override
  Future<List<ItemCategory>> getCategories() async => const [
    ItemCategory(id: 1, name: 'Oils'),
  ];

  @override
  Future<CatalogPage> getItems({int? categoryId, int page = 1}) async =>
      const CatalogPage(
        count: 2,
        hasNext: false,
        items: [
          CatalogItem(id: 1, name: 'Box item', unitName: 'BOX'),
          CatalogItem(id: 2, name: 'Piece item', unitName: 'PCS'),
        ],
      );
}

class _PhotoPicker extends ImagePicker {
  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    expect(source, ImageSource.camera);
    return XFile.fromData(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
      ),
      path: 'visit.png',
      name: 'visit.png',
    );
  }
}

Widget _app() => ProviderScope(
  retry: (count, error) => null,
  overrides: [
    authControllerProvider.overrideWith(_Auth.new),
    itemsRepositoryProvider.overrideWithValue(_Items()),
    distributorOptionsProvider.overrideWith(
      (ref) async => const [
        Distributor(
          id: 9,
          label: 'D9',
          name: 'Central Distributor',
          stockLocked: false,
        ),
      ],
    ),
    salesImagePickerProvider.overrideWithValue(_PhotoPicker()),
    salesStatusesProvider.overrideWith(
      (ref) async => const [
        SalesStatus(value: 'DONE', label: 'Done', requiresItems: true),
        SalesStatus(
          value: 'SHOP CLOSED',
          label: 'Shop closed',
          requiresItems: false,
        ),
        SalesStatus(
          value: 'ORDER_BY_PHONE',
          label: 'Phone order',
          requiresItems: true,
        ),
      ],
    ),
  ],
  child: const MaterialApp(
    home: SoSalesentry(
      shop: Shop(
        retailerId: 42,
        retailerName: 'Market Store',
        address: 'Main Road',
        visitedThisMonth: false,
      ),
    ),
  ),
);

Future<void> _details(WidgetTester tester, String status) async {
  await tester.ensureVisible(find.byKey(const ValueKey('so-distributor-0')));
  await tester.tap(find.byKey(const ValueKey('so-distributor-0')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Central Distributor').last);
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const ValueKey('so-status-0')));
  await tester.tap(find.byKey(const ValueKey('so-status-0')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(status.toUpperCase()).last);
  await tester.pumpAndSettle();
  final photo = find.byKey(const ValueKey('sales-photo-0'));
  await tester.ensureVisible(photo);
  await tester.tap(photo);
  await tester.pumpAndSettle();
}

Future<void> _select(
  WidgetTester tester,
  List<int> ids, {
  bool scheme = false,
}) async {
  final button = scheme
      ? find.byKey(const ValueKey('select-sale-items')).last
      : find.byKey(const ValueKey('select-sale-items')).first;
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
  for (final id in ids) {
    await tester.tap(find.byKey(ValueKey('pick-sale-item-$id')));
  }
  await tester.tap(find.byKey(const ValueKey('confirm-sale-items')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'SO sale uses the selected shop, chosen items, and their units; refresh clears the draft',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      expect(find.text('Market Store'), findsOneWidget);
      expect(find.text('Main Road'), findsOneWidget);
      final review = find.byKey(const ValueKey('review-so-sale'));
      expect(tester.widget<FilledButton>(review).onPressed, isNull);
      expect(find.byKey(const ValueKey('so-sale-item-1')), findsNothing);
      await _details(tester, 'Done');
      expect(find.byTooltip('Remove Visit photo'), findsOneWidget);
      await _select(tester, [1, 2]);
      for (final id in [1, 2]) {
        final field = find.descendant(
          of: find.byKey(ValueKey('so-sale-item-$id')),
          matching: find.byType(TextFormField),
        );
        await tester.ensureVisible(field.first);
        await tester.enterText(field.first, '$id');
        await tester.enterText(field.last, '0');
        await tester.pumpAndSettle();
      }
      await _select(tester, [2], scheme: true);
      final freeQuantity = find.descendant(
        of: find.byKey(const ValueKey('so-scheme-item-2')),
        matching: find.byType(TextFormField),
      );
      await tester.ensureVisible(freeQuantity);
      await tester.enterText(freeQuantity, '5');
      await tester.pumpAndSettle();
      await tester.tap(review);
      await tester.pumpAndSettle();
      expect(find.text('Review shop sale'), findsOneWidget);
      expect(find.text('1 BOX'), findsOneWidget);
      expect(find.text('2 PCS'), findsOneWidget);
      expect(find.text('5 PCS'), findsOneWidget);
      expect(find.text('Stock: 0 PCS'), findsNWidgets(2));
      expect(find.text('Distributor: Central Distributor'), findsOneWidget);
      await tester.tap(find.text('Back to editing'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Refresh sale'));
      await tester.pumpAndSettle();
      expect(find.text('Market Store'), findsOneWidget);
      expect(find.byKey(const ValueKey('so-sale-item-1')), findsNothing);
      expect(find.byTooltip('Remove Visit photo'), findsNothing);
      expect(tester.widget<FilledButton>(review).onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'closed shop requires visit details and photo without order items',
    (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      await _details(tester, 'Shop closed');
      expect(find.byKey(const ValueKey('select-sale-items')), findsNothing);
      final review = find.byKey(const ValueKey('review-so-sale'));
      expect(tester.widget<FilledButton>(review).onPressed, isNotNull);
      await tester.tap(review);
      await tester.pumpAndSettle();
      expect(find.text('Review shop visit'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const ValueKey('save-so-sale'))).onPressed, isNull);
      expect(find.text('Status: Shop closed'), findsOneWidget);
      expect(find.text('Order items'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('requiresItems enables orders for a server-defined status', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _details(tester, 'Phone order');
    expect(find.byKey(const ValueKey('select-sale-items')), findsWidgets);
    expect(
      find.text('Select DONE or TELEPHONIC to add an order.'),
      findsNothing,
    );
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('review-so-sale')))
          .onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });
}
