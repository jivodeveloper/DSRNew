import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/features/salesentry/data/datasource/sales_remote_datasource.dart';
import 'package:jivodsr/features/salesentry/data/repositories/sales_repository_impl.dart';

SalesRemoteDataSource _source(Map<String, dynamic> body) {
  final dio = Dio();
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        expect(options.path, 'sales/user/statuses/');
        handler.resolve(
          Response(requestOptions: options, statusCode: 200, data: body),
        );
      },
    ),
  );
  return SalesRemoteDataSource(dio);
}

void main() {
  test('parses status values, display labels, and item requirements', () async {
    final repository = SalesRepositoryImpl(
      _source({
        'statuses': [
          {'value': 'DONE', 'label': 'Done', 'requiresItems': true},
          {'value': 'CLOSED', 'label': 'Shop closed', 'requiresItems': false},
        ],
      }),
    );
    final statuses = await repository.getStatuses();
    expect(statuses.map((status) => status.value), ['DONE', 'CLOSED']);
    expect(statuses.map((status) => status.label), ['Done', 'Shop closed']);
    expect(statuses.map((status) => status.requiresItems), [true, false]);
  });

  test('empty status list stays empty', () async {
    expect(await _source({'statuses': []}).getallstatus(), isEmpty);
  });

  test('missing statuses produces an application error', () async {
    await expectLater(
      _source({}).getallstatus(),
      throwsA(isA<UnknownException>()),
    );
  });
}
