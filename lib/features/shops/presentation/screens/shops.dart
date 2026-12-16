import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:jivodsr/core/router/routes.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/core/theme/app_text_styles.dart';
import 'package:jivodsr/core/widgets/segmented_switch.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_status.dart';
import 'package:jivodsr/features/attendance/presentation/providers/attendance_providers.dart';
import 'package:jivodsr/features/shops/domain/entities/shop.dart';
import 'package:jivodsr/features/shops/domain/entities/shop_section.dart';
import 'package:jivodsr/features/shops/presentation/providers/shops_provider.dart';
import 'package:jivodsr/features/salesentry/presentation/screens/so_salesentry.dart';

class Shops extends ConsumerStatefulWidget {
  const Shops({super.key});

  @override
  ConsumerState<Shops> createState() => _ShopsState();
}

class _ShopsState extends ConsumerState<Shops> {
  Future<void> _openNewShop() async {
    final submitted = await context.push<bool>(Routes.newShop);
    if (!mounted || submitted != true) return;
    ref.invalidate(shopsProvider);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Shop request submitted.')));
  }

  ShopSection _selectedSection = ShopSection.allShops;
  String get _emptyMessage => switch (_selectedSection) {
    ShopSection.allShops => 'No assigned shops found.',
    ShopSection.beat => 'No shops found for today’s selected beat.',
    ShopSection.distributors => 'No distributors found.',
    ShopSection.uncovered => 'No uncovered shops found.',
  };

  @override
  Widget build(BuildContext context) {
    // final provider = shopsProvider(_selectedSection);
    // final shopsAsync = ref.watch(provider);
    final attendanceAsync = ref.watch(attendanceTodayProvider);

    if (attendanceAsync.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (attendanceAsync.hasError) {
      return Center(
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
      );
    }

    final today = attendanceAsync.requireValue;
    final canViewShops =
        today.status == AttendanceStatus.present ||
        today.status == AttendanceStatus.halfDay;

    if (!canViewShops) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: const BoxDecoration(
                        color: AppColors.absentBg,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.storefront_outlined,
                        size: 36,
                        color: AppColors.absentFg,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Shops unavailable today',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.cardTitle.copyWith(fontSize: 21),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'You’re marked absent today. Shop access will be '
                      'available on a day you mark attendance as present.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.secondary.copyWith(height: 1.5),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.absentBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.absentBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cancel_outlined,
                            size: 16,
                            color: AppColors.absentFg,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            today.status?.label ?? 'Attendance not marked',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.absentFg,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: () {
                        ref.invalidate(attendanceTodayProvider);
                      },
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Check attendance again'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    final provider = shopsProvider(_selectedSection);
    final shopsAsync = ref.watch(provider);
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('new-shop-button'),
        onPressed: _openNewShop,
        icon: const Icon(Icons.add_business_outlined),
        label: const Text('New shop'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  Icon(Icons.receipt_long_outlined, color: AppColors.activeFg),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Select a shop below and tap New sale to enter a sale.',
                    ),
                  ),
                ],
              ),
            ),
            SegmentedSwitch<ShopSection>(
              options: const {
                ShopSection.allShops: 'All shops',
                ShopSection.beat: 'Beat',
                ShopSection.distributors: 'Distributors',
                ShopSection.uncovered: 'Uncovered',
              },
              selected: _selectedSection,
              onChanged: (section) {
                setState(() {
                  _selectedSection = section;
                });
              },
            ),
            const SizedBox(height: 16),
            Expanded(
              child: shopsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 40,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Unable to load shops.',
                        style: AppTextStyles.secondary,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => ref.invalidate(provider),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
                data: (page) => RefreshIndicator(
                  onRefresh: () => ref.refresh(provider.future),
                  child: page.results.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 80),
                            const Icon(
                              Icons.storefront_outlined,
                              size: 48,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _emptyMessage,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.secondary,
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 88),
                          key: PageStorageKey(_selectedSection),
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: page.results.length + 1,
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  'Showing ${page.results.length} of '
                                  '${page.count}',
                                  style: AppTextStyles.caption,
                                ),
                              );
                            }

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _ShopCard(shop: page.results[index - 1]),
                            );
                          },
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

class _ShopCard extends StatelessWidget {
  const _ShopCard({required this.shop});

  final Shop shop;

  Future<void> _openLink(
    BuildContext context,
    Uri uri,
    String errorMessage,
  ) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // The device may not have an app that can handle this link.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(errorMessage)));
  }

  @override
  Widget build(BuildContext context) {
    final address = shop.address;
    final mobile = shop.mobileNo;
    final type = shop.typeName;
    final visited = shop.visitedThisMonth;
    final latitude = shop.latitude;
    final longitude = shop.longitude;
    final hasCoordinates =
        latitude != null &&
        longitude != null &&
        latitude.isFinite &&
        longitude.isFinite &&
        latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180;
    final mapQuery = hasCoordinates ? '$latitude,$longitude' : address?.trim();
    final mapUri = mapQuery == null || mapQuery.isEmpty
        ? null
        : Uri.https('www.google.com', '/maps/search/', {
            'api': '1',
            'query': mapQuery,
          });
    final phone = mobile?.trim().replaceAll(RegExp(r'[\s().-]'), '');
    final callUri = phone != null && RegExp(r'^\+?\d+$').hasMatch(phone)
        ? Uri(scheme: 'tel', path: phone)
        : null;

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
                const Icon(
                  Icons.storefront_outlined,
                  color: AppColors.activeFg,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(shop.retailerName, style: AppTextStyles.label),
                ),
              ],
            ),
            if (type != null && type.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(type, style: AppTextStyles.caption),
            ],
            if (address != null && address.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(address, style: AppTextStyles.secondary),
                  ),
                ],
              ),
            ],
            if (mobile != null && mobile.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.phone_outlined,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(child: Text(mobile, style: AppTextStyles.secondary)),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  visited ? Icons.check_circle_outline : Icons.schedule,
                  size: 16,
                  color: visited ? AppColors.activeFg : AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    visited ? 'Visited this month' : 'Not visited this month',
                    style: AppTextStyles.caption.copyWith(
                      color: visited ? AppColors.activeFg : AppColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: mapUri == null
                      ? 'Location unavailable'
                      : 'Open shop location',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.activeBg,
                    foregroundColor: AppColors.activeFg,
                  ),
                  onPressed: mapUri == null
                      ? null
                      : () => _openLink(
                          context,
                          mapUri,
                          'Unable to open the shop location.',
                        ),
                  icon: const Icon(Icons.location_on_outlined, size: 20),
                ),
                const SizedBox(width: 6),
                IconButton.filledTonal(
                  tooltip: callUri == null
                      ? 'Phone number unavailable'
                      : 'Call shop',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.activeBg,
                    foregroundColor: AppColors.activeFg,
                  ),
                  onPressed: callUri == null
                      ? null
                      : () => _openLink(
                          context,
                          callUri,
                          'Unable to open the phone dialer.',
                        ),
                  icon: const Icon(Icons.call_outlined, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                key: ValueKey('new-sale-${shop.retailerId}'),
                icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                label: const Text('New sale'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.activeBg,
                  foregroundColor: AppColors.activeFg,
                ),
                onPressed: () =>
                    Navigator.of(context, rootNavigator: true).push(
                      MaterialPageRoute<void>(
                        builder: (context) => SoSalesentry(shop: shop),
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
