import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/core/theme/app_text_styles.dart';
import 'package:jivodsr/core/widgets/segmented_switch.dart';
import 'package:jivodsr/features/dashboard/domain/entities/dashboard_progress.dart';
import 'package:jivodsr/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:jivodsr/features/dashboard/presentation/widget/progress_row.dart';

class ProgressCard extends ConsumerStatefulWidget {
  const ProgressCard({super.key});

  @override
  ConsumerState<ProgressCard> createState() => _ProgressCardState();
}

class _ProgressCardState extends ConsumerState<ProgressCard> {
  ProgressPeriod _period = ProgressPeriod.today;

  @override
  Widget build(BuildContext context) {
    final detailsAsync = ref.watch(userDetailsProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.trending_up,
                  size: 20,
                  color: AppColors.violet,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _period == ProgressPeriod.today
                        ? "Today's progress"
                        : 'Monthly progress',
                    style: AppTextStyles.cardTitle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SegmentedSwitch<ProgressPeriod>(
              options: {
                for (final period in ProgressPeriod.values)
                  period: period.label,
              },
              selected: _period,
              onChanged: (period) {
                setState(() => _period = period);
              },
            ),
            const SizedBox(height: 12),

            if (_period == ProgressPeriod.month)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Monthly progress is not connected yet.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.secondary,
                ),
              )
            else
              detailsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, stackTrace) => Column(
                  children: [
                    const Text('Unable to load today’s progress.'),
                    TextButton(
                      onPressed: () {
                        ref.invalidate(userDetailsProvider);
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
                data: (details) => Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      ProgressRow(
                        title: 'Shops covered',
                        subtitle: details.totalShops == null
                            ? '${details.shopsCovered ?? 0} covered'
                            : '${details.shopsCovered ?? 0} out of ${details.totalShops}',
                        progress:
                            details.totalShops != null &&
                                details.totalShops! > 0
                            ? ((details.shopsCovered ?? 0) /
                                      details.totalShops!)
                                  .clamp(0.0, 1.0)
                                  .toDouble()
                            : null,
                      ),
                      const Divider(),
                      ProgressRow(
                        title: 'Productive calls',
                        subtitle: details.shopsProductive == null
                            ? 'Unavailable'
                            : '${details.shopsProductive} so far',
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
  