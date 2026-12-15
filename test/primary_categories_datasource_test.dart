import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jivodsr/features/items/data/datasources/items_remote_datasource.dart';

void main() {
  test(
    'reads categories from results even when no next field is returned',
    () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.path, 'distributor/user/primary-categories/');
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'count': 2,
                  'results': [
                    {'id': 13, 'name': 'Beverages'},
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
        primaryStock: true,
      ).getCategories();
      expect(categories.map((category) => category.id), [13, 1]);
      expect(categories.map((category) => category.name), [
        'Beverages',
        'CANOLA',
      ]);
    },
  );

  test(
    'fetches additional category pages on the configured API host',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://dsrtest.jivo.in/api/'));
      var calls = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            calls++;
            expect(options.uri.host, 'dsrtest.jivo.in');
            expect(options.queryParameters, calls == 1 ? {} : {'page': 2});
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'count': 2,
                  'next': calls == 1
                      ? 'http://127.0.0.1:8016/api/distributor/user/primary-categories/?page=2'
                      : null,
                  'results': [
                    {'id': calls, 'name': 'Category $calls'},
                  ],
                },
              ),
            );
          },
        ),
      );
      final categories = await ItemsRemoteDatasource(
        dio,
        primaryStock: true,
      ).getCategories();
      expect(calls, 2);
      expect(categories.length, 2);
    },
  );
}
