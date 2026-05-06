import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../data/models/app_user.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/cart/presentation/pos_screen.dart';
import '../features/products/presentation/product_management_screen.dart';
import '../features/reports/presentation/reports_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import 'providers.dart';

class PosApp extends ConsumerWidget {
  const PosApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final settings = ref.watch(settingsControllerProvider).valueOrNull;

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: settings?.darkMode == true ? ThemeMode.dark : ThemeMode.light,
      home: auth.isAuthenticated
          ? DashboardScreen(user: auth.user!)
          : const LoginScreen(),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.user,
    super.key,
  });

  final AppUser user;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final bool isAdmin = widget.user.role == UserRole.admin;
    final List<Widget> pages = <Widget>[
      PosScreen(user: widget.user),
      if (isAdmin) const ProductManagementScreen(),
      if (isAdmin) const ReportsScreen(),
      if (isAdmin) const SettingsScreen(),
    ];
    final List<NavigationDestination> destinations = <NavigationDestination>[
      const NavigationDestination(icon: Icon(Icons.point_of_sale), label: 'Sell'),
      if (isAdmin)
        const NavigationDestination(icon: Icon(Icons.inventory_2), label: 'Products'),
      if (isAdmin)
        const NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Reports'),
      if (isAdmin)
        const NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
    ];

    return Consumer(
      builder: (context, ref, _) {
        final bool showBottomNav = destinations.length >= 2;
        return Scaffold(
          appBar: AppBar(
            title: Text('${AppConstants.appName} - ${widget.user.name}'),
            actions: <Widget>[
              TextButton(
                onPressed: () => ref.read(authControllerProvider.notifier).logout(),
                child: const Text('Logout'),
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: pages[_index],
          ),
          bottomNavigationBar: showBottomNav
              ? NavigationBar(
                  selectedIndex: _index,
                  destinations: destinations,
                  onDestinationSelected: (index) => setState(() => _index = index),
                )
              : null,
        );
      },
    );
  }
}
