import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/attendance_format.dart';
import '../core/responsive.dart';
import '../models/dashboard_data.dart';
import '../providers/attendance_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/dashboard_skeleton.dart';
import '../widgets/punch_slider.dart';
import 'attendance_page.dart';
import 'collection_expense_page.dart';
import 'expense_page.dart';
import 'new_order_page.dart';
import 'order_page.dart';
import 'party_page.dart';
import 'route_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  static const Color green = Color(0xFF2E7D32);
  static const Color darkGreen = Color(0xFF1B5E20);
  static const Color background = Color(0xFFF5F8F5);
  static const Color heading = Color(0xFF172B32);
  static const Color muted = Color(0xFF829096);

  static const LinearGradient gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [green, darkGreen],
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;

    final loaded = await context.read<DashboardProvider>().refresh(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
    );
    if (!mounted || loaded == null) return;
    if (context.read<AttendanceProvider>().punching) return;
    context.read<AttendanceProvider>().applySnapshot(loaded.attendanceSnapshot);
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();
    final data = dashboard.data;

    return Container(
      color: background,
      child: Column(
        children: [
          if (dashboard.loading && data != null)
            const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: data == null
                ? (dashboard.loading || dashboard.errorMessage == null
                      ? const DashboardSkeleton()
                      : _DashboardError(
                          message:
                              dashboard.errorMessage ??
                              'Could not load the dashboard.',
                          onRetry: _load,
                        ))
                : RefreshIndicator(
                    onRefresh: _load,
                    child: _DashboardBody(data: data),
                  ),
          ),
          const HomePunchBar(),
        ],
      ),
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({required this.data});

  final DashboardData data;

  static const Color green = _DashboardPageState.green;
  static const Color darkGreen = _DashboardPageState.darkGreen;
  static const Color heading = _DashboardPageState.heading;
  static const Color muted = _DashboardPageState.muted;
  static const LinearGradient gradient = _DashboardPageState.gradient;

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>().today;
    final status = (attendance?.status.isNotEmpty ?? false)
        ? attendance!.status
        : data.attendance.status;
    final error = context.watch<DashboardProvider>().errorMessage;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= Breakpoints.medium;
        // Recent orders and deliveries sit side by side on large screens.
        final twoColumn = constraints.maxWidth >= 900;
        final orders = data.ordersToday;
        final collections = data.collectionsToday;
        final expenses = data.expensesToday;
        final visits = data.shopVisits;
        final pending = double.tryParse(collections.pendingVerification) ?? 0;

        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: centeredPadding(
            constraints.maxWidth,
            maxWidth: Breakpoints.wide,
            horizontal: wide ? 24 : 16,
            top: wide ? 24 : 16,
            bottom: wide ? 24 : 16,
          ),
          children: [
            _Header(data: data, status: status),
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(error, style: const TextStyle(color: Color(0xFFC62828))),
            ],
            const SizedBox(height: 12),
            _sectionTitle('Today at a glance', formatDayLabel(data.date)),
            const SizedBox(height: 12),
            ResponsiveGrid(
              columns: wide ? 4 : 2,
              children: [
                _MetricCard(
                  title: 'Today Orders',
                  value: formatInr(orders.amount),
                  subtitle: _countLabel(orders.count, 'order', 'orders'),
                  icon: Icons.shopping_bag_outlined,
                  tint: const Color(0xFFE6F4E8),
                ),
                _MetricCard(
                  title: 'Collection',
                  value: formatInr(collections.amount),
                  subtitle: pending > 0
                      ? 'Pending ${formatInr(collections.pendingVerification)}'
                      : _countLabel(
                          collections.count,
                          'collection',
                          'collections',
                        ),
                  icon: Icons.account_balance_wallet_outlined,
                  tint: const Color(0xFFE5F3ED),
                ),
                _MetricCard(
                  title: 'Expenses',
                  value: formatInr(expenses.submitted),
                  subtitle: 'Approved ${formatInr(expenses.approved)}',
                  icon: Icons.receipt_long_outlined,
                  tint: const Color(0xFFFFF1DF),
                  iconColor: const Color(0xFFB86A16),
                ),
                _MetricCard(
                  title: 'Shop visits',
                  value: '${visits.shopsServedToday}',
                  subtitle: visits.tracked
                      ? 'Shops served today'
                      : 'Visit tracking is off',
                  icon: Icons.location_on_outlined,
                  tint: const Color(0xFFE8F0FF),
                  iconColor: const Color(0xFF4269B2),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _sectionTitle('Quick Actions', 'Everything you need, one tap away'),
            const SizedBox(height: 14),
            ResponsiveGrid(
              columns: wide ? 6 : 3,
              spacing: 10,
              runSpacing: 10,
              children: [
                _Action(
                  title: 'New Order',
                  subtitle: 'Create order',
                  icon: Icons.add_shopping_cart_rounded,
                  page: const NewOrderPage(),
                  action: data.quickActions.newOrder,
                ),
                _Action(
                  title: 'Collection',
                  subtitle: 'Receive payment',
                  icon: Icons.payments_outlined,
                  page: const CollectionExpensePage(),
                  action: data.quickActions.collection,
                ),
                _Action(
                  title: 'Expense',
                  subtitle: 'Add expense',
                  icon: Icons.receipt_long_rounded,
                  page: const ExpensePage(),
                  action: data.quickActions.expense,
                ),
                _Action(
                  title: 'Attendance',
                  subtitle: status.isEmpty
                      ? 'Mark attendance'
                      : punchStatusLabel(status),
                  icon: Icons.fingerprint_rounded,
                  page: const AttendancePage(),
                ),
                const _Action(
                  title: 'Party List',
                  subtitle: 'View customers',
                  icon: Icons.groups_rounded,
                  page: PartyPage(),
                ),
                const _Action(
                  title: 'My Route',
                  subtitle: 'Plan your visits',
                  icon: Icons.route_rounded,
                  page: RoutePage(),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _twoColumn(
              enabled: twoColumn && data.deliveries.isNotEmpty,
              first: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _sectionTitle(
                          'Recent Orders',
                          'Latest customer orders',
                        ),
                      ),
                      TextButton(
                        onPressed: data.quickActions.newOrder.enabled
                            ? () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const OrderPage(),
                                  ),
                                );
                              }
                            : null,
                        child: const Text(
                          'View all',
                          style: TextStyle(
                            color: green,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (data.recentOrders.isEmpty)
                    const _EmptyPanel(
                      icon: Icons.receipt_long_outlined,
                      message: 'No orders for today',
                    )
                  else
                    ...data.recentOrders.map(
                      (order) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _OrderRow(
                          party: order.title,
                          amount: order.amount,
                          status: order.status,
                          icon: Icons.storefront_rounded,
                        ),
                      ),
                    ),
                ],
              ),
              second: data.deliveries.isEmpty
                  ? null
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _sectionTitle('Deliveries', 'Today\'s delivery list'),
                        const SizedBox(height: 12),
                        ...data.deliveries.map(
                          (delivery) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _OrderRow(
                              party: delivery.title,
                              amount: delivery.amount,
                              status: delivery.status,
                              icon: Icons.local_shipping_outlined,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Icon(Icons.eco_rounded, color: green, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Keep up the good work!',
                          style: TextStyle(
                            color: darkGreen,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          data.distributor == null ||
                                  data.distributor!.label.isEmpty
                              ? 'Stay consistent with your daily visits and collections.'
                              : 'Working with ${data.distributor!.label}.',
                          style: const TextStyle(
                            color: Color(0xFF52735A),
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// Lays [first] and [second] side by side when [enabled], otherwise
  /// stacks them.
  Widget _twoColumn({
    required bool enabled,
    required Widget first,
    Widget? second,
  }) {
    if (second == null) return first;
    if (!enabled) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [first, const SizedBox(height: 18), second],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: 20),
        Expanded(child: second),
      ],
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: heading,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(fontSize: 12, color: muted)),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.data, required this.status});

  final DashboardData data;
  final String status;

  @override
  Widget build(BuildContext context) {
    final staff = data.staff;
    final name = staff.name.trim().isEmpty ? 'Welcome' : staff.name.trim();
    final distributor = data.distributor?.label ?? '';
    final meta = [
      staff.roleLabel,
      distributor,
    ].where((part) => part.isNotEmpty).join(' · ');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: _DashboardBody.gradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _DashboardBody.green.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -12,
            top: -15,
            child: Icon(
              Icons.eco_rounded,
              size: 105,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_greeting()}, 👋',
                          style: const TextStyle(
                            color: Color(0xFFDCEEDD),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (meta.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            meta,
                            style: const TextStyle(
                              color: Color(0xFFDCEEDD),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const CircleAvatar(
                    radius: 22,
                    backgroundColor: Color(0x33FFFFFF),
                    child: Icon(
                      Icons.person_outline_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        status.isEmpty
                            ? formatDayLabel(data.date)
                            : '${formatDayLabel(data.date)} · ${punchStatusLabel(status)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: _DashboardPageState.green,
              size: 42,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _DashboardPageState.heading,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

String _greeting() {
  final hour = DateTime.now().hour;
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

String _countLabel(int count, String singular, String plural) {
  return '$count ${count == 1 ? singular : plural}';
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color tint;
  final Color iconColor;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.tint,
    this.iconColor = const Color(0xFF2E7D32),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6EDE7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 21),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Color(0xFF172B32),
              ),
            ),
          ),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF33483A),
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, color: Color(0xFF829096)),
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget page;
  final DashboardAction? action;

  const _Action({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.page,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = action?.enabled ?? true;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap: () {
            if (!enabled) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(content: Text(action?.reasonLabel ?? 'Unavailable')),
                );
              return;
            }
            Navigator.push(context, MaterialPageRoute(builder: (_) => page));
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: const Color(0xFFE5EDE6)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: const Color(0xFF2E7D32), size: 22),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF172B32),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF829096),
                    fontSize: 9,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  final String party;
  final String amount;
  final String status;
  final IconData icon;

  const _OrderRow({
    required this.party,
    required this.amount,
    required this.status,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final delivered = status.toLowerCase() == 'delivered';
    final label = status.isEmpty ? 'Open' : status.replaceAll('_', ' ');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE6EDE7)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        leading: Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: const Color(0xFF2E7D32)),
        ),
        title: Text(
          party,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: Color(0xFF172B32),
            fontSize: 13,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: delivered
                    ? const Color(0xFFE8F5E9)
                    : const Color(0xFFFFF3DF),
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: delivered
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFFAD7017),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
        trailing: Text(
          amount,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Color(0xFF172B32),
          ),
        ),
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE6EDE7)),
      ),
      child: Row(
        children: [
          Icon(icon, color: _DashboardPageState.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: _DashboardPageState.muted),
            ),
          ),
        ],
      ),
    );
  }
}
