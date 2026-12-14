import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/features/salesentry/data/datasource/sales_remote_datasource.dart';
import 'package:jivodsr/features/salesentry/data/repositories/sales_repository_impl.dart';

SalesRepositoryImpl _repository(Map<String, dynamic> data, {int page = 1}) {
  final dio = Dio(BaseOptions(baseUrl: 'http://dsrtest.jivo.in/api/'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        expect(options.path, 'sales/user/reports/');
        expect(options.method, 'GET');
        expect(options.queryParameters, {'page': page});
        handler.resolve(
          Response(requestOptions: options, statusCode: 200, data: data),
        );
      },
    ),
  );
  return SalesRepositoryImpl(SalesRemoteDataSource(dio));
}

void main() {
  test(
    'parses sales entries and their quantities and stock from results',
    () async {
      final report = await _repository({
        'count': 2,
        'next': null,
        'previous': null,
        'results': [
          {
            'id': 212301,
            'date': '2026-12-12',
            'submittedAt': '2026-12-12T07:01:28.942510Z',
            'retailerId': 2637,
            'retailerName': 'Sodi Super Market',
            'saleStatus': 'DONE',
            'active': true,
            'items': [
              {
                'itemId': 419,
                'name': '1Ltr ArshNaturalWater(12PCS)',
                'qty': 32,
                'stock': 232,
              },
              {
                'itemId': 420,
                'name': '250 ml ArshNaturalWater(24PCS)',
                'qty': 3,
                'stock': 32,
              },
            ],
          },
          {
            'id': 212300,
            'date': '2026-12-12',
            'submittedAt': '2026-12-12T06:49:47.851561Z',
            'retailerId': 2637,
            'retailerName': 'Sodi Super Market',
            'saleStatus': 'DONE',
            'active': true,
            'items': [
              {
                'itemId': 419,
                'name': '1Ltr ArshNaturalWater(12PCS)',
                'qty': 12,
                'stock': 23,
              },
              {
                'itemId': 421,
                'name': '500 ml ArshNaturalWater(24PCS)',
                'qty': 23,
                'stock': 23,
              },
            ],
          },
        ],
      }).getSalesReport();
      expect(report.count, 2);
      expect(report.hasNext, isFalse);
      expect(report.hasPrevious, isFalse);
      expect(report.entries.map((entry) => entry.id), [212301, 212300]);
      final entry = report.entries.first;
      expect(entry.date, DateTime(2026, 12, 12));
      expect(
        entry.submittedAt.toUtc(),
        DateTime.parse('2026-12-12T07:01:28.942510Z'),
      );
      expect(entry.retailerId, 2637);
      expect(entry.retailerName, 'Sodi Super Market');
      expect(entry.saleStatus, 'DONE');
      expect(entry.active, isTrue);
      expect(entry.items.first.name, '1Ltr ArshNaturalWater(12PCS)');
      expect(entry.items.map((item) => item.qty), [32, 3]);
      expect(entry.items.map((item) => item.stock), [232, 32]);
      expect(report.entries.last.items.last.itemId, 421);
    },
  );

  test('requests a report page and retains navigation information', () async {
    final report = await _repository({
      'count': 0,
      'next': 'http://127.0.0.1:8016/api/sales/user/reports/?page=3',
      'previous': '?page=1',
      'results': [],
    }, page: 2).getSalesReport(page: 2);
    expect(report.entries, isEmpty);
    expect(report.hasNext, isTrue);
    expect(report.hasPrevious, isTrue);
  });

  test(
    'rejects the old statuses format instead of silently returning nothing',
    () async {
      await expectLater(
        _repository({'statuses': []}).getSalesReport(),
        throwsA(isA<UnknownException>()),
      );
    },
  );

  test('network failures produce an application error', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => handler.reject(
          DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          ),
        ),
      ),
    );
    await expectLater(
      SalesRemoteDataSource(dio).getsalesreport(),
      throwsA(isA<UnknownException>()),
    );
  });
}
