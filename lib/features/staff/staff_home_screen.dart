import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../auth/auth_service.dart';
import 'listings_tab.dart';
import 'managers_tab.dart';
import 'overview_tab.dart';
import 'staff_service.dart';
import 'users_tab.dart';

class StaffHomeScreen extends StatefulWidget {
  const StaffHomeScreen({super.key});

  @override
  State<StaffHomeScreen> createState() => _StaffHomeScreenState();
}

class _StaffHomeScreenState extends State<StaffHomeScreen> {
  String? _role;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    String? role;
    try {
      role = await StaffService().myRole();
    } catch (_) {}
    if (!mounted) return;
    if (role != 'admin' && role != 'manager') {
      context.go('/home'); // customers and owners can't be here
      return;
    }
    setState(() => _role = role);
  }

  @override
  Widget build(BuildContext context) {
    if (_role == null) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator(color: AppColors.red)));
    }
    final isAdmin = _role == 'admin';

    final pages = <_Page>[
      if (isAdmin)
        const _Page('Overview', Icons.dashboard_outlined, OverviewTab()),
      const _Page('Listings', Icons.home_work_outlined, ListingsTab()),
      const _Page('Users', Icons.people_outline, UsersTab()),
      if (isAdmin)
        const _Page('Managers', Icons.badge_outlined, ManagersTab()),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(isAdmin ? 'Admin Panel' : 'Manager Panel'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService().signOut();
              if (context.mounted) context.go('/welcome');
            },
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: pages.map((p) => p.widget).toList(),
        ),
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: AppColors.surface,
          indicatorColor: Colors.transparent,
          iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
              color: s.contains(WidgetState.selected)
                  ? AppColors.red
                  : AppColors.textMuted)),
          labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
              fontSize: 12,
              color: s.contains(WidgetState.selected)
                  ? AppColors.red
                  : AppColors.textMuted)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: [
            for (final p in pages)
              NavigationDestination(icon: Icon(p.icon), label: p.title),
          ],
        ),
      ),
    );
  }
}

class _Page {
  final String title;
  final IconData icon;
  final Widget widget;
  const _Page(this.title, this.icon, this.widget);
}