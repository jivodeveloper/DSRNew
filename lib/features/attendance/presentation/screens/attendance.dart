import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_day.dart';
import 'package:jivodsr/features/attendance/presentation/providers/attendance_providers.dart';
import 'package:jivodsr/features/attendance/presentation/widgets/today_card.dart';

class AttendanceScreen extends ConsumerWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final monthAsync = ref.watch(attendanceMonthProvider);

    return monthAsync.when(
      data: (month) {
        final now = DateTime.now();
        // No row for today yet → an empty day, so the card shows "Not marked".
        final today =
            month.dayFor(now) ?? AttendanceDay(date: DateUtils.dateOnly(now));
        
        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            TodayCard(
              day: today,
              onPunchOut: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Punch out is coming soon')),
              ),
            ),
          ],
        );
      },
      error: (error, _) => Center(child: Text('Error: $error')),
      loading: () => const Center(child: CircularProgressIndicator()),
    );
  }
}
