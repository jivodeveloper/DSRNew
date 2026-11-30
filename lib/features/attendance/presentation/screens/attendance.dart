import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/core/utils/location_service.dart';
import 'package:jivodsr/core/widgets/segmented_switch.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_day.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_status.dart';
import 'package:jivodsr/features/attendance/presentation/providers/attendance_providers.dart';
import 'package:jivodsr/features/attendance/presentation/widgets/attendance_assignment_sheet.dart';
import 'package:jivodsr/features/attendance/presentation/widgets/mark_attendance.dart';
import 'package:jivodsr/features/attendance/presentation/widgets/monthly_attendance_report.dart';
import 'package:jivodsr/features/attendance/presentation/widgets/today_card.dart';
import 'package:jivodsr/features/dashboard/presentation/providers/dashboard_provider.dart';

enum _AttendanceTab {
  today('Today'),
  monthly('Monthly report');

  const _AttendanceTab(this.label);
  final String label;
}

class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key});

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen> {
  _AttendanceTab _tab = _AttendanceTab.today;
  bool _isSubmitting = false;
  
  bool _canMark(AttendanceDay today, AttendanceStatus status) {
    if (_isSubmitting) return false;

    if (today.status == AttendanceStatus.absent ||
        today.status == AttendanceStatus.weekOff) {
      return false;
    }

    if (today.punchIn != null && status == AttendanceStatus.present) {
      return false;
    }

    if (today.status == AttendanceStatus.present &&
        (status == AttendanceStatus.absent ||
            status == AttendanceStatus.weekOff)) {
      return false;
    }

    return true;
  }

  Future<int?> _pickBeat({bool promoter = false}) async {
    try {
      final repository = ref.read(attendanceRepositoryProvider);
      final beats = promoter
          ? await repository.getPromoterShops()
          : await repository.getBeats();

      if (!mounted) return null;

      if (beats.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              promoter
                  ? 'No shops assigned to you.'
                  : 'No beats assigned to you.',
            ),
          ),
        );
        return null;
      }

      return await showModalBottomSheet<int>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        backgroundColor: AppColors.background,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        clipBehavior: Clip.antiAlias,
        builder: (sheetContext) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: FractionallySizedBox(
            heightFactor: 0.8,
            child: AttendanceAssignmentSheet(
              options: beats,
              promoter: promoter,
            ),
          ),
        ),
      );
    } on DioException catch (error) {
      if (!mounted) return null;

      final data = error.response?.data;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            data is Map && data['detail'] is String
                ? data['detail'] as String
                : promoter
                ? 'Unable to load assigned shops. Please try again.'
                : 'Unable to load beats. Please try again.',
          ),
        ),
      );
      return null;
    }
  }

  Future<void> _submitAttendance(AttendanceStatus status) async {
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
      final user = await ref.read(userDetailsProvider.future);
      if (!mounted) return;

      final personId = user.personId;

      if (personId == null) {
        throw Exception('Your account has no employee profile.');
      }

      if (!user.enabledFeatures.contains('attendance')) {
        throw Exception('Attendance is not enabled for your account.');
      }

      final mode = user.fieldMode;

      if (mode == 'web') {
        throw Exception('Your account cannot mark attendance from the app.');
      }

      if (mode != 'beat' && mode != 'direct_shop' && mode != 'punch_only') {
        throw Exception('Your attendance mode is unavailable.');
      }

      int? beatId;
      int? retailerId;
      String? selfiePath;

      if (status == AttendanceStatus.present) {
        if (mode == 'beat') {
          beatId = await _pickBeat();
          if (!mounted || beatId == null) return;
        } else if (mode == 'direct_shop') {
          retailerId = await _pickBeat(promoter: true);
          if (!mounted || retailerId == null) return;

          final selfie = await ImagePicker().pickImage(
            source: ImageSource.camera,
            preferredCameraDevice: CameraDevice.front,
            maxWidth: 1600,
            maxHeight: 1600,
            imageQuality: 80,
            requestFullMetadata: false,
          );
          if (!mounted || selfie == null) return;

          if (await selfie.length() > 5 * 1024 * 1024) {
            throw Exception(
              'Selfie must be 5 MB or smaller. Please retake it.',
            );
          }
          if (!mounted) return;
          selfiePath = selfie.path;
        }
      } else {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Confirm attendance'),
            content: Text(
              'Are you sure you want to mark today as ${status.label}?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Yes'),
              ),
            ],
          ),
        );

        if (!mounted || confirmed != true) return;
      }

      final position = await LocationService.currentPosition();
      if (!mounted) return;

      await ref
          .read(attendanceRepositoryProvider)
          .punch(
            status: status.code,
            personId: personId,
            latitude: position.latitude,
            longitude: position.longitude,
            accuracy: position.accuracy,
            beatId: beatId,
            retailerId: retailerId,
            selfiePath: selfiePath,
          );

      if (!mounted) return;

      ref.invalidate(attendanceTodayProvider);
      ref.invalidate(attendanceMonthProvider);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Attendance marked as ${status.label}.')),
      );
    } on DioException catch (error) {
      if (!mounted) return;

      final data = error.response?.data;
      final String message;

      if (error.response == null || (error.response?.statusCode ?? 0) >= 500) {
        message =
            'Attendance could not be confirmed. Check today’s records '
            'before submitting again.';
      } else if (data is Map && data['detail'] is String) {
        message = data['detail'] as String;
      } else {
        message = data?.toString() ?? 'Attendance request failed.';
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _refreshAttendance() async {
    if (_isSubmitting) return;

    try {
      await Future.wait([
        ref.refresh(attendanceTodayProvider.future),
        ref.refresh(attendanceMonthProvider.future),
      ]);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to refresh attendance. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final monthAsync = ref.watch(attendanceMonthProvider);
    final todayAsync = ref.watch(attendanceTodayProvider);

    if (todayAsync.isLoading && !todayAsync.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    if (todayAsync.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Unable to load today\'s attendance'),
            TextButton(
              onPressed: () {
                ref.invalidate(attendanceTodayProvider);
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    final today = todayAsync.requireValue;

    return monthAsync.when(
      data: (month) {
        return RefreshIndicator(
          onRefresh: _refreshAttendance,
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              SegmentedSwitch<_AttendanceTab>(
                options: {
                  for (final tab in _AttendanceTab.values) tab: tab.label,
                },
                selected: _tab,
                onChanged: (tab) {
                  setState(() => _tab = tab);
                },
              ),
              const SizedBox(height: 12),
              if (_tab == _AttendanceTab.today) ...[
                MarkAttendanceCard(
                  current: today.status,
                  isSubmitting: _isSubmitting,
                  isEnabled: (status) => _canMark(today, status),
                  onSelect: _submitAttendance,
                ),
                const SizedBox(height: 12),
                TodayCard(
                  day: today,
                  onPunchOut: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Punch out is coming soon')),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (_tab == _AttendanceTab.monthly)
                MonthlyAttendanceReport(month: month),
            ],
          ),
        );
      },
      error: (error, _) => Center(child: Text('Error: $error')),
      loading: () => const Center(child: CircularProgressIndicator()),
    );
  }
}
