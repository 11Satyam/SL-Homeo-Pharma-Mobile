import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/responsive.dart';
import '../core/theme.dart';
import 'dashboard_page.dart';
import 'order_page.dart';
import 'party_page.dart';
import 'more_page.dart';

class FieldShell extends StatefulWidget {
  const FieldShell({super.key});
  @override
  State<FieldShell> createState() => _FieldShellState();
}

class _FieldShellState extends State<FieldShell> {
  int selected = 0;
  DateTime? _lastBackAt;
  final pages = const [DashboardPage(), OrderPage(), PartyPage(), MorePage()];

  Future<void> _handleBack() async {
    if (selected != 0) {
      setState(() => selected = 0);
      return;
    }

    final now = DateTime.now();
    final last = _lastBackAt;
    if (last == null || now.difference(last) > const Duration(seconds: 2)) {
      _lastBackAt = now;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Press back again to exit'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    await SystemNavigator.pop();
  }

  static const _destinations = [
    (icon: Icons.home_outlined, selected: Icons.home, label: 'Home'),
    (
      icon: Icons.receipt_long_outlined,
      selected: Icons.receipt_long,
      label: 'Orders',
    ),
    (icon: Icons.people_outline, selected: Icons.people, label: 'Party'),
    (icon: Icons.more_horiz, selected: Icons.more_horiz, label: 'More'),
  ];

  /// Side rail on tablets and in phone landscape, where vertical space is
  /// scarce; bottom bar otherwise.
  bool _useRail(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.width >= Breakpoints.expanded ||
        (size.width >= Breakpoints.medium && size.height < 500);
  }

  Widget _rail() {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: NavigationRail(
              selectedIndex: selected,
              onDestinationSelected: (v) => setState(() => selected = v),
              labelType: NavigationRailLabelType.all,
              backgroundColor: AppColors.surface,
              indicatorColor: AppColors.primary.withValues(alpha: 0.15),
              selectedIconTheme: const IconThemeData(color: AppColors.primary),
              unselectedIconTheme: const IconThemeData(
                color: AppColors.textSecondary,
              ),
              selectedLabelTextStyle: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
              unselectedLabelTextStyle: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
              destinations: [
                for (final item in _destinations)
                  NavigationRailDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selected),
                    label: Text(item.label),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final useRail = _useRail(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          flexibleSpace: Container(
            decoration: const BoxDecoration(gradient: AppColors.gradient),
          ),
          title: const Row(
            children: [
              Icon(Icons.spa_rounded, color: Colors.white, size: 22),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'SL HOMOEO PHARMA',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              onPressed: () => setState(() => selected = 3),
              icon: const Icon(Icons.notifications_none, color: Colors.white),
            ),
          ],
        ),
        body: useRail
            ? Row(
                children: [
                  SafeArea(right: false, child: _rail()),
                  const VerticalDivider(width: 1, thickness: 1),
                  Expanded(child: pages[selected]),
                ],
              )
            : pages[selected],
        bottomNavigationBar: useRail
            ? null
            : NavigationBar(
                selectedIndex: selected,
                onDestinationSelected: (v) => setState(() => selected = v),
                destinations: [
                  for (final item in _destinations)
                    NavigationDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(item.selected),
                      label: item.label,
                    ),
                ],
              ),
      ),
    );
  }
}
