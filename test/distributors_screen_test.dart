import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_day.dart';
import 'package:jivodsr/features/attendance/presentation/providers/attendance_providers.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_controller.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_providers.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/distributor.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/opening_stock_submission.dart';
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

class _ImagePicker extends ImagePicker {
  XFile? next;
  bool fail = false;
  ImageSource? source;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    this.source = source;
    if (fail) throw StateError('Permission denied');
    return next;
  }
}

class _ItemsRepository implements ItemsRepository {
  _ItemsRepository({this.unitName = 'BOX'});

  final String? unitName;
  @override
  Future<List<ItemCategory>> getCategories() async => [
    const ItemCategory(id: 1, name: 'Oils'),
  ];

  @override
  Future<CatalogPage> getItems({int? categoryId, int page = 1}) async {
    expect(categoryId, 1);
    return CatalogPage(
      count: 1,
      items: [CatalogItem(id: 1, name: 'Sample item', unitName: unitName)],
      hasNext: false,
    );
  }
}

class _Repository implements DistributorStockRepo {
  int requestCount = 0;
  bool fail = false;
  bool empty = false;

  @override
  Future<void> saveOpeningStock(OpeningStockSubmission submission) async {
    savedPayload = submission.payload;
    savedSubmission = submission;
    if (saveFails) throw const ServerException('lines: Invalid quantity.');
  }

  Map<String, dynamic>? savedPayload;
  OpeningStockSubmission? savedSubmission;
  bool saveFails = false;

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
  ImagePicker? imagePicker,
  String? itemUnit = 'BOX',
}) => ProviderScope(
  // Riverpod 3 automatically retries failed providers (up to 10 times).
  // Turn that off so the test only counts the manual "Retry" tap.
  retry: (retryCount, error) => null,
  overrides: [
    if (imagePicker != null)
      openingStockImagePickerProvider.overrideWithValue(imagePicker),
    attendanceTodayProvider.overrideWith((ref) async {
      if (attendanceFails) throw const NetworkException();
      return AttendanceDay(
        date: DateTime(2026, 12, 7),
        attendanceId: attendanceId,
      );
    }),
    openingRepositoryProvider.overrideWithValue(repository),
    itemsRepositoryProvider.overrideWithValue(
      _ItemsRepository(unitName: itemUnit),
    ),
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
  for (final unit in ['BOX', 'PCS']) {
    testWidgets('submits $unit and preserves attachments on failure', (
      tester,
    ) async {
      final picker = _ImagePicker()
        ..next = XFile.fromData(
          base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
          ),
          name: 'stock.png',
          path: 'stock.png',
        );
      final repository = _Repository()..saveFails = true;
      await tester.pumpWidget(
        _app(repository, imagePicker: picker, itemUnit: unit),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('distributor-selector')));
      await tester.pumpAndSettle();
      await tester.tap(_option(1));
      await tester.pumpAndSettle();
      expect(find.text('Opening qty ($unit)'), findsOneWidget);

      final submit = find.byKey(const ValueKey('submit-stock'));
      await tester.enterText(find.byType(TextFormField), '2');
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      expect(find.text('Attach a photo to submit'), findsOneWidget);

      await tester.tap(find.text('Attach'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();
      expect(picker.source, ImageSource.gallery);
      expect(find.text('stock.png'), findsOneWidget);
      expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);

      await tester.tap(submit);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Submit').last);
      await tester.pumpAndSettle();
      final requestId = repository.savedPayload!['requestId'];
      expect(
        requestId,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
      expect(repository.savedPayload, {
        'requestId': requestId,
        'kind': 'primary',
        'distributor': 1,
        'remarks': 'Stock received',
        'lines': [
          {'item': 1, 'quantity': '2', 'unit': unit},
        ],
      });
      expect(repository.savedSubmission!.billFilename, 'stock.png');
      expect(repository.savedSubmission!.billBytes, isNotEmpty);
      expect(find.text('lines: Invalid quantity.'), findsOneWidget);
      expect(find.text('stock.png'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
      expect(tester.takeException(), isNull);
      ScaffoldMessenger.of(tester.element(find.byType(Distributorscreen)))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();

      await tester.tap(submit);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Submit').last);
      await tester.pumpAndSettle();
      expect(repository.savedPayload!['requestId'], requestId);
      ScaffoldMessenger.of(tester.element(find.byType(Distributorscreen)))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();

      picker.next = null;
      await tester.tap(find.text('Replace'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take photo'));
      await tester.pumpAndSettle();
      expect(picker.source, ImageSource.camera);
      expect(find.text('stock.png'), findsOneWidget);

      picker.fail = true;
      await tester.tap(find.text('Replace'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take photo'));
      await tester.pumpAndSettle();
      expect(
        find.text('Unable to attach photo. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('stock.png'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(Distributorscreen)))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Remove attachment'));
      await tester.pumpAndSettle();
      expect(find.text('stock.png'), findsNothing);
      expect(find.text('Attach'), findsOneWidget);
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      expect(find.text('Attach a photo to submit'), findsOneWidget);

      // Reattach and submit successfully to verify the draft clears after saving.
      picker
        ..fail = false
        ..next = XFile.fromData(
          repository.savedSubmission!.billBytes,
          path: 'stock.png',
          name: 'stock.png',
        );
      await tester.tap(find.text('Attach'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();
      repository.saveFails = false;
      await tester.tap(submit);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Submit').last);
      await tester.pumpAndSettle();
      expect(find.text('stock.png'), findsNothing);
      expect(find.text('2'), findsNothing);
      expect(repository.savedPayload!['requestId'], isNot(requestId));
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    });
  }

  testWidgets('does not guess a unit when the catalog has none', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_Repository(), itemUnit: null));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('distributor-selector')));
    await tester.pumpAndSettle();
    await tester.tap(_option(1));
    await tester.pumpAndSettle();
    expect(find.text('Stock unit unavailable'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField)).enabled,
      isFalse,
    );
  });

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
      expect(find.text('Filtered items'), findsOneWidget);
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
