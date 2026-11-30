import 'package:flutter/material.dart';

import '../app/constants.dart';
import '../app/theme.dart';

/// Wrapper layout yang menampilkan bottom navigation (mobile)
/// atau sidebar (web/tablet) berdasarkan lebar layar.
///
/// Daftar menu DIISI OLEH PEMANGGIL lewat [items] (lihat `navItemsUntuk`),
/// supaya pelanggan tidak melihat menu khusus admin seperti "Pengguna".
/// Bila [items] null, dipakai menu default 4 tab (tanpa Kelola Pengguna).
class AppScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final int currentIndex;
  final ValueChanged<int> onNavTap;
  final Widget? floatingActionButton;
  final List<Widget>? actions;
  final List<NavItem>? items;

  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    required this.currentIndex,
    required this.onNavTap,
    this.floatingActionButton,
    this.actions,
    this.items,
  });

  static const List<NavItem> _navDefault = [
    NavItem(
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard,
        label: AppConstants.navDashboard),
    NavItem(
        icon: Icons.watch_outlined,
        activeIcon: Icons.watch,
        label: AppConstants.navWatchList),
    NavItem(
        icon: Icons.notifications_outlined,
        activeIcon: Icons.notifications,
        label: AppConstants.navReminder),
    NavItem(
        icon: Icons.receipt_long_outlined,
        activeIcon: Icons.receipt_long,
        label: AppConstants.navRiwayat),
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 600;

    if (isWide) {
      return _buildWide(context);
    }
    return _buildNarrow(context);
  }

  List<NavItem> get _menu => items ?? _navDefault;

  Widget _buildNarrow(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: body,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: onNavTap,
        items: _menu
            .map((e) => BottomNavigationBarItem(
                  icon: Icon(e.icon),
                  activeIcon: Icon(e.activeIcon),
                  label: e.label,
                ))
            .toList(),
      ),
    );
  }

  Widget _buildWide(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: currentIndex,
            onDestinationSelected: onNavTap,
            labelType: NavigationRailLabelType.all,
            selectedIconTheme: const IconThemeData(color: AppColors.primary),
            selectedLabelTextStyle: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w500,
            ),
            destinations: _menu
                .map((e) => NavigationRailDestination(
                      icon: Icon(e.icon),
                      selectedIcon: Icon(e.activeIcon),
                      label: Text(e.label),
                    ))
                .toList(),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: body),
        ],
      ),
      floatingActionButton: floatingActionButton,
    );
  }
}

class NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}
