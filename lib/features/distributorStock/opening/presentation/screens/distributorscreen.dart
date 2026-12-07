import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:jivodsr/core/router/routes.dart';
import 'package:jivodsr/features/attendance/presentation/providers/attendance_providers.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/core/theme/app_text_styles.dart';
import 'package:jivodsr/core/widgets/skeleton.dart';
import 'package:jivodsr/core/widgets/tone_icon.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/distributor.dart';
import 'package:jivodsr/features/distributorStock/opening/presentation/provider/ope_stock_provider.dart';
import 'package:jivodsr/features/items/presentation/providers/items_providers.dart';
import 'package:jivodsr/features/items/presentation/screens/items_screen.dart';

class Distributorscreen extends ConsumerStatefulWidget {
  const Distributorscreen({super.key});

  @override
  ConsumerState<Distributorscreen> createState() => _DistributorscreenState();
}

class _DistributorscreenState extends ConsumerState<Distributorscreen> {
  int? _selectedDistributorId;
  final _quantities = ValueNotifier<Map<int, int>>({});
  bool _submitting = false;

  @override
  void dispose() {
    _quantities.dispose();
    super.dispose();
  }

  void _setQuantity(int itemId, int? qty) {
    final next = Map<int, int>.of(_quantities.value);
    if (qty == null || qty <= 0) {
      next.remove(itemId);
    } else {
      next[itemId] = qty;
    }
    _quantities.value = next;
  }

