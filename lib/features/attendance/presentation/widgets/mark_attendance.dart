import 'package:flutter/material.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/core/theme/app_text_styles.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_status.dart';
import 'package:jivodsr/features/attendance/presentation/widgets/attendance_status_style.dart';

class MarkAttendanceCard extends StatelessWidget {
  const MarkAttendanceCard({
    super.key,
    required this.current,
    required this.isEnabled,
    required this.onSelect,
    this.isSubmitting = false,
  });

  /// Today's status, or null if not marked yet.
  final AttendanceStatus? current;

  /// Decides if a tile can be tapped (the screen owns this rule).
  final bool Function(AttendanceStatus status) isEnabled;

  final ValueChanged<AttendanceStatus> onSelect;
  final bool isSubmitting;

  @override
  Widget build(BuildContext context) {
    final current = this.current;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Mark attendance', style: AppTextStyles.cardTitle),
            const SizedBox(height: 2),
            // Text(
            //   current == null
            //       ? 'Choose today\'s status'
            //       : 'Marked as ${current.label}',
            //   style: AppTextStyles.caption,
            // ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _tile(AttendanceStatus.present)),
                const SizedBox(width: 10),
                Expanded(child: _tile(AttendanceStatus.halfDay)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _tile(AttendanceStatus.absent)),
                const SizedBox(width: 10),
                Expanded(child: _tile(AttendanceStatus.weekOff)),
              ],
            ),
            if (isSubmitting) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: const LinearProgressIndicator(minHeight: 3),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tile(AttendanceStatus status) {
    return _StatusTile(
      status: status,
      selected: current == status,
      onTap: isEnabled(status) ? () => onSelect(status) : null,
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    required this.status,
    required this.selected,
    required this.onTap,
  });

  final AttendanceStatus status;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;

    return Opacity(
      // Fade tiles that can't be tapped, but keep the selected one bright.
      opacity: enabled || selected ? 1 : 0.45,
      child: Material(
        color: selected ? status.bg : AppColors.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? status.border : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.card : status.bg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(status.icon, size: 18, color: status.fg),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    status.label,
                    style: AppTextStyles.label.copyWith(
                      color: selected ? status.fg : null,
                      fontWeight: selected ? FontWeight.w600 : null,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle, size: 18, color: status.fg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
