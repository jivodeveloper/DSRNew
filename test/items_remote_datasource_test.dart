import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jivodsr/features/items/data/datasources/items_remote_datasource.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';

void main() {
  test(
    'promoter items send categoryId in the query without a request body',
    () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.method, 'GET');
            expect(options.path, 'sales/user/promoter/items/');
            expect(options.queryParameters, {
              'categoryId': 13,
              'page': 2,
              'page_size': 15,
            });
            expect(options.data, isNull);
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'count': 1,
                  'next': null,
                  'results': [
                    {
                      'id': 427,
                      'name': '1+1 coldpress+3 liter extra light',
                      'categoryId': 13,
                      'unit': 'PCS',
                      'imageUrl': null,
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
        promoterSales: true,
      ).getItems(categoryId: 13, page: 2);
      expect(page.items.single.id, 427);
      expect(page.items.single.name, '1+1 coldpress+3 liter extra light');
      expect(page.items.single.unitName, 'PCS');
    },
  );

  test('standard catalog item fields continue to parse', () {
    final item = CatalogItem.fromJson({
      'id': 10,
      'itemName': 'Sample item',
      'itemCode': 'SAMPLE',
      'unitName': 'BOX',
    });
    expect(item.name, 'Sample item');
    expect(item.code, 'SAMPLE');
    expect(item.unitName, 'BOX');
  });

  test(
    'promoter item requests require a category before making a request',
    () async {
      final dio = Dio();
      var called = false;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            called = true;
            handler.reject(DioException(requestOptions: options));
          },
        ),
      );
      await expectLater(
        ItemsRemoteDatasource(dio, promoterSales: true).getItems(),
        throwsArgumentError,
      );
      expect(called, isFalse);
    },
  );

  test(
    'loads paginated promoter categories using the configured API host',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://dsrtest.jivo.in/api/'));
      final pages = <int>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.uri.host, 'dsrtest.jivo.in');
            expect(options.path, 'sales/user/promoter/categories/');
            final page = options.queryParameters['page'] as int;
            pages.add(page);
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'count': 2,
                  'next': page == 1
                      ? 'http://127.0.0.1:8016/api/sales/user/promoter/categories/?page=2'
                      : null,
                  'previous': null,
                  'results': [
                    if (page == 1)
                      {'id': 13, 'name': 'Beverages'}
                    else
                      {'id': 1, 'name': 'CANOLA'},
                  ],
                },
              ),
            );
          },
        ),
      );

      final categories = await ItemsRemoteDatasource(
        dio,
        promoterSales: true,
      ).getCategories();
      expect(pages, [1, 2]);
      expect(categories.map((category) => category.name), [
        'Beverages',
        'CANOLA',
      ]);
    },
  );

  test(
    'does not keep requesting pages when the server repeats a page',
    () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                'next': '?page=2',
                'results': [
                  {'id': 13, 'name': 'Beverages'},
                ],
              },
            ),
          ),
        ),
      );
      await expectLater(
        ItemsRemoteDatasource(dio, promoterSales: true).getCategories(),
        throwsA(isA<FormatException>()),
      );
    },
  );
}
