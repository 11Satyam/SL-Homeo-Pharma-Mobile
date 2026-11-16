import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/dashboard_data.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../widgets/expense_status_chip.dart';
import 'expense_detail_page.dart';

class ExpenseHistoryPage extends StatefulWidget {
  const ExpenseHistoryPage({super.key, this.highlightId});

  final String? highlightId;

  @override
  State<ExpenseHistoryPage> createState() => _ExpenseHistoryPageState();
}

class _ExpenseHistoryPageState extends State<ExpenseHistoryPage> {
  @override
  void initState() {
    super.initState();
    final id = widget.highlightId;
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ExpenseDetailPage(expenseId: id)),
      );
    });
  }

  Future<void> _pickRange(ExpenseProvider provider) async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange: provider.filterFrom != null && provider.filterTo != null
          ? DateTimeRange(start: provider.filterFrom!, end: provider.filterTo!)
          : null,
    );
    if (range == null) return;
    provider.setFilters(from: range.start, to: range.end);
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
        actions: [
          IconButton(
            tooltip: 'Clear filters',
            onPressed: () => context.read<ExpenseProvider>().clearFilters(),
            icon: const Icon(Icons.filter_alt_off_rounded),
          ),
        ],
      ),
      body: Consumer<ExpenseProvider>(
        builder: (context, provider, _) {
          final items = provider.filtered;
          return Column(
            children: [
              Container(
                width: double.infinity,
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: Column(
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            label: Text(
                              provider.filterFrom == null
                                  ? 'Date Range'
                                  : '${_fmt(provider.filterFrom!)} – ${_fmt(provider.filterTo!)}',
                            ),
                            selected: provider.filterFrom != null,
                            onSelected: (_) => _pickRange(provider),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            label: Text(
                              provider.filterCategory?.shortTitle ?? 'Category',
                            ),
                            selected: provider.filterCategory != null,
                            onSelected: (_) => _pickCategory(provider),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            label: Text(
                              provider.filterStatus?.label ?? 'Status',
                            ),
                            selected: provider.filterStatus != null,
                            onSelected: (_) => _pickStatus(provider),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${items.length} claim${items.length == 1 ? '' : 's'}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'No expenses match the selected filters.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return Material(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ExpenseDetailPage(expenseId: item.id),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFE4ECE4),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 18,
                                          backgroundColor: item.category.accent
                                              .withValues(alpha: 0.12),
                                          child: Icon(
                                            item.category.icon,
                                            color: item.category.accent,
                                            size: 18,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            item.category.shortTitle,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        ExpenseStatusChip(status: item.status),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    _row('Submitted', _fmt(item.submittedAt)),
                                    _row(
                                      'Expense Date',
                                      _fmt(item.expenseDate),
                                    ),
                                    _row(
                                      'Claimed',
                                      formatInr(item.claimedAmount),
                                    ),
                                    _row(
                                      'Approved',
                                      item.status == ExpenseStatus.approved
                                          ? formatInr(item.approvedAmount)
                                          : '—',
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
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _pickCategory(ExpenseProvider provider) async {
    final selected = await showModalBottomSheet<ExpenseCategory?>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('All categories'),
                onTap: () => Navigator.pop(context, null),
              ),
              for (final category in ExpenseCategory.values)
                ListTile(
                  leading: Icon(category.icon, color: category.accent),
                  title: Text(category.shortTitle),
                  onTap: () => Navigator.pop(context, category),
                ),
            ],
          ),
        );
      },
    );
    if (!mounted) return;
    if (selected == null && provider.filterCategory != null) {
      provider.setFilters(clearCategory: true);
    } else if (selected != null) {
      provider.setFilters(category: selected);
    } else {
      provider.setFilters(clearCategory: true);
    }
  }

  Future<void> _pickStatus(ExpenseProvider provider) async {
    final selected = await showModalBottomSheet<ExpenseStatus?>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('All statuses'),
                onTap: () => Navigator.pop(context, null),
              ),
              for (final status in ExpenseStatus.values)
                ListTile(
                  leading: Icon(status.icon, color: status.color),
                  title: Text(status.label),
                  onTap: () => Navigator.pop(context, status),
                ),
            ],
          ),
        );
      },
    );
    if (!mounted) return;
    if (selected == null) {
      provider.setFilters(clearStatus: true);
    } else {
      provider.setFilters(status: selected);
    }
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

  String _fmt(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}
