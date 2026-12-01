import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/distributor.dart';
import 'package:jivodsr/features/distributorStock/opening/presentation/provider/ope_stock_provider.dart';

class Distributorscreen extends ConsumerStatefulWidget {
  const Distributorscreen({super.key});

  @override
  ConsumerState<Distributorscreen> createState() => _DistributorscreenState();
}

class _DistributorscreenState extends ConsumerState<Distributorscreen> {
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final provider = allDistributors(_page);
    final distributors = ref.watch(provider);

    return Scaffold(
      appBar: AppBar(title: const Text('Distributors')),
      body: distributors.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_outlined, size: 40),
                const SizedBox(height: 12),
                Text(
                  error is AppException
                      ? error.message
                      : 'Unable to load distributors. Please try again.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => ref.invalidate(provider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (result) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${result.count} distributors',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => ref.refresh(provider.future),
                    child: result.results.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'No distributors found.',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            key: ValueKey(_page),
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: result.results.length,
                            separatorBuilder: (_, index) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) => _DistributorCard(
                              distributor: result.results[index],
                            ),
                          ),
                  ),
                ),
                if (_page > 1 || result.hasNextPage) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      OutlinedButton(
                        onPressed: _page > 1
                            ? () => setState(() => _page--)
                            : null,
                        child: const Text('Previous'),
                      ),
                      Text('Page $_page'),
                      FilledButton(
                        onPressed: result.hasNextPage
                            ? () => setState(() => _page++)
                            : null,
                        child: const Text('Next'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DistributorCard extends StatelessWidget {
  const _DistributorCard({required this.distributor});

  final Distributor distributor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final details = [
      distributor.label,
      distributor.state,
    ].whereType<String>().where((value) => value.trim().isNotEmpty).join(' · ');

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.store_outlined, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(distributor.name, style: theme.textTheme.titleMedium),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(details, style: theme.textTheme.bodyMedium),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        distributor.stockLocked
                            ? Icons.lock_outline
                            : Icons.lock_open_outlined,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          distributor.stockLocked
                              ? 'Stock locked'
                              : 'Stock unlocked',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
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