  Future<void> _pickDistributor(
    List<Distributor> options,
    Distributor? selected,
  ) async {
    final id = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: FractionallySizedBox(
          heightFactor: 0.8,
          child: _DistributorPicker(options: options, selectedId: selected?.id),
        ),
      ),
    );
    if (!mounted || id == null || id == _selectedDistributorId) return;
    // Quantities belong to one distributor, so clear them on change.
    _quantities.value = {};
    setState(() => _selectedDistributorId = id);
  }

  Future<void> _submit(Distributor distributor) async {
    if (ref.read(attendanceTodayProvider).value?.attendanceId == null) return;
    final quantities = _quantities.value;
    final totalQty = quantities.values.fold<int>(0, (sum, q) => sum + q);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Submit opening stock?'),
        content: Text(
          '${quantities.length} items · $totalQty total quantity\n'
          'for ${distributor.name}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Submit'),
          ),
        ],
      ),
    );

    final payload = <String, dynamic>{
      'distributor_id': distributor.id,
      'items': quantities.entries.map((entry) {
        return {'item_id': entry.key, 'quantity': entry.value};
      }).toList(),
    };

    if (!mounted || confirmed != true) return;
    if (ref.read(attendanceTodayProvider).value?.attendanceId == null) return;

    setState(() => _submitting = true);
    try {
      await ref.read(openingRepositoryProvider).saveOpeningStock(payload);

      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Opening stock submitted for ${distributor.name}'),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final attendance = ref.watch(attendanceTodayProvider);
    Widget? attendanceMessage;
    if (attendance.isLoading) {
      attendanceMessage = const Center(child: CircularProgressIndicator());
    } else if (attendance.hasError) {
      attendanceMessage = _CenteredMessage(
        icon: Icons.wifi_off_rounded,
        title: 'Unable to check today’s attendance.',
        action: OutlinedButton(
          onPressed: () => ref.invalidate(attendanceTodayProvider),
          child: const Text('Retry'),
        ),
      );
    } else if (attendance.requireValue.attendanceId == null) {
      attendanceMessage = _CenteredMessage(
        icon: Icons.event_available_outlined,
        title: 'Mark attendance first',
        message: 'Mark today’s attendance to enter opening stock.',
        action: FilledButton(
          onPressed: () => context.go(Routes.attendance),
          child: const Text('Mark attendance'),
        ),
      );
    }
    if (attendanceMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Stock & Distributors')),
        body: attendanceMessage,
      );
    }

    final provider = distributorOptionsProvider;
    final distributors = ref.watch(provider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock & Distributors'),
        actions: [
          IconButton(
            tooltip: 'Refresh distributors',
            onPressed: distributors.isLoading
                ? null
                : () => ref.invalidate(provider),
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: distributors.when(
        // Skeleton placeholders, like the Dashboard's loading state.
        loading: () => const Padding(
          padding: EdgeInsets.all(14),
          child: Pulse(
            child: Column(
              children: [
                SkeletonBox(height: 64), // distributor bar
                SizedBox(height: 12),
                SkeletonBox(height: 120),
                SizedBox(height: 10),
                SkeletonBox(height: 120),
              ],
            ),
          ),
        ),
        error: (error, _) => _CenteredMessage(
          icon: Icons.wifi_off_rounded,
          title: 'Couldn’t load distributors',
          message: error is AppException
              ? error.message
              : 'Unable to load distributors. Please try again.',
          action: OutlinedButton(
            onPressed: () => ref.invalidate(provider),
            child: const Text('Retry'),
          ),
        ),
        data: (options) {
          final selected = options
              .where((distributor) => distributor.id == _selectedDistributorId)
              .firstOrNull;

          // Compact layout: a slim distributor bar on top, and the items
          // list fills all the remaining space below it.
          return SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                  child: _DistributorBar(
                    selected: selected,
                    enabled: options.isNotEmpty,
                    onTap: () => _pickDistributor(options, selected),
                  ),
                ),
                Expanded(
                  child: selected == null
                      ? _CenteredMessage(
                          icon: Icons.local_shipping_rounded,
                          title: options.isEmpty
                              ? 'No distributors found.'
                              : 'Select a distributor to get started',
                          message: options.isEmpty
                              ? null
                              : 'Tap the bar above to choose a distributor '
                                    'and see its items.',
                        )
                      : ProviderScope(
                          key: ValueKey(selected.id),
                          overrides: [
                            itemsCategoryFilterProvider.overrideWith(
                              ItemsCategoryFilter.new,
                            ),
                            itemsListProvider.overrideWith(
                              ItemsListController.new,
                            ),
                          ],
                          child: ItemsScreen(
                            itemFooterBuilder: (item) => _QuantityField(
                              key: ValueKey('qty-${item.id}'),
                              initialValue: _quantities.value[item.id],
                              onChanged: (qty) => _setQuantity(item.id, qty),
                            ),
                          ),
                        ),
                ),
                if (selected != null)
                  ValueListenableBuilder<Map<int, int>>(
                    valueListenable: _quantities,
                    builder: (context, quantities, _) => _SubmitBar(
                      itemCount: quantities.length,
                      submitting: _submitting,
                      onSubmit: quantities.isEmpty
                          ? null
                          : () => _submit(selected),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Slim, tappable bar showing the selected distributor (or a placeholder).
/// Styled like the Dashboard's "Go to" tiles.
class _DistributorBar extends StatelessWidget {
  const _DistributorBar({
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final Distributor? selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final distributor = selected;
    final details = distributor == null
        ? 'Tap to choose'
        : _detailsOf(distributor);

    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('distributor-selector'),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                distributor == null
                    ? ToneIcon(
                        tone: kTones.first,
                        icon: Icons.local_shipping_rounded,
                      )
                    : ToneIcon(
                        tone: toneFor(distributor.id),
                        text: initialsOf(distributor.name),
                      ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        distributor?.name ?? 'Select a distributor',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.cardTitle.copyWith(
                          color: distributor == null
                              ? AppColors.textMuted
                              : AppColors.textPrimary,
                        ),
                      ),
                      if (details.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          details,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.unfold_more_rounded,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom-sheet picker, matching the Attendance shop/beat sheet.
class _DistributorPicker extends StatefulWidget {
  const _DistributorPicker({required this.options, this.selectedId});

  final List<Distributor> options;
  final int? selectedId;

  @override
  State<_DistributorPicker> createState() => _DistributorPickerState();
}

class _DistributorPickerState extends State<_DistributorPicker> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.options.where((distributor) {
      return [
        distributor.name,
        distributor.label,
        distributor.state ?? '',
      ].any((value) => value.toLowerCase().contains(_query));
    }).toList();

    const fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: AppColors.border),
    );

    return SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.activeBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.local_shipping_rounded,
                    color: AppColors.activeFg,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Opening stock', style: AppTextStyles.caption),
                      const SizedBox(height: 3),
                      Text(
                        'Select distributor',
                        style: AppTextStyles.cardTitle.copyWith(fontSize: 22),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() {
                _query = value.trim().toLowerCase();
              }),
              textInputAction: TextInputAction.search,
              style: AppTextStyles.label,
              decoration: InputDecoration(
                hintText: 'Search by name, label or state',
                hintStyle: AppTextStyles.caption,
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.textMuted,
                ),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(
                          Icons.cancel_rounded,
                          color: AppColors.textMuted,
                        ),
                      ),
                filled: true,
                fillColor: AppColors.card,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: fieldBorder,
                enabledBorder: fieldBorder,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
            child: Text(
              '${filtered.length} distributors'
              '${_query.isEmpty ? '' : ' found'}',
              style: AppTextStyles.caption,
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No matching distributors.\nTry another search.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.secondary,
                      ),
                    ),
                  )
                : ListView.separated(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final distributor = filtered[index];
                      return _DistributorTile(
                        distributor: distributor,
                        selected: distributor.id == widget.selectedId,
                        onTap: () => Navigator.pop(context, distributor.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _DistributorTile extends StatelessWidget {
  const _DistributorTile({
    required this.distributor,
    required this.selected,
    required this.onTap,
  });

  final Distributor distributor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final details = _detailsOf(distributor);

    return Material(
      key: ValueKey('distributor-option-${distributor.id}'),
      color: selected ? AppColors.activeBg : AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.okBorder : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ToneIcon(
                tone: toneFor(distributor.id),
                text: initialsOf(distributor.name),
                size: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      distributor.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.label,
                    ),
                    if (details.isNotEmpty)
                      Text(
                        details,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              selected
                  ? const Icon(
                      Icons.check_circle_rounded,
                      size: 22,
                      color: AppColors.activeFg,
                    )
                  : const Icon(
                      Icons.chevron_right_rounded,
                      size: 22,
                      color: AppColors.textMuted,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuantityField extends StatelessWidget {
  const _QuantityField({
    super.key,
    required this.initialValue,
    required this.onChanged,
  });

  final int? initialValue;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    const fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: AppColors.border),
    );

    return Row(
      children: [
        const Icon(
          Icons.inventory_rounded,
          size: 18,
          color: AppColors.textMuted,
        ),
        const SizedBox(width: 6),
        Expanded(child: Text('Opening qty', style: AppTextStyles.secondary)),
        SizedBox(
          width: 110,
          child: TextFormField(
            initialValue: initialValue?.toString(),
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: AppTextStyles.label,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            onChanged: (value) => onChanged(int.tryParse(value)),
            decoration: InputDecoration(
              isDense: true,
              hintText: '0',
              hintStyle: AppTextStyles.caption,
              filled: true,
              fillColor: AppColors.background,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 10,
              ),
              border: fieldBorder,
              enabledBorder: fieldBorder,
            ),
          ),
        ),
      ],
    );
  }
}

/// Bottom bar with the entered-items count and the Submit button,
/// styled like the footer of the Attendance sheet.
class _SubmitBar extends StatelessWidget {
  const _SubmitBar({
    required this.itemCount,
    required this.submitting,
    required this.onSubmit,
  });

  final int itemCount;
  final bool submitting;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final hint = itemCount == 0
        ? 'Enter quantities to submit'
        : '$itemCount item${itemCount == 1 ? '' : 's'} entered';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.playlist_add_check_rounded,
            size: 20,
            color: AppColors.activeFg,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(hint, style: AppTextStyles.caption)),
          const SizedBox(width: 12),
          FilledButton.icon(
            key: const ValueKey('submit-stock'),
            onPressed: submitting ? null : onSubmit,
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: submitting
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.send_rounded, size: 18),
            label: const Text('Submit'),
          ),
        ],
      ),
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.activeBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.activeFg, size: 32),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: AppTextStyles.cardTitle,
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: AppTextStyles.secondary,
              ),
            ],
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      ),
    );
  }
}

/// "label · state" text for a distributor (empty parts skipped).
String _detailsOf(Distributor distributor) => [
  distributor.label,
  distributor.state,
].whereType<String>().where((value) => value.trim().isNotEmpty).join(' · ');
