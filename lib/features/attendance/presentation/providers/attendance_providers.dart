import 'package:jivodsr/features/attendance/data/datasources/attendance_remote_datasource.dart';
import 'package:jivodsr/features/attendance/data/repositories/attendance_repository_impl.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_day.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_month.dart';
import 'package:jivodsr/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_controller.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/core/network/dio_client.dart';

final attendanceMonthProvider = FutureProvider.autoDispose<AttendanceMonth>((
  ref,
) async {
  final authStatus = ref.watch(authControllerProvider);
  if (authStatus != AuthStatus.authenticated) {
    throw const UnauthorizedException();
  }

  return ref.watch(attendanceRepositoryProvider).getMonth();
});

final attendanceRemoteDatasourceProvider = Provider<AttendanceRemoteDatasource>(
  (ref) {
    return AttendanceRemoteDatasource(ref.watch(dioProvider));
  },
);

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return AttendanceRepositoryImpl(
    ref.watch(attendanceRemoteDatasourceProvider),
  );
});

final attendanceTodayProvider = FutureProvider.autoDispose<AttendanceDay>((
  ref,
) async {
  final authStatus = ref.watch(authControllerProvider);

  if (authStatus != AuthStatus.authenticated) {
    throw const UnauthorizedException();
  }
  return ref.watch(attendanceRepositoryProvider).getToday();
});
