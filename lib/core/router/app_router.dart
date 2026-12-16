import 'package:jivodsr/features/attendance/presentation/screens/attendance.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_controller.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_providers.dart';
import 'package:jivodsr/features/auth/presentation/screens/login_screen.dart';
import 'package:jivodsr/features/auth/presentation/screens/splash_screen.dart';
import 'package:jivodsr/features/dashboard/presentation/screens/dashboard.dart';
import 'package:jivodsr/core/router/shell/sales_workspace.dart';
import 'package:jivodsr/features/newshop/presentation/screens/new_shop_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:jivodsr/features/distributorStock/opening/presentation/screens/distributorscreen.dart';
import 'package:jivodsr/features/items/presentation/screens/items_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:jivodsr/core/router/router_refresh.dart';
import 'package:jivodsr/core/router/routes.dart';
import 'package:jivodsr/core/router/shell/main_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = RouterRefreshNotifier();
  ref.onDispose(() {
    refreshNotifier.dispose();
  });

  ref.listen<AuthStatus>(authControllerProvider, (previous, next) {
    refreshNotifier.refresh();
  });

  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authStatus = ref.read(authControllerProvider);
      final currentLocation = state.matchedLocation;

      final isOnSplash = currentLocation == Routes.splash;
      final isOnLogin = currentLocation == Routes.login;

      if (authStatus == AuthStatus.loading) {
        return isOnSplash ? null : Routes.splash;
      }

      if (authStatus == AuthStatus.unauthenticated) {
        return isOnLogin ? null : Routes.login;
      }

      if (authStatus == AuthStatus.authenticated) {
        if (isOnSplash || isOnLogin) {
          return Routes.dashboard;
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: Routes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: Routes.items,
        builder: (context, state) => Scaffold(
          appBar: AppBar(title: const Text('Items')),
          body: const ItemsScreen(),
        ),
      ),
      GoRoute(
        path: Routes.newShop,
        builder: (context, state) => const NewShopScreen(),
      ),
      GoRoute(
        path: Routes.distributors,
        builder: (context, state) => const Distributorscreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationshell) {
          return MainShell(
            navigationShell: navigationshell,
            location: state.uri.path,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.dashboard,
                builder: (context, state) {
                  return const DashboardScreen();
                },
              ),
            ],
          ),

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.shops,
                builder: (context, state) {
                  return const SalesWorkspace();
                },
              ),
            ],
          ),

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.attendance,
                builder: (context, state) {
                  return const AttendanceScreen();
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
