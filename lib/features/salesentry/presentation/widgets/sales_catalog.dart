import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/core/theme/app_text_styles.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/presentation/providers/items_providers.dart';

class SalesCatalog extends ConsumerStatefulWidget {
  const SalesCatalog({
    super.key,
    required this.header,
    required this.itemBuilder,
    required this.itemsSectionKey,
    required this.onItemRemoved,
    this.selectionMode = false,
    this.quantityDescription = 'Stock and sale quantity in PCS',
    this.sectionTitle = 'Items & quantities',
    this.footer,
    this.embedded = false,
    this.showItemsSection = true,
  });

  final Widget header;
  final GlobalKey itemsSectionKey;
  final Widget Function(CatalogItem item) itemBuilder;
  final ValueChanged<int> onItemRemoved;
  final bool selectionMode;
  final String quantityDescription;
  final String sectionTitle;
  final Widget? footer;
  final bool embedded;
  final bool showItemsSection;

  @override
  ConsumerState<SalesCatalog> createState() => _SalesCatalogState();
}

class _SalesCatalogState extends ConsumerState<SalesCatalog> {
  final _scroll = ScrollController();
  final _selectedItems = <int, CatalogItem>{};

  Future<void> _selectItems() async {
    FocusScope.of(context).unfocus();
    final draft = Map<int, CatalogItem>.of(_selectedItems);
    final sectionKey = GlobalKey();
    final result = await showModalBottomSheet<List<CatalogItem>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.card,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.85,
        child: ProviderScope(
          overrides: [
            promoterCatalogProvider.overrideWithValue(
              ref.read(promoterCatalogProvider),
            ),
            itemsCategoryFilterProvider.overrideWith(ItemsCategoryFilter.new),
            itemsListProvider.overrideWith(ItemsListController.new),
          ],
          child: StatefulBuilder(
            builder: (context, updateSelection) => SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: SalesCatalog(
                      selectionMode: true,
                      header: const SizedBox.shrink(),
                      itemsSectionKey: sectionKey,
                      onItemRemoved: (_) {},
                      itemBuilder: (item) {
                        final picked = draft.containsKey(item.id);
                        return CheckboxListTile(
                          key: ValueKey('pick-sale-item-${item.id}'),
                          value: picked,
                          title: Text(item.name, style: AppTextStyles.label),
                          subtitle: item.code == null
                              ? null
                              : Text(item.code!, style: AppTextStyles.caption),
                          controlAffinity: ListTileControlAffinity.leading,
                          activeColor: AppColors.activeFg,
                          tileColor: AppColors.card,
                          selectedTileColor: AppColors.activeBg,
                          selected: picked,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: picked
                                  ? AppColors.okBorder
                                  : AppColors.border,
                            ),
                          ),
                          onChanged: (selected) => updateSelection(() {
                            if (selected == true) {
                              draft[item.id] = item;
                            } else {
                              draft.remove(item.id);
                            }
                          }),
                        );
                      },
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                    decoration: const BoxDecoration(
                      color: AppColors.card,
                      border: Border(top: BorderSide(color: AppColors.border)),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const ValueKey('confirm-sale-items'),
                        onPressed: () =>
                            Navigator.pop(context, draft.values.toList()),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: AppTextStyles.label,
                        ),
                        child: Text('Done · ${draft.length} selected'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (!mounted || result == null) return;
    final next = {for (final item in result) item.id: item};
    for (final id in _selectedItems.keys.where((id) => !next.containsKey(id))) {
      widget.onItemRemoved(id);
    }
    setState(() {
      _selectedItems.clear();
      _selectedItems.addAll(next);
    });
  }

  void _remove(CatalogItem item) {
    FocusScope.of(context).unfocus();
    widget.onItemRemoved(item.id);
    setState(() => _selectedItems.remove(item.id));
  }

  /// The main page: the [SalesCatalog.header] followed by one card that
  /// lists every selected item as a slim row.
  Widget _buildSelectedItems() => CustomScrollView(
    controller: _scroll,
    shrinkWrap: widget.embedded,
    physics: widget.embedded ? const NeverScrollableScrollPhysics() : null,
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    slivers: [
      SliverToBoxAdapter(child: widget.header),
      if (widget.showItemsSection)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    key: widget.itemsSectionKey,
                    padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.sectionTitle,
                                style: AppTextStyles.cardTitle,
                              ),
                              Text(
                                _selectedItems.isEmpty
                                    ? widget.quantityDescription
                                    : '${_selectedItems.length} selected · ${widget.quantityDescription}',
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                        ),
                        TextButton.icon(
                          key: const ValueKey('select-sale-items'),
                          onPressed: _selectItems,
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(
                            _selectedItems.isEmpty
                                ? 'Select items'
                                : 'Add items',
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.activeFg,
                            textStyle: AppTextStyles.label,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  if (_selectedItems.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 24,
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.playlist_add_rounded,
                            size: 28,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Only selected items will appear here.',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.secondary,
                          ),
                        ],
                      ),
                    ),
                  for (final item in _selectedItems.values) ...[
                    if (item != _selectedItems.values.first) const Divider(),
                    Stack(
                      key: ValueKey('selected-sale-item-${item.id}'),
                      children: [
                        widget.itemBuilder(item),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: IconButton(
                            key: ValueKey('remove-sale-item-${item.id}'),
                            tooltip: 'Remove item',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _remove(item),
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      if (widget.footer != null) SliverToBoxAdapter(child: widget.footer!),
    ],
  );

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_loadMore);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _loadMore() {
    if (!widget.selectionMode) return;
    if (!mounted || !_scroll.hasClients || _scroll.position.extentAfter > 300) {
      return;
    }
    final state = ref.read(itemsListProvider).asData?.value;
    if (state != null && state.loadMoreError == null) {
      ref.read(itemsListProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.selectionMode) return _buildSelectedItems();
    final items = ref.watch(itemsListProvider);
    final categories = ref.watch(itemCategoriesProvider);
    final selected = ref.watch(itemsCategoryFilterProvider);
    final requiresCategory = ref.watch(promoterCatalogProvider);
    final options = categories.asData?.value;
    if (requiresCategory &&
        selected == null &&
        options != null &&
        options.isNotEmpty) {
      final defaultCategory =
          options
              .where(
                (category) => category.name.trim().toLowerCase() == 'beverages',
              )
              .firstOrNull ??
          options.first;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || ref.read(itemsCategoryFilterProvider) != null) return;
        ref
            .read(itemsCategoryFilterProvider.notifier)
            .select(defaultCategory.id);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMore());
    return CustomScrollView(
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(child: widget.header),
        SliverToBoxAdapter(
          child: Padding(
            key: widget.itemsSectionKey,
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text('Select items', style: AppTextStyles.personName),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.activeBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'ITEMS',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 10,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w700,
                      color: AppColors.activeFg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: categories.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(20),
              child: LinearProgressIndicator(),
            ),
            error: (_, stack) => _CatalogMessage(
              message: 'Unable to load categories.',
              onRetry: () => ref.invalidate(itemCategoriesProvider),
            ),
            data: (options) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: Row(
                children: [
                  if (!requiresCategory) _category('All items', null, selected),
                  for (final category in options) ...[
                    const SizedBox(width: 8),
                    _category(category.name, category.id, selected),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (requiresCategory && selected == null)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('Select a category to load items.')),
            ),
          )
        else
          ...items.when(
            loading: () => [
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
            ],
            error: (error, stack) => [
              SliverToBoxAdapter(
                child: _CatalogMessage(
                  message: error is AppException
                      ? error.message
                      : 'Unable to load items.',
                  onRetry: () => ref.invalidate(itemsListProvider),
                ),
              ),
            ],
            data: (result) => [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Text(
                    '${result.count} items · Choose items for this sale',
                    style: AppTextStyles.secondary,
                  ),
                ),
              ),
              if (result.items.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: Text('No items in this category.')),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList.builder(
                  itemCount: result.items.length,
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: widget.itemBuilder(result.items[index]),
                  ),
                ),
              ),
              if (result.loadMoreError != null)
                SliverToBoxAdapter(
                  child: _CatalogMessage(
                    message: 'Unable to load more items.',
                    onRetry: () =>
                        ref.read(itemsListProvider.notifier).loadMore(),
                  ),
                ),
              if (result.isLoadingMore)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
            ],
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
      ],
    );
  }

  Widget _category(String label, int? id, int? selected) => ChoiceChip(
    key: ValueKey('sale-category-$id'),
    label: Text(label),
    selected: selected == id,
    showCheckmark: false,
    selectedColor: AppColors.activeFg,
    backgroundColor: AppColors.card,
    labelStyle: AppTextStyles.label.copyWith(
      color: selected == id ? Colors.white : AppColors.textSecondary,
      fontSize: 12.5,
    ),
    side: BorderSide(
      color: selected == id ? AppColors.activeFg : AppColors.border,
    ),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    onSelected: (_) {
      FocusScope.of(context).unfocus();
      ref.read(itemsCategoryFilterProvider.notifier).select(id);
    },
  );
}

class _CatalogMessage extends StatelessWidget {
  const _CatalogMessage({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppTextStyles.secondary,
        ),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}
