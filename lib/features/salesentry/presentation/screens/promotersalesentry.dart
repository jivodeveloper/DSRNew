import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/features/salesentry/domain/entities/sales_image.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/core/theme/app_text_styles.dart';
import 'package:jivodsr/core/widgets/status_pill.dart';
import 'package:jivodsr/core/widgets/tone_icon.dart';
import 'package:jivodsr/features/attendance/presentation/providers/attendance_providers.dart';
import 'package:jivodsr/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/presentation/providers/items_providers.dart';
import 'package:jivodsr/features/salesentry/presentation/providers/sales_providers.dart';
import 'package:jivodsr/features/salesentry/presentation/providers/sales_refresh_provider.dart';
import 'package:jivodsr/features/salesentry/presentation/widgets/sales_catalog.dart';
import 'package:jivodsr/features/salesentry/presentation/widgets/sales_photos.dart';

class PromoterSalesentry extends ConsumerStatefulWidget {
  const PromoterSalesentry({super.key});

  @override
  ConsumerState<PromoterSalesentry> createState() => _PromoterSalesentryState();
}

class _PromoterSalesentryState extends ConsumerState<PromoterSalesentry> {
  final _photos = List<SalesPhoto?>.filled(3, null);
  final _lines = <int, _SaleLine>{};
  bool _pickingPhoto = false;
  final _itemsSectionKey = GlobalKey();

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

  Future<void> _review() async {
    final lines = _saleLines;
    if (_pickingPhoto ||
        _photos[0] == null ||
        _photos[1] == null ||
        lines.isEmpty ||
        lines.any((line) => line.stock == null)) {
      return;
    }
    FocusScope.of(context).unfocus();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      builder: (context) =>
          _ReviewSheet(lines: lines, photos: List.unmodifiable(_photos)),
    );
    if (!mounted || saved != true) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Sale saved successfully.')));
    ref.read(promoterSalesRefreshProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final lines = _saleLines;
    final totalQuantity = lines.fold<int>(
      0,
      (sum, line) => sum + line.quantity,
    );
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
        : '${lines.length} items · $totalQuantity PCS';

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
                      promoterCatalogProvider.overrideWithValue(true),
                      itemsCategoryFilterProvider.overrideWith(
                        ItemsCategoryFilter.new,
                      ),
                      itemsListProvider.overrideWith(ItemsListController.new),
                    ],
                    child: SalesCatalog(
                      onItemRemoved: (id) => setState(() => _lines.remove(id)),
                      itemsSectionKey: _itemsSectionKey,
                      header: SalesPhotos(
                        photos: _photos,
                        onChanged: (index, photo) =>
                            setState(() => _photos[index] = photo),
                        onPickingChanged: (picking) =>
                            setState(() => _pickingPhoto = picking),
                      ),
                      itemBuilder: (item) => _SaleItemRow(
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
            _ReviewBar(
              totalQuantity: totalQuantity,
              itemCount: lines.length,
              hint: hint,
              canReview: canReview,
              onReview: _review,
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

class _SaleItemRow extends StatelessWidget {
  const _SaleItemRow({
    super.key,
    required this.item,
    required this.stock,
    required this.quantity,
    required this.onStockChanged,
    required this.onQuantityChanged,
  });

  final CatalogItem item;
  final int? stock;
  final int? quantity;
  final ValueChanged<int?> onStockChanged;
  final ValueChanged<int?> onQuantityChanged;

  @override
  Widget build(BuildContext context) {
    final entered = (quantity ?? 0) > 0;
    final details = [item.code, item.groupName].whereType<String>().join(' · ');

    return Padding(
      // Right padding leaves room for the remove button.
      padding: const EdgeInsets.fromLTRB(14, 12, 44, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ToneIcon(
            tone: toneFor(item.id),
            text: initialsOf(item.name),
            size: 36,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.label,
                      ),
                    ),
                    if (entered) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: AppColors.activeFg,
                      ),
                    ],
                  ],
                ),
                if (details.isNotEmpty)
                  Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption,
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _NumberField(
                        label: 'Stock (PCS)',
                        initialValue: stock,
                        onChanged: onStockChanged,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _NumberField(
                        label: 'Sale quantity (PCS)',
                        initialValue: quantity,
                        onChanged: onQuantityChanged,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.label,
    required this.initialValue,
    required this.onChanged,
  });

  final String label;
  final int? initialValue;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color, width: width),
        );

