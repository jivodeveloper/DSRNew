import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jivodsr/features/items/data/datasources/items_remote_datasource.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';

void main() {
  test(
    'primary items parse name and BOX unit without next or previous fields',
    () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.path, 'distributor/user/primary-items/');
            expect(options.queryParameters['categoryId'], 13);
            expect(options.queryParameters.containsKey('itemType'), isFalse);
            expect(options.data, isNull);
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'count': 2,
                  'results': [
                    {
                      'id': 419,
                      'label': '1Ltr ArshNaturalWater(12PCS)',
                      'name': '1Ltr ArshNaturalWater(12PCS)',
                      'unit': 'BOX',
                      'piecesPerCase': 12,
                      'packaging': ['PET'],
                    },
                    {
                      'id': 348,
                      'label': 'Tonic Water Glass 200ml',
                      'name': 'Tonic Water Glass 200ml',
                      'unit': 'BOX',
                      'piecesPerCase': 12,
                      'packaging': ['GLASS'],
                    },
                  ],
                },
              ),
            );
          },
        ),
      );
      final page = await ItemsRemoteDatasource(
        dio,
        primaryStock: true,
      ).getItems(categoryId: 13);
      expect(page.count, 2);
      expect(page.hasNext, isFalse);
      expect(page.items.map((item) => item.id), [419, 348]);
      expect(page.items.map((item) => item.name), [
        '1Ltr ArshNaturalWater(12PCS)',
        'Tonic Water Glass 200ml',
      ]);
      expect(page.items.map((item) => item.unitName), ['BOX', 'BOX']);
    },
  );

  test('supports a label-only item and keeps legacy field support', () {
    final primary = CatalogItem.fromJson({
      'id': 1,
      'label': 'Sample',
      'unit': 'BOX',
    });
    expect(primary.name, 'Sample');
    expect(primary.unitName, 'BOX');
    final legacy = CatalogItem.fromJson({
      'id': 2,
      'itemName': 'Legacy',
      'unitName': 'PCS',
    });
    expect(legacy.name, 'Legacy');
    expect(legacy.unitName, 'PCS');
  });
}
