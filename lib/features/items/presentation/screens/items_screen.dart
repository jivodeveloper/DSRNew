import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/core/theme/app_text_styles.dart';
import 'package:jivodsr/core/widgets/tone_icon.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/presentation/providers/items_providers.dart';

class ItemsScreen extends ConsumerStatefulWidget {
  const ItemsScreen({super.key, this.itemFooterBuilder});

  /// Optional extra content shown at the bottom of each item card
  /// (e.g. a quantity input on the distributor stock page).
  final Widget Function(CatalogItem item)? itemFooterBuilder;

  @override
  ConsumerState<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends ConsumerState<ItemsScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMoreIfNeeded);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _loadMoreIfNeeded() {
    if (!mounted || !_scrollController.hasClients) return;
    final current = ref.read(itemsListProvider).asData?.value;
    if (current == null || current.loadMoreError != null) return;
    if (_scrollController.position.extentAfter < 300) {
      ref.read(itemsListProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(itemsListProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
          child: _buildCategoryFilter(),
        ),
        Expanded(
          child: items.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => _Message(
              icon: Icons.wifi_off_rounded,
              title: 'Unable to load items',
              description: _errorMessage(error),
              onRetry: () => ref.invalidate(itemsListProvider),
            ),
            data: (result) {
              // Also load another page when the first page does not fill the screen.
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => _loadMoreIfNeeded(),
              );
              return Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      ref.watch(itemsCategoryFilterProvider) == null
                          ? 'All items'
                          : 'Filtered items',
                      style: AppTextStyles.cardTitle,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${result.items.length} of ${result.count} items',
                      style: AppTextStyles.secondary,
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: () => ref.refresh(itemsListProvider.future),
                        child: result.items.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: const [
                                  _Message(
                                    icon: Icons.search_off_rounded,
                                    title: 'No items found',
                                    description: 'Try another category or pull down to refresh.',
                                  ),
                                ],
                              )
                            : ListView.separated(
                                controller: _scrollController,
                                physics: const AlwaysScrollableScrollPhysics(),
                                itemCount: result.items.length + 1,
                                separatorBuilder: (_, index) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  if (index < result.items.length) {
                                    final item = result.items[index];
                                    return _ItemCard(
                                      item: item,
                                      footer: widget.itemFooterBuilder?.call(
                                        item,
                                      ),
                                    );
                                  }
                                  if (result.loadMoreError != null) {
                                    return Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        children: [
                                          Text(
                                            'Couldn’t load more items. ${_errorMessage(result.loadMoreError!)}',
                                            textAlign: TextAlign.center,
                                            style: AppTextStyles.secondary,
                                          ),
                                          TextButton(
                                            onPressed: () => ref
                                                .read(
                                                  itemsListProvider.notifier,
                                                )
                                                .loadMore(),
                                            child: const Text('Retry'),
                                          ),
                                        ],
                                      ),
                                    );
                                  }
                                  if (result.hasNext) {
                                    return const Padding(
                                      padding: EdgeInsets.all(16),
                                      child: Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    );
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Text(
                                      'All items loaded',
                                      textAlign: TextAlign.center,
                                      style: AppTextStyles.caption,
                                    ),
                                  );
                                },
                              ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryFilter() {
    final categoryId = ref.watch(itemsCategoryFilterProvider);
    final categories = ref.watch(itemCategoriesProvider);
    final requiresCategory = ref.watch(itemsRequireCategoryProvider);
    final options = categories.asData?.value;
    if (requiresCategory &&
        categoryId == null &&
        options != null &&
        options.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || ref.read(itemsCategoryFilterProvider) != null) return;
        _selectCategory(options.first.id);
      });
    }
    return categories.when(
      loading: () => const LinearProgressIndicator(),
      error: (error, _) => Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          const Text('Unable to load category filters'),
          TextButton(
            onPressed: () => ref.invalidate(itemCategoriesProvider),
            child: const Text('Retry filters'),
          ),
          if (categoryId != null && !requiresCategory)
            TextButton(
              onPressed: () => _selectCategory(null),
              child: const Text('Clear filter'),
            ),
        ],
      ),
      data: (options) => DropdownButtonFormField<int?>(
        key: ValueKey(categoryId),
        initialValue: categoryId,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: 'Category filter',
          prefixIcon: const Icon(Icons.tune_rounded),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        items: [
          if (!requiresCategory)
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('All categories'),
            ),
          for (final category in options)
            DropdownMenuItem<int?>(
              value: category.id,
              child: Text(category.name, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: _selectCategory,
      ),
    );
  }

  void _selectCategory(int? categoryId) {
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    ref.read(itemsCategoryFilterProvider.notifier).select(categoryId);
  }

  String _errorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['detail'] is String) {
        return data['detail'] as String;
      }
    }
    return 'Please check your connection and try again.';
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item, this.footer});

  final CatalogItem item;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final description = [
      item.groupName,
      item.unitName,
    ].whereType<String>().where((text) => text.trim().isNotEmpty).join(' · ');

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ToneIcon(tone: toneFor(item.id), icon: _iconFor(item)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, style: AppTextStyles.label),
                      if (description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(description, style: AppTextStyles.caption),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                Text(
                  item.price == null ? 'Price unavailable' : '₹${item.price}',
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.activeFg,
                  ),
                ),
                if (item.mrp != null)
                  Text('MRP ₹${item.mrp}', style: AppTextStyles.secondary),
              ],
            ),
            if (item.code != null && item.code!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Code: ${item.code}', style: AppTextStyles.caption),
            ],
            if (footer != null) ...[const SizedBox(height: 12), footer!],
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.description,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.textMuted),
            const SizedBox(height: 14),
            Text(
              title,
              style: AppTextStyles.cardTitle,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: AppTextStyles.secondary,
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ],
        ),
      ),
    );
  }
}

/// Picks an icon that hints at what the item is, based on its name/group.
IconData _iconFor(CatalogItem item) {
  final text = '${item.name} ${item.groupName ?? ''}'.toLowerCase();
  bool has(List<String> words) => words.any(text.contains);

  if (has(['ghee', 'butter'])) return Icons.soup_kitchen_rounded;
  if (has(['oil', 'coldpress', 'cold press', 'mustard', 'soyabean'])) {
    return Icons.water_drop_rounded;
  }
  if (has(['tin', 'can', 'jar'])) return Icons.propane_tank_rounded;
  if (has(['pack', 'combo', 'box', 'case', '+'])) {
    return Icons.card_giftcard_rounded;
  }
  if (has(['soap', 'wash', 'shampoo'])) return Icons.soap_rounded;
  if (has(['rice', 'atta', 'flour', 'dal'])) return Icons.grain_rounded;
  return Icons.shopping_basket_rounded;
}
