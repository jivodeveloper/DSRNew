import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:jivodsr/core/router/routes.dart';
import 'package:jivodsr/features/attendance/presentation/providers/attendance_providers.dart';
import 'package:jivodsr/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:jivodsr/features/salesentry/presentation/screens/promotersalesentry.dart';
import 'package:jivodsr/features/salesentry/presentation/providers/sales_refresh_provider.dart';
import 'package:jivodsr/features/shops/presentation/screens/shops.dart';

/// The sales destination follows the signed-in employee's person type.
class SalesWorkspace extends ConsumerWidget {
  const SalesWorkspace({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(userDetailsProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, stackTrace) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Unable to load your account details.'),
                TextButton(
                  onPressed: () => ref.invalidate(userDetailsProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (details) =>
              details.isPromoter ? const _PromoterWorkspace() : const Shops(),
        );
  }
}

class _PromoterWorkspace extends ConsumerWidget {
  const _PromoterWorkspace();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(attendanceTodayProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Unable to check today’s attendance.'),
                TextButton(
                  onPressed: () => ref.invalidate(attendanceTodayProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (attendance) {
            if (attendance.canRecordPromoterSales) {
              return PromoterSalesentry(
                key: ValueKey((
                  attendance.date,
                  attendance.retailerId,
                  ref.watch(promoterSalesRefreshProvider),
                )),
              );
            }
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.event_available_outlined, size: 40),
                    const SizedBox(height: 16),
                    Text(
                      attendance.isPresent
                          ? 'No shop is saved for today’s attendance. Check your attendance before entering sales.'
                          : 'Mark your attendance and select your shop before entering sales.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.go(Routes.attendance),
                      child: const Text('Go to attendance'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
  }
}
