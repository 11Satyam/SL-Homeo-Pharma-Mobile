import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/responsive.dart';
import '../core/theme.dart';
import '../models/dashboard_data.dart';
import '../models/expense_record.dart';
import '../providers/auth_provider.dart';
import '../providers/expense_history_provider.dart';
import '../widgets/expense_status_chip.dart';
import 'expense_detail_page.dart';

class ExpenseHistoryPage extends StatefulWidget {
  const ExpenseHistoryPage({super.key, this.highlightId});

  final int? highlightId;

  @override
  State<ExpenseHistoryPage> createState() => _ExpenseHistoryPageState();
}

class _ExpenseHistoryPageState extends State<ExpenseHistoryPage> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _load();
      final id = widget.highlightId;
      if (!mounted || id == null) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ExpenseDetailPage(expenseId: id)),
      );
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    await context.read<ExpenseHistoryProvider>().fetch(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
      clearStatus: true,
      clearDates: true,
    );
  }

  void _onScroll() {
    if (!_scroll.hasClients || _scroll.position.extentAfter > 240) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    context.read<ExpenseHistoryProvider>().loadMore(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Expense History',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.gradient),
        ),
      ),
      body: Consumer<ExpenseHistoryProvider>(
        builder: (context, provider, _) {
          return LayoutBuilder(
            builder: (context, constraints) => Column(
              children: [
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: centeredPadding(
                    constraints.maxWidth,
                    maxWidth: Breakpoints.wide,
                    horizontal: 12,
                    top: 12,
                    bottom: 10,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _summaryChip(
                              'Total',
                              formatInr(provider.claimedTotal),
                              const Color(0xFF1565C0),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _summaryChip(
                              'Approved',
                              formatInr(provider.approvedTotal),
                              AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _summaryChip(
                              'Pending',
                              formatInr(provider.pendingTotal),
                              const Color(0xFFF9A825),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          provider.loading && provider.items.isEmpty
                              ? 'Loading expenses...'
                              : '${provider.total} claim${provider.total == 1 ? '' : 's'}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (provider.loading && provider.items.isEmpty)
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: AppColors.primary,
                  ),
                Expanded(child: _buildBody(provider, constraints.maxWidth)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(ExpenseHistoryProvider provider, double width) {
    if (provider.items.isEmpty && provider.loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (provider.items.isEmpty) {
      final error = provider.errorMessage;
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                error == null
                    ? Icons.receipt_long_outlined
                    : Icons.error_outline_rounded,
                size: 52,
                color: error == null ? AppColors.primary : Colors.red,
              ),
              const SizedBox(height: 12),
              Text(
                error ?? 'No expenses found',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: Builder(
        builder: (context) {
          final padding = centeredPadding(
            width,
            maxWidth: Breakpoints.wide,
            top: 16,
            bottom: 16,
          );
          final columns = listColumnsFor(width - padding.horizontal);
          final rows = (provider.items.length / columns).ceil();
          return ListView.separated(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: padding,
            itemCount: rows + (provider.loadingMore ? 1 : 0),
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, row) {
              if (row >= rows) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                );
              }
              final start = row * columns;
              return GridRow(
                columns: columns,
                spacing: 10,
                children: [
                  for (final item in provider.items.skip(start).take(columns))
                    _ExpenseHistoryCard(
                      item: item,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ExpenseDetailPage(expenseId: item.id),
                          ),
                        );
                      },
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _summaryChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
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
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseHistoryCard extends StatelessWidget {
  const _ExpenseHistoryCard({required this.item, required this.onTap});

  final ExpenseRecord item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE4ECE4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: item.categoryAccent.withValues(
                      alpha: 0.12,
                    ),
                    child: Icon(
                      item.categoryIcon,
                      color: item.categoryAccent,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.categoryLabel,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  ExpenseStatusChip(recordStatus: item.status),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                item.description.isEmpty ? 'No description' : item.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 12),
              _row('Expense Date', _fmt(item.expenseDate)),
              _row('Submitted', _fmt(item.submittedAt)),
              _row('Amount', formatInr(item.amount)),
              if (item.hasReceipt)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.attachment_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Receipt attached',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'View Details',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ],
      ),
    );
  }

  String _fmt(DateTime? date) {
    if (date == null) return '—';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}
