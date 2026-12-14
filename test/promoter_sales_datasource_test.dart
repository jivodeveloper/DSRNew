import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jivodsr/features/salesentry/data/datasource/sales_remote_datasource.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/features/salesentry/domain/entities/sales_image.dart';

SalesImage _image(String name) => SalesImage(
  name: name,
  bytes: Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]),
);

void main() {
  for (final includeThird in [false, true]) {
    test(
      'posts promoter sales with ${includeThird ? 3 : 2} image files',
      () async {
        final dio = Dio();
        RequestOptions? request;
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              request = options;
              handler.resolve(
                Response(requestOptions: options, statusCode: 201),
              );
            },
          ),
        );

        await SalesRemoteDataSource(dio).savepromotersales(
          personId: 123,
          retailerId: 456,
          image1: _image('first.png'),
          image2: _image('second.png'),
          image3: includeThird ? _image('third.png') : null,
          items: [
            {'itemId': 10, 'qty': 5, 'stock': 20},
            {'itemId': 11, 'qty': 3, 'stock': 0},
          ],
        );

        expect(request?.method, 'POST');
        expect(request?.path, 'sales/user/promoter/entries/');
        expect(request?.contentType, Headers.multipartFormDataContentType);
        final form = request!.data as FormData;
        expect(form.fields.map((field) => field.key), ['payload']);
        expect(form.files.map((entry) => entry.key), [
          'image1',
          'image2',
          if (includeThird) 'image3',
        ]);
        expect(form.files.map((entry) => entry.value.filename), [
          'first.png',
          'second.png',
          if (includeThird) 'third.png',
        ]);
        for (final entry in form.files) {
          expect(entry.value.contentType.toString(), 'image/png');
          final chunks = await entry.value.finalize().toList();
          expect(
            chunks.expand((chunk) => chunk).toList(),
            _image('test.png').bytes,
          );
        }
        expect(jsonDecode(Map.fromEntries(form.fields)['payload']!), {
          'personId': 123,
          'retailerId': 456,
          'items': [
            {'itemId': 10, 'qty': 5, 'stock': 20},
            {'itemId': 11, 'qty': 3, 'stock': 0},
          ],
        });
      },
    );
  }

  test('preserves the server validation message when saving fails', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => handler.reject(
          DioException(
            requestOptions: options,
            type: DioExceptionType.badResponse,
            response: Response(
              requestOptions: options,
              statusCode: 400,
              data: {'detail': 'Sale photos are required.'},
            ),
          ),
        ),
      ),
    );
    await expectLater(
      SalesRemoteDataSource(dio).savepromotersales(
        personId: 123,
        retailerId: 456,
        image1: _image('first.png'),
        image2: _image('second.png'),
        items: [
          {'itemId': 10, 'qty': 5, 'stock': 20},
        ],
      ),
      throwsA(
        isA<ServerException>().having(
          (error) => error.message,
          'message',
          'Sale photos are required.',
        ),
      ),
    );
  });
}
