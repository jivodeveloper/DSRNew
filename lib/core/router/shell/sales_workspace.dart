import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:jivodsr/features/salesentry/presentation/screens/salesentry.dart';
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
              details.isPromoter ? const Salesentry() : const Shops(),
        );
  }
}
