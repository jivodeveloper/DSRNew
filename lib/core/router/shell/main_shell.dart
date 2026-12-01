import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:jivodsr/core/router/routes.dart';
import 'package:jivodsr/features/attendance/presentation/providers/attendance_providers.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_providers.dart';
import 'package:jivodsr/features/dashboard/presentation/providers/dashboard_provider.dart';

class MainShell extends ConsumerWidget {
  const MainShell({
    required this.navigationShell,
    required this.location,
    super.key,
  });

  final StatefulNavigationShell navigationShell;
  final String location;

  void _changeTab(int index, WidgetRef ref) {
    // 1 = Shops, 2 = Attendance
    if (index == 1 || index == 2) {
      ref.invalidate(attendanceTodayProvider);
    }

    if (index == 2) {
      ref.invalidate(attendanceMonthProvider);
    }

    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = navigationShell.currentIndex;
    final details = ref.watch(userDetailsProvider).value;
    final isPromoter = details?.isPromoter ?? false;
    final salesLabel = details == null
        ? 'Sales'
        : isPromoter
        ? 'Sales Entry'
        : 'Shops';
    final salesIcon = isPromoter
        ? Icons.receipt_long_outlined
        : Icons.storefront_outlined;
    final titles = ['Dashboard', salesLabel, 'Attendance'];

    return Scaffold(
      appBar: AppBar(title: Text(titles[currentIndex])),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [

              const DrawerHeader(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      child: Icon(Icons.person_outline, size: 30),
                    ),

                    SizedBox(width: 16),

                    Expanded(
                      child: Text(
                        'Jivo DSR',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              ListTile(
                leading: const Icon(Icons.dashboard_outlined),
                title: const Text('Dashboard'),
                selected: currentIndex == 0,
                onTap: () {
                  Navigator.pop(context);
                  _changeTab(0, ref);
                },
              ),

              ListTile(
                leading: Icon(salesIcon),
                title: Text(salesLabel),
                selected: currentIndex == 1,
                onTap: () {
                  Navigator.pop(context);
                  _changeTab(1, ref);
                },
              ),

              ListTile(
                leading: const Icon(Icons.event_available_outlined),
                title: const Text('Attendance'),
                selected: currentIndex == 2,
                onTap: () {
                  Navigator.pop(context);
                  _changeTab(2, ref);
                },
              ),

              ListTile(
                leading: const Icon(Icons.category_outlined),
                title: const Text('Categories & Items'),
                onTap: () {
                  Navigator.pop(context);
                  context.push(Routes.items);
                },
              ),

              ListTile(
                leading: const Icon(Icons.category_outlined),
                title: const Text('Stock & Distributors'),
                onTap: () {
                  Navigator.pop(context);
                  context.push(Routes.distributors);
                },
              ),

              const Divider(),

              const Spacer(),

              const Divider(),

              ListTile(
                leading: Icon(
                  Icons.logout,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  'Logout',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () {
                  Navigator.pop(context);
                  ref.read(authControllerProvider.notifier).logout();
                },
              ),
              
            ],
          ),
        ),
      ),

      body: navigationShell,

      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) => _changeTab(index, ref),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),

          NavigationDestination(
            icon: Icon(salesIcon),
            selectedIcon: Icon(
              isPromoter ? Icons.receipt_long : Icons.storefront,
            ),
            label: salesLabel,
          ),

          const NavigationDestination(
            icon: Icon(Icons.event_available_outlined),
            selectedIcon: Icon(Icons.event_available),
            label: 'Attendance',
          ),
          
        ],
      ),
    );
  }

}
