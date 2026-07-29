import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

// --- Shared Theme Constants ---
// Extracted so every page (dashboard, sites, attendance, etc.) uses the
// exact same palette instead of redefining these colors locally.
class AppColors {
  AppColors._();

  static const Color background = Color(0xFF071525);
  static const Color sidebar = Color(0xFF08192D);
  static const Color panel = Color(0xFF10243B);
  static const Color border = Color(0xFF21364D);
  static const Color muted = Color(0xFF9AAAC0);
  static const Color blue = Color(0xFF247BFF);
}

// --- Navigation Item Model ---
class NavItemModel {
  const NavItemModel({
    required this.icon,
    required this.label,
    required this.route,
  });

  final IconData icon;
  final String label;
  final String route;
}

// Single source of truth for the sidebar. Add a new page here and it will
// automatically show up in the nav — just remember to also register the
// route in lib/config/router.dart.
const List<NavItemModel> navigationItems = <NavItemModel>[
  NavItemModel(icon: Icons.dashboard_outlined, label: 'Dashboard', route: '/'),
  NavItemModel(icon: Icons.groups_outlined, label: 'Workers', route: '/workers'),
  NavItemModel(icon: Icons.location_city_outlined, label: 'Sites', route: '/sites'),
  NavItemModel(icon: Icons.calendar_month_outlined, label: 'Attendance', route: '/attendance'),
  NavItemModel(icon: Icons.payments_outlined, label: 'Wages', route: '/wages'),
  NavItemModel(icon: Icons.account_balance_wallet_outlined, label: 'Advances', route: '/advances'),
  NavItemModel(icon: Icons.assignment_outlined, label: 'Work Entries', route: '/work-entries'),
  NavItemModel(icon: Icons.inventory_2_outlined, label: 'Materials', route: '/materials'),
  NavItemModel(icon: Icons.receipt_long_outlined, label: 'Salary Settlement', route: '/settlement'),
  NavItemModel(icon: Icons.description_outlined, label: 'Reports', route: '/reports'),
  NavItemModel(icon: Icons.backup_outlined, label: 'Backup & Restore', route: '/backup'),
  NavItemModel(icon: Icons.notifications_none, label: 'Notifications', route: '/notifications'),
  NavItemModel(icon: Icons.settings_outlined, label: 'Settings', route: '/settings'),
];

/// The dark sidebar with logo, nav list, and DB status card.
/// Used both as a permanent side panel (wide screens) and inside a
/// [Drawer] (narrow screens) — see [AppShell].
class AppSidebar extends StatelessWidget {
  const AppSidebar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 242,
      decoration: const BoxDecoration(
        color: AppColors.sidebar,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 25, 20, 20),
            child: Row(
              children: <Widget>[
                Image.asset(
                  'assets/logo/logo.png',
                  width: 46,
                  height: 46,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.construction_rounded,
                    size: 40,
                    color: AppColors.blue,
                  ),
                ),
                const SizedBox(width: 11),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('AKS', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
                    Text('WorkerTrack', style: TextStyle(fontSize: 16, color: Color(0xFF24C8EF), fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 27),
            child: Text('Worker Management System', style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: navigationItems.length,
              itemBuilder: (context, index) {
                final item = navigationItems[index];
                return _NavItem(
                  icon: item.icon,
                  label: item.label,
                  route: item.route,
                );
              },
            ),
          ),
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: AppColors.panel,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppColors.border),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text('Database Status', style: TextStyle(fontSize: 13)),
                    SizedBox(width: 6),
                    Icon(Icons.circle, size: 9, color: Color(0xFF21C77A)),
                  ],
                ),
                SizedBox(height: 6),
                Text('Connected', style: TextStyle(color: Color(0xFF21C77A), fontWeight: FontWeight.w700)),
                SizedBox(height: 3),
                Text('SQLite (Offline)', style: TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
          const Center(
            child: Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Text('AKS WorkerTrack v1.0.0', style: TextStyle(color: AppColors.muted, fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.route,
  });

  final IconData icon;
  final String label;
  final String route;

  @override
  Widget build(BuildContext context) {
    final String currentRoute = GoRouterState.of(context).uri.path;
    final bool isSelected = currentRoute == route;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.blue : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        onTap: () {
          if (Scaffold.of(context).isDrawerOpen) {
            Navigator.of(context).pop();
          }
          if (!isSelected) {
            context.go(route);
          }
        },
        visualDensity: VisualDensity.compact,
        leading: Icon(icon, color: isSelected ? Colors.white : const Color(0xFFC3D0DF)),
        title: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFFD6DFE9),
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// Reusable page scaffold: sidebar on wide screens, drawer on narrow ones,
/// plus a simple title bar. Pages like Sites/Attendance/Wages/etc. wrap
/// their content in this so the whole app has a consistent shell without
/// each page having to rebuild the sidebar itself.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.floatingActionButton,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    final bool compact = MediaQuery.sizeOf(context).width < 1050;

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: compact ? const Drawer(child: AppSidebar()) : null,
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        child: Row(
          children: <Widget>[
            if (!compact) const AppSidebar(),
            Expanded(
              child: Column(
                children: <Widget>[
                  Container(
                    height: 62,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: const BoxDecoration(
                      color: AppColors.background,
                      border: Border(bottom: BorderSide(color: AppColors.border)),
                    ),
                    child: Row(
                      children: <Widget>[
                        if (compact)
                          Builder(
                            builder: (context) => IconButton(
                              icon: const Icon(Icons.menu),
                              onPressed: () => Scaffold.of(context).openDrawer(),
                            ),
                          ),
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                          ),
                        ),
                        ...?actions,
                      ],
                    ),
                  ),
                  Expanded(child: body),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Simple "coming soon" placeholder body for sections not built out yet.
class ComingSoonBody extends StatelessWidget {
  const ComingSoonBody({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 56, color: const Color(0xFF4D637B)),
          const SizedBox(height: 14),
          Text(
            '$label\n(UI Coming Soon)',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 15),
          ),
        ],
      ),
    );
  }
}
