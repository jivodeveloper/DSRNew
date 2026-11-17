import 'package:flutter/material.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/core/theme/app_text_styles.dart';
import 'package:jivodsr/core/utils/extensions.dart';
import 'package:jivodsr/core/widgets/status_pill.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_day.dart';
import 'package:jivodsr/features/attendance/presentation/widgets/attendance_status_style.dart';

/// Today's attendance: date, status, punch times and the Punch out button.
class TodayCard extends StatelessWidget {
  const TodayCard({super.key, required this.day, required this.onPunchOut});

  final AttendanceDay day;
  final VoidCallback onPunchOut;

  @override
  Widget build(BuildContext context) {
    final punchIn = day.punchIn;
    final punchOut = day.punchOut;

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
                  child: Text(
                    '${day.date.weekdayName}, ${day.date.dMMMy}',
                    style: AppTextStyles.secondary,
                  ),
                ),
                day.status?.pill ??
                    const StatusPill(
                      label: 'Not marked',
                      icon: Icons.schedule,
                      tone: PillTone.warn,
                    ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: _TimeCell(label: 'Punch in', value: punchIn?.hhmm),
                    ),
                    const VerticalDivider(width: 1, color: AppColors.border),
                    Expanded(
                      child: _TimeCell(
                        label: 'Punch out',
                        value: punchOut?.hhmm,
                      ),
                    ),
                    const VerticalDivider(width: 1, color: AppColors.border),
                    Expanded(
                      child: _TimeCell(label: 'Worked', value: day.worked?.hm),
                    ),
                  ],
                ),
              ),
            ),
            // Only while punched in and not yet punched out.
            if (punchIn != null && punchOut == null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onPunchOut,
                icon: const Icon(Icons.logout, size: 20),
                label: const Text('Punch out'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: AppTextStyles.label,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One column of the times box: a small label over a big value.
class _TimeCell extends StatelessWidget {
  const _TimeCell({required this.label, required this.value});

  final String label;

  /// null → shows "--:--" in a faint colour.
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        children: [
          Text(label, style: AppTextStyles.caption),
          const SizedBox(height: 2),
          Text(
            value ?? '--:--',
            style: AppTextStyles.bigNumber.copyWith(
              fontSize: 16,
              color: value == null ? AppColors.textFaint : null,
            ),
          ),
        ],
      ),
    );
  }
}
