import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jivodsr/features/attendance/data/datasources/attendance_remote_datasource.dart';
import 'package:jivodsr/features/attendance/data/repositories/attendance_repository_impl.dart';

void main() {
  test('today reads the saved shop from the punch retailer field', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: {
              'date': '2026-12-11',
              'status': 'P',
              'punchIn': '2026-12-11T09:57:07.031642Z',
              'punchOut': null,
              'workedMinutes': 0,
              'workedHours': '0:00',
              'inProgress': true,
              'punches': [
                {
                  'id': 478401,
                  'status': 'P',
                  'timeStamp': '2026-12-11T09:57:07.031642Z',
                  'retailer': 13501,
                  'hasImage': true,
                },
              ],
            },
          ),
        ),
      ),
    );

    final day = await AttendanceRepositoryImpl(
      AttendanceRemoteDatasource(dio),
    ).getToday();

    expect(day.retailerId, 13501);
    expect(day.isPresent, isTrue);
    expect(day.canRecordPromoterSales, isTrue);
  });

  for (final inPunch in [false, true]) {
    test(
      'today preserves retailer ID from ${inPunch ? 'punch' : 'day'}',
      () async {
        final dio = Dio();
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) => handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'date': '2026-12-11',
                  'status': 'P',
                  if (!inPunch) 'retailerId': 456,
                  'punches': [
                    {'id': 101, 'status': 'P', if (inPunch) 'retailerId': 456},
                    {'id': 102, 'status': 'EOD'},
                  ],
                },
              ),
            ),
          ),
        );
        final day = await AttendanceRepositoryImpl(
          AttendanceRemoteDatasource(dio),
        ).getToday();
        expect(day.retailerId, 456);
      },
    );
  }
  for (final attendanceId in <int?>[101, null]) {
    test('today preserves attendance ID $attendanceId from punches', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                'date': '2026-12-07',
                'status': attendanceId == null ? null : 'P',
                'punches': [
                  if (attendanceId != null) {'id': attendanceId, 'status': 'P'},
                ],
              },
            ),
          ),
        ),
      );

      final day = await AttendanceRepositoryImpl(
        AttendanceRemoteDatasource(dio),
      ).getToday();
      expect(day.attendanceId, attendanceId);
      expect(day.retailerId, isNull);
    });
  }

  test(
    'promoter picker reads retailer fields from the assigned shops API',
    () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.path, 'attendance/user/shops/');
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: [
                  {
                    'retailerId': 33266,
                    'retailerName': 'Example store',
                    'address': null,
                    'latitude': null,
                    'longitude': null,
                  },
                ],
              ),
            );
          },
        ),
      );

      final shops = await AttendanceRemoteDatasource(dio).getPromoterShops();
      expect(shops, [(id: 33266, name: 'Example store')]);
    },
  );

  test('SO picker continues to read beat fields from the beats API', () async {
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
                {'beatId': 192, 'beatName': 'Example beat'},
              ],
            ),
          );
        },
      ),
    );

    final beats = await AttendanceRemoteDatasource(dio).getBeats();
    expect(beats, [(id: 192, name: 'Example beat')]);
  });

  test('promoter punch sends retailer and selfie without a beat', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.path, 'attendance/user/punch/');
          final form = options.data as FormData;
          final fields = Map.fromEntries(form.fields);
          expect(fields['status'], 'P');
          expect(fields['retailerId'], '33266');
          expect(fields['accuracy'], '0.0');
          expect(fields.containsKey('beatId'), isFalse);
          expect(form.files.single.key, 'imgpath');
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 201,
              data: {'result': 'DONE', 'punch': {}},
            ),
          );
        },
      ),
    );

    await AttendanceRemoteDatasource(dio).punch(
      status: 'P',
      personId: 100,
      retailerId: 33266,
      latitude: 30.7,
      longitude: 76.7,
      accuracy: 0,
      selfie: MultipartFile.fromBytes([1, 2, 3], filename: 'selfie.jpg'),
    );
  });
}
