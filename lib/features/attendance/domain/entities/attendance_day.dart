import 'package:jivodsr/features/attendance/domain/entities/attendance_status.dart';

class AttendanceDay {
  const AttendanceDay({
    required this.date,
    this.attendanceId,
    this.status,
    this.punchIn,
    this.punchOut,
    this.remark,
    this.worked,
  });

  final DateTime date;
  final int? attendanceId;
  final AttendanceStatus? status;
  final DateTime? punchIn;
  final DateTime? punchOut;
  final String? remark;
  final Duration? worked;
  bool get isMarked => status != null;
  bool get isPunchedOut => punchOut != null;

  Duration? get work {
    final start = punchIn;
    if (start == null) return null;
    return (punchOut ?? DateTime.now()).difference(start);
  }
}
