import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/distributor.dart';
import 'package:jivodsr/features/distributorStock/opening/presentation/provider/ope_stock_provider.dart';
import 'package:jivodsr/features/items/domain/entities/catalog_item.dart';
import 'package:jivodsr/features/items/presentation/providers/items_providers.dart';
import 'package:jivodsr/features/salesentry/domain/entities/status.dart';
import 'package:jivodsr/features/salesentry/presentation/providers/sales_providers.dart';
import 'package:jivodsr/features/salesentry/presentation/widgets/sales_catalog.dart';
import 'package:jivodsr/features/salesentry/presentation/widgets/sales_photos.dart';
import 'package:jivodsr/features/shops/domain/entities/shop.dart';
import 'package:jivodsr/features/salesentry/presentation/widgets/so_sale_review.dart';

class SoSalesentry extends ConsumerStatefulWidget {
  const SoSalesentry({super.key, required this.shop});
  final Shop shop;

  @override
  ConsumerState<SoSalesentry> createState() => _SoSalesentryState();
}

class _SoSalesentryState extends ConsumerState<SoSalesentry> {
  final _orders = <int, _OrderLine>{};
  final _schemes = <int, _OrderLine>{};
  final _photos = List<SalesPhoto?>.filled(5, null);
  final _itemsSectionKey = GlobalKey();
  final _schemeSectionKey = GlobalKey();
  Distributor? _distributor;
  SalesStatus? _status;
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  bool _pickingPhoto = false;
  int _version = 0;

