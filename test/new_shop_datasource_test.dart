import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/features/newshop/data/datasources/new_shop_remote_datasource.dart';
import 'package:jivodsr/features/newshop/data/repositories/new_shop_repository_impl.dart';
import 'package:jivodsr/features/newshop/domain/entities/new_shop_draft.dart';
import 'package:jivodsr/features/newshop/domain/entities/new_shop_request.dart';

const _request = NewShopRequest(
  draft: NewShopDraft(
    name: ' Example new shop ',
    address: ' Market road ',
    contactPerson: ' Example contact ',
    mobileNo: '9000000000',
  ),
  latitude: 30.7046001234,
  longitude: 76.7179001234,
  beatId: 7,
);

void main() {
  test('shop request POST follows the supplied JSON contract', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.method, 'POST');
          expect(options.path, 'retailers/requests/mine/');
          expect(options.contentType, Headers.jsonContentType);
          expect(options.queryParameters, isEmpty);
          expect(options.data, {
            'retailerName': 'Example new shop',
            'address': 'Market road',
            'contactPerson': 'Example contact',
            'mobileNo': '9000000000',
            'latitude': '30.704600',
            'longitude': '76.717900',
            'beat': 7,
          });
          handler.resolve(Response(requestOptions: options, statusCode: 201));
        },
      ),
    );
    await NewShopRepositoryImpl(NewShopRemoteDatasource(dio))
        .submitRequest(_request);
  });

  test('beat options use the existing assigned beats API', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.path, 'attendance/user/beats/');
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: [
                {'beatId': 7, 'beatName': 'Central Beat'},
              ],
            ),
          );
        },
      ),
    );
    final beats = await NewShopRemoteDatasource(dio).getBeats();
    expect(beats.single.id, 7);
    expect(beats.single.name, 'Central Beat');
  });

  test('API field validation is preserved for the form', () async {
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
              data: {
                'mobileNo': ['Already registered.'],
              },
            ),
          ),
        ),
      ),
    );
    await expectLater(
      NewShopRemoteDatasource(dio).submitRequest(_request),
      throwsA(
        isA<ServerException>().having(
          (error) => error.message,
          'message',
          'mobileNo: Already registered.',
        ),
      ),
    );
  });

  test('authentication failures retain their type', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => handler.reject(
          DioException(
            requestOptions: options,
            error: const UnauthorizedException(),
          ),
        ),
      ),
    );
    await expectLater(
      NewShopRemoteDatasource(dio).submitRequest(_request),
      throwsA(isA<UnauthorizedException>()),
    );
  });
}
