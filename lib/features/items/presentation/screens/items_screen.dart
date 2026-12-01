import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/core/theme/app_text_styles.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/presentation/providers/items_providers.dart';

class ItemsScreen extends ConsumerStatefulWidget {
  const ItemsScreen({super.key});

  @override
  ConsumerState<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends ConsumerState<ItemsScreen> {

  int? _selectedCategoryId;
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(itemCategoriesProvider);

    return categoriesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _Message(
        icon: Icons.cloud_off_outlined,
        title: 'Unable to load categories',
        description: _errorMessage(error),
        onRetry: () => ref.invalidate(itemCategoriesProvider),
      ),
      data: (categories) {
        if (categories.isEmpty) {
          return _Message(
            icon: Icons.category_outlined,
            title: 'No categories available',
            description:
                'There are no active product categories to choose from.',
            onRetry: () => ref.invalidate(itemCategoriesProvider),
          );
        }
        final selected = categories
            .where((category) => category.id == _selectedCategoryId)
            .firstOrNull;

        return Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Products', style: AppTextStyles.cardTitle),
                      const SizedBox(height: 6),
                      Text(
                        'Choose a category to view its available items.',
                        style: AppTextStyles.secondary,
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        key: ValueKey(selected?.id),
                        initialValue: selected?.id,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Category',
                          prefixIcon: const Icon(Icons.category_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        hint: const Text('Select a category'),
                        items: [
                          for (final category in categories)
                            DropdownMenuItem(
                              value: category.id,
                              child: Text(
                                category.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (id) {
                          setState(() {
                            _selectedCategoryId = id;
                            _page = 1;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: selected == null
                    ? const _Message(
                        icon: Icons.inventory_2_outlined,
                        title: 'Find your products',
                        description: 'Select a category above to get started.',
                      )
                    : _buildItems(selected.id, selected.name),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildItems(int categoryId, String categoryName) {
    final provider = categoryItemsProvider((
      categoryId: categoryId,
      page: _page,
    ));
    return ref
        .watch(provider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _Message(
            icon: Icons.cloud_off_outlined,
            title: 'Unable to load items',
            description: _errorMessage(error),
            onRetry: () => ref.invalidate(provider),
          ),
          data: (result) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '$categoryName · ${result.count} items',
                style: AppTextStyles.secondary,
              ),
              const SizedBox(height: 10),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => ref.refresh(provider.future),
                  child: result.items.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            _Message(
                              icon: Icons.inventory_2_outlined,
                              title: 'No items found',
                              description: 'Try selecting another category.',
                            ),
                          ],
                        )
                      : ListView.separated(
                          key: ValueKey((categoryId, _page)),
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: result.items.length,
                          separatorBuilder: (_, index) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) =>
                              _ItemCard(item: result.items[index]),
                        ),
                ),
              ),
              if (_page > 1 || result.hasNext) ...[
                const SizedBox(height: 10),
                SafeArea(
                  top: false,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      OutlinedButton(
                        onPressed: _page > 1
                            ? () => setState(() => _page--)
                            : null,
                        child: const Text('Previous'),
                      ),
                      Text('Page $_page', style: AppTextStyles.caption),
                      FilledButton(
                        onPressed: result.hasNext
                            ? () => setState(() => _page++)
                            : null,
                        child: const Text('Next'),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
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
  const _ItemCard({required this.item});

  final CatalogItem item;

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
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.activeBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.inventory_2_outlined,
                    color: AppColors.activeFg,
                  ),
                ),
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
