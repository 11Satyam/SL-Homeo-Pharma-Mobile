import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/responsive.dart';
import '../core/theme.dart';
import '../providers/attendance_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/collection_history_provider.dart';
import '../providers/collection_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/expense_category_provider.dart';
import '../providers/expense_history_provider.dart';
import '../providers/expense_provider.dart';
import '../providers/order_list_provider.dart';
import '../providers/party_provider.dart';
import '../providers/product_provider.dart';
import 'attendance_page.dart';
import 'collection_expense_page.dart';
import 'expense_page.dart';
import 'route_page.dart';
import 'login_page.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.loginResponse?.user;
    final distributor = auth.loginResponse?.distributor;

    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: centeredPadding(
          constraints.maxWidth,
          maxWidth: Breakpoints.content,
          horizontal: 12,
          top: 12,
          bottom: 12,
        ),
        children: [
          Card(
            elevation: 0,
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: Text(
                  _initials(user?.name),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              title: Text(
                user?.name.trim().isNotEmpty == true
                    ? user!.name.trim()
                    : 'User',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                [
                  if ((user?.role ?? '').trim().isNotEmpty)
                    _titleCase(user!.role),
                  if ((user?.mobile ?? '').trim().isNotEmpty)
                    user!.mobile.trim(),
                  if ((distributor?.name ?? '').trim().isNotEmpty)
                    distributor!.name.trim(),
                ].join(' · '),
              ),
            ),
          ),
          _MoreTile(
            title: 'Attendance',
            icon: Icons.fingerprint,
            page: const AttendancePage(),
          ),
          _MoreTile(
            title: 'Collection',
            icon: Icons.payments_outlined,
            page: const CollectionExpensePage(),
          ),
          _MoreTile(
            title: 'Expense Management',
            icon: Icons.receipt_long_rounded,
            page: const ExpensePage(),
          ),
          _MoreTile(
            title: 'My Route',
            icon: Icons.route,
            page: const RoutePage(),
          ),
          Card(
            elevation: 0,
            child: ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Settings'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Settings page can be added here.'),
                ),
              ),
            ),
          ),
          Card(
            elevation: 0,
            child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout', style: TextStyle(color: Colors.red)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _confirmLogout(context),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.logout_rounded, color: Colors.red, size: 40),
        title: const Text('Logout?'),
        content: const Text(
          'Are you sure you want to logout? All local app data will be cleared and you will need to log in again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Logout',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;

    context.read<AttendanceProvider>().clear();
    context.read<DashboardProvider>().clear();
    context.read<PartyProvider>().clear();
    context.read<ProductProvider>().clear();
    context.read<CartProvider>().clearAll();
    context.read<CollectionProvider>().clear();
    context.read<CollectionHistoryProvider>().clear();
    context.read<ExpenseProvider>().clear();
    context.read<ExpenseCategoryProvider>().clear();
    context.read<ExpenseHistoryProvider>().clear();
    context.read<OrderListProvider>().clear();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  String _initials(String? name) {
    final parts = (name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _titleCase(String value) {
    return value
        .trim()
        .replaceAll('_', ' ')
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .map(
          (part) =>
              '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
        )
        .join(' ');
  }
}

class _MoreTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget page;
  const _MoreTile({
    required this.title,
    required this.icon,
    required this.page,
  });

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    child: ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: () =>
          Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
    ),
  );
}
