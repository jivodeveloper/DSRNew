import 'package:jivodsr/features/attendance/domain/entities/attendance_day.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_month.dart';

abstract interface class AttendanceRepository {
  Future<List<({int id, String name})>> getBeats();
  Future<List<({int id, String name})>> getPromoterShops();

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
  });

  Future<AttendanceDay> getToday();
  Future<AttendanceMonth> getMonth();
}
