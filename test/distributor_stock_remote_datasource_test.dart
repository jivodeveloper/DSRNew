import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/core/network/interceptors/error_interceptor.dart';
import 'package:jivodsr/features/distributorStock/opening/data/datasources/distributor_stock_remote_datasource.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/opening_stock_submission.dart';

void main() {
  test(
    'accepts a saved stock entry without parsing a distributor page',
    () async {
      final payload = {
        'requestId': 'f43c762e-2f6d-4cd1-9a81-6385ed451a97',
        'kind': 'primary',
        'distributor': 9827,
        'remarks': 'Stock received',
        'lines': [
          {'item': 256, 'quantity': '2', 'unit': 'BOX'},
        ],
      };
      final bytes = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0]);
      final submission = OpeningStockSubmission(
        payload: payload,
        billBytes: bytes,
        billFilename: 'bill.jpg',
      );
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            expect(options.path, 'distributor/user/entries/');
            expect(options.contentType, startsWith('multipart/form-data'));
            final form = options.data as FormData;
            expect(form.fields.single.key, 'payload');
            expect(jsonDecode(form.fields.single.value), payload);
            expect(form.files.single.key, 'bill');
            final bill = form.files.single.value;
            expect(bill.filename, 'bill.jpg');
            expect(bill.contentType.toString(), 'image/jpeg');
            expect(
              await bill.finalize().expand((chunk) => chunk).toList(),
              bytes,
            );
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 201,
                data: {
                  'id': 677,
                  'state': 'pending',
                  'distributor': 9827,
                  'lines': [],
                },
              ),
            );
          },
        ),
      );

      final datasource = DistributorStockRemoteDatasource(dio);
      await datasource.saveOpeningStock(submission);
      // A retry must construct fresh multipart streams from the same draft.
      await datasource.saveOpeningStock(submission);
    },
  );

  test(
    'preserves field validation errors through the error interceptor',
    () async {
      final dio = Dio();
      dio.interceptors.addAll([
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.badResponse,
                response: Response(
                  requestOptions: options,
                  statusCode: 400,
                  statusMessage: 'Bad Request',
                  data: {
                    'lines': [
                      {
                        'quantity': ['Ensure this value is greater than zero.'],
                      },
                    ],
                  },
                ),
              ),
            );
          },
        ),
        ErrorInterceptor(),
      ]);

      await expectLater(
        DistributorStockRemoteDatasource(dio).saveOpeningStock(
          OpeningStockSubmission(
            payload: const {},
            billBytes: Uint8List.fromList([1]),
            billFilename: 'bill.jpg',
          ),
        ),
        throwsA(
          isA<ServerException>()
              .having((error) => error.statusCode, 'statusCode', 400)
              .having(
                (error) => error.message,
                'message',
                'lines: quantity: Ensure this value is greater than zero.',
              ),
        ),
      );
    },
  );
}
