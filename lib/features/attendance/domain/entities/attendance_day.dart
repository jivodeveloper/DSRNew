import 'package:jivodsr/features/attendance/domain/entities/attendance_status.dart';

class AttendanceDay {
  const AttendanceDay({
    required this.date,
    this.attendanceId,
    this.retailerId,
    this.status,
    this.punchIn,
    this.punchOut,
    this.remark,
    this.worked,
  });

  final DateTime date;
  final int? attendanceId;
  final int? retailerId;
  final AttendanceStatus? status;
  final DateTime? punchIn;
  final DateTime? punchOut;
  final String? remark;
  final Duration? worked;
  bool get isMarked => status != null;
  bool get isPunchedOut => punchOut != null;
  bool get isPresent =>
      status == AttendanceStatus.present || status == AttendanceStatus.halfDay;
  bool get canRecordPromoterSales => isPresent && (retailerId ?? 0) > 0;

  Duration? get work {
    final start = punchIn;
    if (start == null) return null;
    return (punchOut ?? DateTime.now()).difference(start);
  }
}
