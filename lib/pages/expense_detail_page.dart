import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/responsive.dart';
import '../core/theme.dart';
import '../models/dashboard_data.dart';
import '../models/expense_record.dart';
import '../providers/expense_history_provider.dart';
import '../widgets/expense_status_chip.dart';

class ExpenseDetailPage extends StatelessWidget {
  const ExpenseDetailPage({super.key, required this.expenseId});

  final int expenseId;

  @override
  Widget build(BuildContext context) {
    final item = context.watch<ExpenseHistoryProvider>().byId(expenseId);
    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Expense Detail')),
        body: const Center(child: Text('Expense not found.')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Expense Detail',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.gradient),
        ),
      ),
      body: ListView(
        padding: centeredPadding(
          MediaQuery.sizeOf(context).width,
          maxWidth: Breakpoints.content,
          top: 16,
          bottom: 16,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE4ECE4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: item.categoryAccent.withValues(
                        alpha: 0.12,
                      ),
                      child: Icon(
                        item.categoryIcon,
                        color: item.categoryAccent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item.categoryLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    ExpenseStatusChip(recordStatus: item.status),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Claimed Amount',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatInr(item.amount),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 22,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _section(
            title: 'Claim Information',
            children: [
              _line('Expense ID', '#${item.id}'),
              _line('Category', item.categoryLabel),
              _line('Expense Date', _fmt(item.expenseDate)),
              _line('Submitted On', _fmt(item.submittedAt, withTime: true)),
              _line(
                'Description',
                item.description.isEmpty ? '—' : item.description,
              ),
              _line('Receipt', item.hasReceipt ? 'Attached' : 'Not attached'),
              _line('Status', item.status.label),
              if (item.reviewedAt != null)
                _line('Reviewed On', _fmt(item.reviewedAt, withTime: true)),
              if (item.reviewNote != null)
                _line('Review Note', item.reviewNote!),
            ],
          ),
          if (item.status == ExpenseRecordStatus.submitted) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFFE082)),
              ),
              child: const Text(
                'This expense is submitted and waiting for company review. Approval is required before payment.',
                style: TextStyle(
                  color: Color(0xFF8D6E00),
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _section({required String title, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE4ECE4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _line(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(DateTime? date, {bool withTime = false}) {
    if (date == null) return '—';
    final day =
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
    if (!withTime) return day;
    return '$day · '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }
}
