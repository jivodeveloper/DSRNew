import 'package:dio/dio.dart';
import 'package:jivodsr/features/attendance/data/datasources/attendance_remote_datasource.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_day.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_month.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_status.dart';
import 'package:jivodsr/features/attendance/domain/repositories/attendance_repository.dart';

class AttendanceRepositoryImpl implements AttendanceRepository {
  AttendanceRepositoryImpl(this._remote);

  final AttendanceRemoteDatasource _remote;

  @override
  Future<List<({int id, String name})>> getBeats() {
    return _remote.getBeats();
  }

  @override
  Future<List<({int id, String name})>> getPromoterShops() {
    return _remote.getPromoterShops();
  }

  @override
  Future<void> punch({
    required String status,
    required int personId,
    required double latitude,
    required double longitude,
    required double accuracy,
    int? beatId,
    int? retailerId,
    String? selfiePath,
    String? address,
  }) async {
    final selfie = selfiePath == null
        ? null
        : await MultipartFile.fromFile(selfiePath);

    await _remote.punch(
      status: status,
      personId: personId,
      latitude: latitude,
      longitude: longitude,
      accuracy: accuracy,
      beatId: beatId,
      retailerId: retailerId,
      selfie: selfie,
      address: address,
    );
  }

  @override
  Future<AttendanceDay> getToday() async {
    final json = await _remote.getToday();
    DateTime? parseTime(Object? value) {
      return value == null ? null : DateTime.parse(value as String).toLocal();
    }

    final punches = json['punches'] as List? ?? [];
    final codes = punches.map((punch) => (punch as Map)['status']).toSet();

    final status = switch (json['status']) {
      'P' => AttendanceStatus.present,
      'HD' => AttendanceStatus.halfDay,
      'A' => AttendanceStatus.absent,
      'WO' => AttendanceStatus.weekOff,
      'H' => AttendanceStatus.holiday,
      'NOON' || 'EOD' =>
        codes.contains('HD')
            ? AttendanceStatus.halfDay
            : codes.contains('P')
            ? AttendanceStatus.present
            : null,
      _ => null,
    };

    final minutes = json['workedMinutes'] as num?;

    return AttendanceDay(
      date: DateTime.parse(json['date'] as String),
      attendanceId: punches
          .map((punch) => (punch as Map)['id'])
          .whereType<num>()
          .map((id) => id.toInt())
          .firstOrNull,
      retailerId:
          (json['retailerId'] as num?)?.toInt() ??
          punches
              .whereType<Map>()
              .where(
                (punch) => punch['status'] == 'P' || punch['status'] == 'HD',
              )
              .map((punch) => punch['retailerId'] ?? punch['retailer'])
              .whereType<num>()
              .map((id) => id.toInt())
              .firstOrNull,
      status: status,
      punchIn: parseTime(json['punchIn']),
      punchOut: parseTime(json['punchOut']),
      worked: minutes == null ? null : Duration(minutes: minutes.toInt()),
    );
  }

  @override
  Future<AttendanceMonth> getMonth() async {
    final json = await _remote.getMonth();
    final start = DateTime.parse(json['fromDate'] as String);
    final days = (json['days'] as List)
        .map((item) {
          final day = item as Map<String, dynamic>;
          // The month API resolves corrections and attendance-day status itself.
          final status = switch (day['status']) {
            'P' => AttendanceStatus.present,
            'HD' => AttendanceStatus.halfDay,
            'A' => AttendanceStatus.absent,
            'WO' => AttendanceStatus.weekOff,
            'H' => AttendanceStatus.holiday,
            _ => null,
          };
          DateTime? parseTime(Object? value) =>
              value == null ? null : DateTime.parse(value as String).toLocal();
          final minutes = day['workedMinutes'] as num?;

          return AttendanceDay(
            date: DateTime.parse(day['date'] as String),
            status: status,
            punchIn: parseTime(day['punchIn']),
            punchOut: parseTime(day['punchOut']),
            worked: minutes == null ? null : Duration(minutes: minutes.toInt()),
            remark: day['comment'] as String?,
          );
        })
        .toList(growable: false);

    return AttendanceMonth(
      year: start.year,
      month: start.month,
      days: List.unmodifiable(days),
    );
  }
}
