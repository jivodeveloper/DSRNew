import 'package:flutter/material.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/core/theme/app_text_styles.dart';
import 'package:jivodsr/core/utils/extensions.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_month.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_status.dart';
import 'package:jivodsr/features/attendance/presentation/widgets/attendance_status_style.dart';

class AttendanceSummary extends StatelessWidget {
  const AttendanceSummary({super.key, required this.month});

  final AttendanceMonth month;

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(month.year, month.month);
    final percent = (month.percentage * 100).round();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${firstDay.monthName} ${firstDay.year}',
                        style: AppTextStyles.cardTitle,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${month.workingDays} working days',
                        style: AppTextStyles.caption,
                      ),
                      
                    ],
                  ),
                ),
                Text(
                  '$percent%',
                  style: AppTextStyles.bigNumber.copyWith(
                    color: AppColors.presentFg,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: month.percentage,
                minHeight: 6,
                backgroundColor: AppColors.barTrack,
                color: AppColors.barFill,
              ),
            ),
            const SizedBox(height: 16),
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _Stat(
                      label: 'Present',
                      count: month.presentCount,
                      status: AttendanceStatus.present,
                    ),
                  ),
                  const VerticalDivider(width: 1, color: AppColors.border),
                  Expanded(
                    child: _Stat(
                      label: 'Half day',
                      count: month.halfDayCount,
                      status: AttendanceStatus.halfDay,
                    ),
                  ),
                  const VerticalDivider(width: 1, color: AppColors.border),
                  Expanded(
                    child: _Stat(
                      label: 'Absent',
                      count: month.absentCount,
                      status: AttendanceStatus.absent,
                    ),
                  ),
                  const VerticalDivider(width: 1, color: AppColors.border),
                  Expanded(
                    child: _Stat(
                      label: 'Off',
                      count: month.offCount,
                      status: AttendanceStatus.weekOff,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.count, required this.status});

  final String label;
  final int count;
  final AttendanceStatus status;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: status.fg,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: AppTextStyles.bigNumber.copyWith(fontSize: 18),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTextStyles.caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
