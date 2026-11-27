import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/responsive.dart';
import '../core/theme.dart';
import '../models/dashboard_data.dart';
import '../models/expense_category.dart';
import '../models/expense_record.dart';
import '../providers/auth_provider.dart';
import '../providers/expense_category_provider.dart';
import '../providers/expense_history_provider.dart';
import '../widgets/expense_status_chip.dart';
import 'expense_form_page.dart';
import 'expense_history_page.dart';

class ExpensePage extends StatefulWidget {
  const ExpensePage({super.key, this.initialCategoryCode});

  final String? initialCategoryCode;

  @override
  State<ExpensePage> createState() => _ExpensePageState();
}

class _ExpensePageState extends State<ExpensePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.wait([_loadCategories(), _loadHistory()]);
      if (!mounted) return;
      if (widget.initialCategoryCode != null) {
        await _openForm(widget.initialCategoryCode);
      }
    });
  }

  Future<void> _loadCategories() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    await context.read<ExpenseCategoryProvider>().fetch(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
    );
  }

  Future<void> _loadHistory() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    await context.read<ExpenseHistoryProvider>().fetch(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
    );
  }

  Future<void> _openForm([String? categoryCode]) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExpenseFormPage(initialCategoryCode: categoryCode),
      ),
    );
    if (!mounted) return;
    await _loadHistory();
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<ExpenseCategoryProvider>();
    final history = context.watch<ExpenseHistoryProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Expense Management',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.gradient),
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ExpenseHistoryPage()),
              );
              if (mounted) await _loadHistory();
            },
            icon: const Icon(Icons.history_rounded, color: Colors.white),
            label: const Text('History', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add New Expense',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await Future.wait([_loadCategories(), _loadHistory()]);
        },
        child: LayoutBuilder(
          builder: (context, constraints) => ListView(
            padding: centeredPadding(
              constraints.maxWidth,
              maxWidth: Breakpoints.content,
              top: 16,
              bottom: 100,
            ),
            children: [
              _hero(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _summaryTile(
                      'Claimed',
                      formatInr(history.claimedTotal),
                      const Color(0xFF1565C0),
                      Icons.request_quote_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _summaryTile(
                      'Approved',
                      formatInr(history.approvedTotal),
                      AppColors.primary,
                      Icons.verified_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _summaryTile(
                      'Pending',
                      formatInr(history.pendingTotal),
                      const Color(0xFFF9A825),
                      Icons.pending_actions_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'Expense Categories',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Categories load from the server. Tap one to submit a claim.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 14),
              if (categories.loading && categories.categories.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (categories.categories.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE4ECE4)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        categories.errorMessage ?? 'No categories found.',
                        textAlign: TextAlign.center,
                      ),
                      TextButton(
                        onPressed: _loadCategories,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else
                ResponsiveGrid(
                  columns: constraints.maxWidth >= Breakpoints.medium ? 3 : 2,
                  children: [
                    for (final category in categories.categories)
                      _CategoryCard(
                        category: category,
                        onTap: () => _openForm(category.code),
                      ),
                  ],
                ),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Recent Claims',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ExpenseHistoryPage(),
                        ),
                      );
                      if (mounted) await _loadHistory();
                    },
                    child: const Text('View all'),
                  ),
                ],
              ),
              if (history.loading && history.items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (history.items.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE4ECE4)),
                  ),
                  child: Text(
                    history.errorMessage ??
                        'No expenses submitted yet. Tap a category or Add New Expense to start.',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                )
              else
                ...history.items.take(4).map(_recentTile),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.gradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: Color(0x33FFFFFF),
            child: Icon(
              Icons.account_balance_wallet_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Employee Expenses',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Submit claims as per company policy. Approval is required before payment.',
                  style: TextStyle(color: Color(0xFFE4F2E5), fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryTile(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recentTile(ExpenseRecord item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ExpenseHistoryPage(highlightId: item.id),
            ),
          );
        },
        leading: CircleAvatar(
          backgroundColor: item.categoryAccent.withValues(alpha: 0.12),
          child: Icon(item.categoryIcon, color: item.categoryAccent),
        ),
        title: Text(
          item.categoryLabel,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          formatInr(item.amount),
          style: const TextStyle(fontSize: 12),
        ),
        trailing: ExpenseStatusChip(recordStatus: item.status),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.onTap});

  final ExpenseCategoryOption category;
  final VoidCallback onTap;

  IconData get _icon {
    final name = category.name.toLowerCase();
    final code = category.code.toLowerCase();
    if (name.contains('ex-h.q') || name.contains('ex hq') || code == 'fuel') {
      return Icons.directions_car_filled_rounded;
    }
    if (name.contains('h.q') || code == 'food') {
      return Icons.apartment_rounded;
    }
    if (name.contains('outstation') || code == 'travel') {
      return Icons.flight_takeoff_rounded;
    }
    if (name.contains('travel') || code == 'phone') {
      return Icons.route_rounded;
    }
    return Icons.receipt_long_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.16),
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 128),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    child: Icon(_icon, color: AppColors.primary, size: 20),
                  ),
                  const SizedBox(height: 12),
                  const Spacer(),
                  Text(
                    category.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    category.descriptionRequired
                        ? 'Description required'
                        : category.receiptRequired
                        ? 'Receipt required'
                        : 'Tap to claim',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