  bool get _hasSale => _status?.requiresItems ?? false;
  List<_OrderLine> get _saleLines =>
      _orders.values.where((line) => line.quantity > 0).toList();
  List<_OrderLine> get _schemeLines =>
      _schemes.values.where((line) => line.quantity > 0).toList();
  String _dateText(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  String? get _validationMessage {
    final statuses = ref.read(salesStatusesProvider);
    if (statuses.isLoading) return 'Loading visit statuses';
    if (statuses.hasError) return 'Reload visit statuses';
    if (_distributor == null) return 'Select a distributor';
    if (_status == null) return 'Choose the visit status';
    if (_photos[0] == null) return 'Add the required visit photo';
    if (_pickingPhoto) return 'Finish adding the photo';
    if (_hasSale && _saleLines.isEmpty) {
      return 'Select items and enter order quantities';
    }
    if (_hasSale && _saleLines.any((line) => line.stock == null)) {
      return 'Enter stock for each order item';
    }
    return null;
  }

  void _refresh() {
    if (_pickingPhoto) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _orders.clear();
      _schemes.clear();
      _photos.fillRange(0, _photos.length, null);
      _distributor = null;
      _status = null;
      _date = DateUtils.dateOnly(DateTime.now());
      _version++;
    });
    ref.invalidate(distributorOptionsProvider);
    ref.invalidate(itemCategoriesProvider);
    ref.invalidate(salesStatusesProvider);
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final value = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: today.subtract(const Duration(days: 7)),
      lastDate: today,
    );
    if (mounted && value != null) setState(() => _date = value);
  }

  void _updateOrder(
    CatalogItem item, {
    int? quantity,
    int? stock,
    bool stockChanged = false,
  }) {
    final old = _orders[item.id];
    setState(
      () => _orders[item.id] = _OrderLine(
        item: item,
        quantity: quantity ?? old?.quantity ?? 0,
        stock: stockChanged ? stock : old?.stock,
      ),
    );
  }

  void _review() {
    if (_validationMessage != null) return;
    FocusScope.of(context).unfocus();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SoSaleReview(
        title: _hasSale ? 'Review shop sale' : 'Review shop visit',
        shopName: widget.shop.retailerName,
        distributorName: _distributor!.name,
        statusLabel: _status!.label,
        date: _dateText(_date),
        photos: List.of(_photos),
        orderItems: !_hasSale
            ? []
            : [
                for (final line in _saleLines)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(line.item.name),
                    subtitle: Text('Stock: ${line.stock} PCS'),
                    trailing: Text(
                      '${line.quantity} ${line.item.unitName!.trim()}',
                    ),
                  ),
              ],
        schemeItems: !_hasSale
            ? []
            : [
                for (final line in _schemeLines)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(line.item.name),
                    trailing: Text(
                      '${line.quantity} ${line.item.unitName!.trim()}',
                    ),
                  ),
              ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final distributors = ref.watch(distributorOptionsProvider);
    final statuses = ref.watch(salesStatusesProvider);
    final message = _validationMessage;
    return Scaffold(
      appBar: AppBar(
        title: const Text('SO Sales Entry'),
        actions: [
          IconButton(
            tooltip: 'Refresh sale',
            onPressed: _pickingPhoto ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      backgroundColor: AppColors.background,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: SalesCatalog(
                    key: ValueKey('so-sale-$_version'),
                    itemsSectionKey: _itemsSectionKey,
                    showItemsSection: _hasSale,
                    sectionTitle: 'Order items & stock',
                    quantityDescription:
                        'Order in the item’s unit · Stock in PCS',
                    onItemRemoved: (id) => setState(() => _orders.remove(id)),
                    header: Column(
                      children: [
                        _ShopHeader(shop: widget.shop),
                        _SectionCard(
                          title: '01  Visit details',
                          child: Column(
                            children: [
                              distributors.when(
                                loading: () => const LinearProgressIndicator(),
                                error: (_, stack) => Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Unable to load distributors',
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () => ref.invalidate(
                                        distributorOptionsProvider,
                                      ),
                                      child: const Text('Retry'),
                                    ),
                                  ],
                                ),
                                data: (options) => DropdownButtonFormField<int>(
                                  key: ValueKey('so-distributor-$_version'),
                                  initialValue: _distributor?.id,
                                  isExpanded: true,
                                  decoration: _decoration(
                                    'Distributor *',
                                    icon: Icons.local_shipping_outlined,
                                  ),
                                  items: options
                                      .map(
                                        (dist) => DropdownMenuItem(
                                          value: dist.id,
                                          child: Text(
                                            dist.name,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (id) => setState(
                                    () => _distributor = options.firstWhere(
                                      (dist) => dist.id == id,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              statuses.when(
                                loading: () => const LinearProgressIndicator(),
                                error: (_, stack) => Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Unable to load visit statuses',
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          ref.invalidate(salesStatusesProvider),
                                      child: const Text('Retry statuses'),
                                    ),
                                  ],
                                ),
                                data: (options) => options.isEmpty
                                    ? const Text('No visit statuses available.')
                                    : DropdownButtonFormField<String>(
                                        key: ValueKey('so-status-$_version'),
                                        initialValue: _status?.value,
                                        isExpanded: true,
                                        decoration: _decoration(
                                          'Delivery Date *',
                                          icon: Icons.fact_check_outlined,
                                        ),
                                        items: options
                                            .map(
                                              (status) => DropdownMenuItem(
                                                value: status.value,
                                                child: Text(
                                                  status.label.toUpperCase(),
                                                ),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (value) => setState(
                                          () => _status = value == null
                                              ? null
                                              : options.firstWhere(
                                                  (status) =>
                                                      status.value == value,
                                                ),
                                        ),
                                      ),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                key: ValueKey('so-date-${_dateText(_date)}'),
                                initialValue: _dateText(_date),
                                readOnly: true,
                                onTap: _pickDate,
                                decoration: _decoration(
                                  'Delivery date',
                                  icon: Icons.calendar_today_outlined,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _hasSale
                                    ? 'Add the selected order items and stock below.'
                                    : 'Non-sale statuses can be recorded without order items.',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SalesPhotos(
                          key: ValueKey('so-photos-$_version'),
                          title: '02  Visit & shelf photos',
                          photos: _photos,
                          requiredPhotoCount: 1,
                          cameraOnly: true,
                          photoLabels: const [
                            'Visit photo',
                            'Shelf 1',
                            'Shelf 2',
                            'Shelf 3',
                            'Shelf 4',
                          ],
                          onChanged: (index, photo) =>
                              setState(() => _photos[index] = photo),
                          onPickingChanged: (value) =>
                              setState(() => _pickingPhoto = value),
                        ),
                        if (!_hasSale)
                          const Padding(
                            padding: EdgeInsets.all(20),
                            child: Text(
                              'Choose a visit status above. Order items are shown when required.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                    itemBuilder: (item) => _OrderItemCard(
                      key: ValueKey('so-sale-item-${item.id}'),
                      item: item,
                      quantity: _orders[item.id]?.quantity,
                      stock: _orders[item.id]?.stock,
                      onQuantityChanged: (value) =>
                          _updateOrder(item, quantity: value ?? 0),
                      onStockChanged: (value) =>
                          _updateOrder(item, stock: value, stockChanged: true),
                    ),
                    footer: !_hasSale
                        ? null
                        : Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            child: Card(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Schemes / free items',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'Optional · Add products offered with the order',
                                          style: TextStyle(fontSize: 11),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SalesCatalog(
                                    key: ValueKey('so-scheme-items-$_version'),
                                    embedded: true,
                                    header: const SizedBox.shrink(),
                                    itemsSectionKey: _schemeSectionKey,
                                    sectionTitle: 'Scheme items',
                                    quantityDescription:
                                        'Free quantity in the item’s unit',
                                    onItemRemoved: (id) =>
                                        setState(() => _schemes.remove(id)),
                                    itemBuilder: (item) => _OrderItemCard(
                                      key: ValueKey(
                                        'so-scheme-item-${item.id}',
                                      ),
                                      item: item,
                                      quantity: _schemes[item.id]?.quantity,
                                      onQuantityChanged: (value) => setState(
                                        () => _schemes[item.id] = _OrderLine(
                                          item: item,
                                          quantity: value ?? 0,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: const BoxDecoration(
                color: AppColors.card,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _hasSale
                              ? '${_saleLines.length} order items'
                              : 'Shop visit',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          message ?? 'Ready for review',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    key: const ValueKey('review-so-sale'),
                    onPressed: message == null ? _review : null,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: Text(_hasSale ? 'Review sale' : 'Review visit'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.activeFg,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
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

InputDecoration _decoration(String label, {IconData? icon}) => InputDecoration(
  labelText: label,
  prefixIcon: icon == null ? null : Icon(icon, size: 20),
  filled: true,
  fillColor: AppColors.background,
  floatingLabelBehavior: FloatingLabelBehavior.always,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: AppColors.border),
  ),
);

class _OrderLine {
  const _OrderLine({required this.item, required this.quantity, this.stock});
  final CatalogItem item;
  final int quantity;
  final int? stock;
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    ),
  );
}

class _ShopHeader extends StatelessWidget {
  const _ShopHeader({required this.shop});
  final Shop shop;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.primaryColor,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.storefront_outlined, color: Colors.white),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SHOP VISIT & ORDER',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1,
                  color: Color(0xFFBBDBC2),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                shop.retailerName,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              for (final text
                  in [shop.address, shop.mobileNo].whereType<String>().where(
                    (value) => value.trim().isNotEmpty,
                  )) ...[
                const SizedBox(height: 6),
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: Color(0xFFBBDBC2),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _OrderItemCard extends StatelessWidget {
  const _OrderItemCard({
    super.key,
    required this.item,
    required this.quantity,
    required this.onQuantityChanged,
    this.stock,
    this.onStockChanged,
  });
  final CatalogItem item;
  final int? quantity;
  final int? stock;
  final ValueChanged<int?> onQuantityChanged;
  final ValueChanged<int?>? onStockChanged;

  @override
  Widget build(BuildContext context) {
    final unit = item.unitName?.trim();
    final hasUnit = unit != null && unit.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 40, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _field(
                  onStockChanged == null
                      ? 'Free quantity (${unit ?? '—'})'
                      : 'Order ($unit)',
                  quantity,
                  onQuantityChanged,
                  enabled: hasUnit,
                ),
              ),
              if (onStockChanged != null) ...[
                const SizedBox(width: 10),
                Expanded(child: _field('Stock (PCS)', stock, onStockChanged!)),
              ],
            ],
          ),
          if (!hasUnit)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'Item unit unavailable',
                style: TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    int? value,
    ValueChanged<int?> onChanged, {
    bool enabled = true,
  }) => TextFormField(
    initialValue: value?.toString(),
    enabled: enabled,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(6),
    ],
    onChanged: (text) => onChanged(int.tryParse(text)),
    decoration: _decoration(label).copyWith(
      hintText: '0',
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
    ),
  );
}
