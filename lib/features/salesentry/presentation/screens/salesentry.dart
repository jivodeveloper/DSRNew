import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/presentation/providers/items_providers.dart';
import 'package:jivodsr/features/salesentry/presentation/widgets/sales_catalog.dart';
import 'package:jivodsr/features/salesentry/presentation/widgets/sales_photos.dart';

class Salesentry extends ConsumerStatefulWidget {
  const Salesentry({super.key});

  @override
  ConsumerState<Salesentry> createState() => _SalesentryState();
}

class _SalesentryState extends ConsumerState<Salesentry> {
  final _photos = List<SalesPhoto?>.filled(3, null);
  final _lines = <int, _SaleLine>{};
  bool _pickingPhoto = false;
  final _itemsSectionKey = GlobalKey();

  void _goToQuantities() {
    final section = _itemsSectionKey.currentContext;
    if (section == null) return;
    FocusScope.of(context).unfocus();
    Scrollable.ensureVisible(
      section,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  List<_SaleLine> get _saleLines =>
      _lines.values.where((line) => line.quantity > 0).toList();

  void _updateLine(
    CatalogItem item, {
    int? stock,
    int? quantity,
    bool stockChanged = false,
  }) {
    final previous = _lines[item.id];
    setState(() {
      _lines[item.id] = _SaleLine(
        item: item,
        stock: stockChanged ? stock : previous?.stock,
        quantity: quantity ?? previous?.quantity ?? 0,
      );
    });
  }

  void _review() {
    final lines = _saleLines;
    if (_pickingPhoto ||
        _photos[0] == null ||
        _photos[1] == null ||
        lines.isEmpty ||
        lines.any((line) => line.stock == null)) {
      return;
    }
    FocusScope.of(context).unfocus();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.8,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Review sale',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  '${_photos.whereType<SalesPhoto>().length} photos attached',
                ),
                const Divider(),
                for (final line in lines)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(line.item.name),
                    subtitle: Text('Stock: ${line.stock} PCS'),
                    trailing: Text('${line.quantity} PCS'),
                  ),
                const Divider(),
                Text(
                  'Sale quantity: ${lines.fold<int>(0, (total, line) => total + line.quantity)} PCS',
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Back to editing'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lines = _saleLines;
    final hasRequiredPhotos = _photos[0] != null && _photos[1] != null;
    final missingStock = lines.any((line) => line.stock == null);
    final canReview =
        hasRequiredPhotos &&
        lines.isNotEmpty &&
        !missingStock &&
        !_pickingPhoto;
    final hint = !hasRequiredPhotos
        ? 'Attach Photo 1 and Photo 2'
        : lines.isEmpty
        ? 'Enter a sale quantity in PCS'
        : missingStock
        ? 'Enter stock for each sale item'
        : '${lines.length} items · ${lines.fold<int>(0, (sum, line) => sum + line.quantity)} PCS';

    return SafeArea(
      top: false,
      child: ColoredBox(
        color: AppColors.background,
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: ProviderScope(
                    overrides: [
                      itemsCategoryFilterProvider.overrideWith(
                        ItemsCategoryFilter.new,
                      ),
                      itemsListProvider.overrideWith(ItemsListController.new),
                    ],
                    child: SalesCatalog(
                      onItemRemoved: (id) => setState(() => _lines.remove(id)),
                      itemsSectionKey: _itemsSectionKey,
                      header: Column(
                        children: [
                          _SaleOverview(
                            onEnterQuantities: _goToQuantities,
                            itemCount: lines.length,
                            quantity: lines.fold<int>(
                              0,
                              (sum, line) => sum + line.quantity,
                            ),
                            photoCount: _photos.whereType<SalesPhoto>().length,
                          ),
                          SalesPhotos(
                            photos: _photos,
                            onChanged: (index, photo) =>
                                setState(() => _photos[index] = photo),
                            onPickingChanged: (picking) =>
                                setState(() => _pickingPhoto = picking),
                          ),
                        ],
                      ),
                      itemBuilder: (item) => _SaleItemCard(
                        key: ValueKey('sale-item-${item.id}'),
                        item: item,
                        stock: _lines[item.id]?.stock,
                        quantity: _lines[item.id]?.quantity,
                        onStockChanged: (value) =>
                            _updateLine(item, stock: value, stockChanged: true),
                        onQuantityChanged: (value) =>
                            _updateLine(item, quantity: value ?? 0),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                color: AppColors.card,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'TOTAL SALE QUANTITY',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.8,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${lines.fold<int>(0, (sum, line) => sum + line.quantity)} PCS',
                                  style: const TextStyle(
                                    fontSize: 23,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            key: const ValueKey('review-sale'),
                            onPressed: canReview ? _review : null,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.activeFg,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 15,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                            ),
                            label: const Text('Review sale'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            canReview
                                ? Icons.check_circle_outline
                                : Icons.info_outline,
                            size: 14,
                            color: canReview
                                ? AppColors.activeFg
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              hint,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SaleLine {
  const _SaleLine({
    required this.item,
    required this.stock,
    required this.quantity,
  });

  final CatalogItem item;
  final int? stock;
  final int quantity;
}

class _SaleItemCard extends StatelessWidget {
  const _SaleItemCard({
    super.key,
    required this.item,
    required this.stock,
    required this.quantity,
    required this.onStockChanged,
    required this.onQuantityChanged,
  });

  final int? stock;
  final CatalogItem item;
  final int? quantity;
  final ValueChanged<int?> onStockChanged;
  final ValueChanged<int?> onQuantityChanged;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: (quantity ?? 0) > 0 ? AppColors.okBorder : AppColors.border,
      ),
    ),
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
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
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (item.code != null || item.groupName != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      [
                        item.code,
                        item.groupName,
                      ].whereType<String>().join(' · '),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if ((quantity ?? 0) > 0)
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(
                  Icons.check_circle,
                  size: 20,
                  color: AppColors.activeFg,
                ),
              ),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(child: _field('Stock (PCS)', stock, onStockChanged)),
            const SizedBox(width: 10),
            Expanded(
              child: _field('Sale quantity (PCS)', quantity, onQuantityChanged),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _field(
    String label,
    int? initialValue,
    ValueChanged<int?> onChanged,
  ) => TextFormField(
    initialValue: initialValue?.toString(),
    keyboardType: TextInputType.number,
    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(6),
    ],
    onChanged: (value) => onChanged(int.tryParse(value)),
    decoration: InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      hintText: '0',
      filled: true,
      fillColor: AppColors.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      labelStyle: const TextStyle(fontSize: 12, color: AppColors.textMuted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.activeFg, width: 1.5),
      ),
    ),
  );
}

class _SaleOverview extends StatelessWidget {
  const _SaleOverview({
    required this.itemCount,
    required this.quantity,
    required this.photoCount,
    required this.onEnterQuantities,
  });

  final int itemCount;
  final int quantity;
  final int photoCount;
  final VoidCallback onEnterQuantities;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // const Expanded(
            //   child: Text(
            //     'Record your sales',
            //     style: TextStyle(
            //       fontSize: 26,
            //       height: 1.1,
            //       fontWeight: FontWeight.w700,
            //       color: AppColors.textPrimary,
            //     ),
            //   ),
            // ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.activeBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.edit_note_rounded,
                    color: AppColors.activeFg,
                    size: 16,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Draft',
                    style: TextStyle(
                      color: AppColors.activeFg,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Add your photos, then enter today’s item quantities.',
          style: TextStyle(
            fontSize: 12,
            height: 1.5,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        // TextButton.icon(
        //   key: const ValueKey('enter-sale-quantities'),
        //   onPressed: onEnterQuantities,
        //   icon: const Icon(Icons.edit_note_rounded),
        //   label: const Text('Enter stock & quantity'),
        //   style: TextButton.styleFrom(foregroundColor: AppColors.activeFg),
        // ),
        // const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.primaryColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                _stat('$itemCount', 'Sale items'),
                const VerticalDivider(
                  color: Color(0x33527A50),
                  width: 1,
                  indent: 4,
                  endIndent: 4,
                ),
                _stat('$quantity', 'Pieces sold'),
                const VerticalDivider(
                  color: Color(0x33527A50),
                  width: 1,
                  indent: 4,
                  endIndent: 4,
                ),
                _stat('$photoCount/3', 'Photos added'),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _stat(String value, String label) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 23,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(color: Color(0xFFBBDBC2), fontSize: 10),
        ),
      ],
    ),
  );
}