    return TextFormField(
      initialValue: initialValue?.toString(),
      keyboardType: TextInputType.number,
      style: AppTextStyles.label,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(6),
      ],
      onChanged: (value) => onChanged(int.tryParse(value)),
      decoration: InputDecoration(
        isDense: true,
        labelText: label,
        labelStyle: AppTextStyles.caption,
        floatingLabelStyle: AppTextStyles.caption.copyWith(
          color: AppColors.textSecondary,
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: '0',
        hintStyle: AppTextStyles.label.copyWith(color: AppColors.textFaint),
        filled: true,
        fillColor: AppColors.background,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        border: border(AppColors.border),
        enabledBorder: border(AppColors.border),
        focusedBorder: border(AppColors.activeFg, 1.5),
      ),
    );
  }
}

class _ReviewBar extends StatelessWidget {
  const _ReviewBar({
    required this.totalQuantity,
    required this.itemCount,
    required this.hint,
    required this.canReview,
    required this.onReview,
  });

  final int totalQuantity;
  final int itemCount;
  final String hint;
  final bool canReview;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: AppColors.card,
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$totalQuantity PCS',
                          style: AppTextStyles.bigNumber.copyWith(fontSize: 18),
                        ),
                        TextSpan(
                          text:
                              '  ·  $itemCount item${itemCount == 1 ? '' : 's'}',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(
                      color: canReview ? AppColors.activeFg : AppColors.warnFg,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              key: const ValueKey('review-sale'),
              onPressed: canReview ? onReview : null,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: AppTextStyles.label,
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text('Review'),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Bottom sheet that summarises the sale before submitting.
class _ReviewSheet extends ConsumerStatefulWidget {
  const _ReviewSheet({required this.lines, required this.photos});

  final List<_SaleLine> lines;
  final List<SalesPhoto?> photos;
  int get photoCount => photos.whereType<SalesPhoto>().length;

  @override
  ConsumerState<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends ConsumerState<_ReviewSheet> {
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final user = await ref.read(userDetailsProvider.future);
      if (!mounted) return;
      final personId = user.personId;
      if (personId == null) {
        throw const UnknownException('Your account has no employee profile.');
      }
      final attendance = await ref.refresh(attendanceTodayProvider.future);
      if (!mounted) return;
      if (!attendance.isPresent) {
        throw const UnknownException(
          'Mark your attendance before saving a sale.',
        );
      }
      final retailerId = attendance.retailerId;
      if (retailerId == null || retailerId <= 0) {
        throw const UnknownException(
          'No shop found for today’s attendance. Please check your attendance.',
        );
      }
      await ref
          .read(savePromoterSalesProvider.notifier)
          .save(
            personId: personId,
            retailerId: retailerId,
            image1: SalesImage(
              name: widget.photos[0]!.name,
              bytes: widget.photos[0]!.bytes,
            ),
            image2: SalesImage(
              name: widget.photos[1]!.name,
              bytes: widget.photos[1]!.bytes,
            ),
            image3: widget.photos[2] == null
                ? null
                : SalesImage(
                    name: widget.photos[2]!.name,
                    bytes: widget.photos[2]!.bytes,
                  ),
            items: widget.lines
                .map(
                  (line) => <String, dynamic>{
                    'itemId': line.item.id,
                    'qty': line.quantity,
                    'stock': line.stock!,
                  },
                )
                .toList(),
          );
      if (!mounted) return;
      final result = ref.read(savePromoterSalesProvider);
      if (result.hasError) throw result.error!;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is AppException
            ? error.message
            : 'Unable to save sale. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.lines;
    final photoCount = widget.photoCount;
    final total = lines.fold<int>(0, (sum, line) => sum + line.quantity);

    return PopScope(
      canPop: !_saving,
      child: SafeArea(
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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Review sale',
                        style: AppTextStyles.personName,
                      ),
                    ),
                    StatusPill(
                      label: '$photoCount photos attached',
                      icon: Icons.photo_library_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Check the quantities before you submit.',
                  style: AppTextStyles.secondary,
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      for (final line in lines) ...[
                        if (line != lines.first) const Divider(),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              ToneIcon(
                                tone: toneFor(line.item.id),
                                text: initialsOf(line.item.name),
                                size: 36,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      line.item.name,
                                      style: AppTextStyles.label,
                                    ),
                                    Text(
                                      'Stock: ${line.stock} PCS',
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${line.quantity} PCS',
                                style: AppTextStyles.bigNumber.copyWith(
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.activeBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.shopping_bag_outlined,
                        size: 18,
                        color: AppColors.activeFg,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Sale quantity: $total PCS',
                          style: AppTextStyles.label.copyWith(
                            color: AppColors.activeFg,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                FilledButton.icon(
                  key: const ValueKey('save-promoter-sale'),
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: AppTextStyles.label,
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined, size: 18),
                  label: Text(_saving ? 'Saving…' : 'Save sale'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: AppTextStyles.label,
                  ),
                  child: const Text('Back to editing'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
