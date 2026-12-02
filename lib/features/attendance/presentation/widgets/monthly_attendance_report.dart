import 'package:flutter/material.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/core/theme/app_text_styles.dart';
import 'package:jivodsr/core/utils/extensions.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_month.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_status.dart';
import 'package:jivodsr/features/attendance/presentation/widgets/attendance_status_style.dart';
import 'package:jivodsr/features/attendance/presentation/widgets/attendance_summary.dart';

class MonthlyAttendanceReport extends StatelessWidget {
  const MonthlyAttendanceReport({super.key, required this.month});

  final AttendanceMonth month;

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(month.year, month.month);
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    final offset = firstDay.weekday - 1; // Monday is the first column.
    final cellCount = ((offset + daysInMonth + 6) ~/ 7) * 7;
    final today = DateUtils.dateOnly(DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AttendanceSummary(month: month),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    for (final label in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                      Expanded(
                        child: Center(
                          child: Text(label, style: AppTextStyles.caption),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: cellCount,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                  ),
                  itemBuilder: (context, index) {
                    final dayNumber = index - offset + 1;

                    if (dayNumber < 1 || dayNumber > daysInMonth) {
                      return const SizedBox.shrink();
                    }

                    final date = DateTime(month.year, month.month, dayNumber);

                    return _DayCell(
                      day: dayNumber,
                      status: month.dayFor(date)?.status,
                      isToday: date == today,
                      isFuture: date.isAfter(today),
                      onTap: () => _showDetails(context, date),
                    );
                  },
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 10),
                // Wrap(
                //   spacing: 14,
                //   runSpacing: 6,
                //   alignment: WrapAlignment.center,
                //   children: [
                //     for (final status in AttendanceStatus.values)
                //       _LegendItem(status: status),
                //   ],
                // ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showDetails(BuildContext context, DateTime date) {
    final record = month.dayFor(date);
    final status = record?.status;
    final remark = record?.remark;
    final punchIn = record?.punchIn;
    final punchOut = record?.punchOut;
    final worked =
        punchIn != null && punchOut != null && !punchOut.isBefore(punchIn)
        ? punchOut.difference(punchIn)
        : null;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${date.weekdayName}, ${date.dMMMy}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),

                if (status != null)
                  Align(alignment: Alignment.centerLeft, child: status.pill)
                else
                  const Text('No attendance marked for this date.'),

                const SizedBox(height: 20),
                _detailRow('Punch in', punchIn?.hhmm ?? '--:--'),
                _detailRow('Punch out', punchOut?.hhmm ?? '--:--'),
                _detailRow('Worked', worked?.hm ?? '--'),

                if (remark != null && remark.trim().isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Remark',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(remark),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.status,
    required this.isToday,
    required this.isFuture,
    required this.onTap,
  });

  final int day;
  final AttendanceStatus? status;
  final bool isToday;
  final bool isFuture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = this.status;

    final Color textColor;
    if (status != null) {
      textColor = status.fg;
    } else if (isFuture) {
      textColor = AppColors.textFaint;
    } else {
      textColor = AppColors.textPrimary;
    }

    return Material(
      color: status?.bg ?? Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: isToday
            ? const BorderSide(color: AppColors.textPrimary, width: 1.5)
            : BorderSide.none,
      ),
      child: InkWell(
        // Nothing to show for days that haven't happened yet.
        onTap: isFuture ? null : onTap,
        child: Center(
          child: Text(
            '$day',
            style: AppTextStyles.label.copyWith(
              color: textColor,
              fontWeight: status != null || isToday
                  ? FontWeight.w600
                  : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

// Kept for the legend that is commented out above.
// ignore: unused_element
class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.status});

  final AttendanceStatus status;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: status.fg, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(status.label, style: AppTextStyles.caption),
      ],
    );
  }
}
