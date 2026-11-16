import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/dashboard_data.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../widgets/expense_status_chip.dart';

class ExpenseDetailPage extends StatelessWidget {
  const ExpenseDetailPage({super.key, required this.expenseId});

  final String expenseId;

  @override
  Widget build(BuildContext context) {
    final item = context.watch<ExpenseProvider>().byId(expenseId);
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
        padding: const EdgeInsets.all(16),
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
                      backgroundColor:
                          item.category.accent.withValues(alpha: 0.12),
                      child: Icon(
                        item.category.icon,
                        color: item.category.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item.category.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    ExpenseStatusChip(status: item.status),
                  ],
                ),
                const SizedBox(height: 16),
                _moneyGrid(item),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _section(
            title: 'Claim Information',
            children: [
              _line('Expense ID', item.id),
              _line('Expense Date', _fmt(item.expenseDate)),
              _line('Submitted On', _fmt(item.submittedAt, withTime: true)),
              _line('Description', item.description),
              if (item.otherSubcategory != null)
                _line('Subcategory', item.otherSubcategory!.label),
              if (item.eligibleDays != null)
                _line('Eligible Days', '${item.eligibleDays}'),
              if (item.travelLocation != null)
                _line('Travel Location', item.travelLocation!),
              if (item.oneWayDistanceKm != null)
                _line(
                  'One-way Distance',
                  '${item.oneWayDistanceKm!.toStringAsFixed(1)} KM',
                ),
              if (item.destination != null)
                _line('Destination', item.destination!),
              if (item.travelStart != null)
                _line('Travel Start', _fmt(item.travelStart!)),
              if (item.travelEnd != null)
                _line('Travel End', _fmt(item.travelEnd!)),
              if (item.startLocation != null)
                _line('Starting Location', item.startLocation!),
              if (item.endLocation != null)
                _line('End Location', item.endLocation!),
              if (item.approvedKm != null)
                _line(
                  'Approved KM',
                  item.approvedKm!.toStringAsFixed(1),
                ),
            ],
          ),
          if (item.attachment != null) ...[
            const SizedBox(height: 14),
            _section(
              title: 'Attachment',
              children: [
                Text(item.attachment!.name),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(item.attachment!.path),
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 80,
                      alignment: Alignment.center,
                      color: const Color(0xFFF3F6F4),
                      child: const Text('Attachment preview unavailable'),
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (item.policyNote != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFC8E6C9)),
              ),
              child: Text(
                item.policyNote!,
                style: const TextStyle(
                  color: Color(0xFF1B5E20),
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ),
          ],
          if (item.status == ExpenseStatus.rejected &&
              item.rejectionReason != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBEE),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Rejected: ${item.rejectionReason}',
                style: const TextStyle(color: Color(0xFFC62828)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _moneyGrid(ExpenseEntry item) {
    return Row(
      children: [
        Expanded(
          child: _moneyTile('Claimed', formatInr(item.claimedAmount)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _moneyTile(
            'Approved',
            item.status == ExpenseStatus.approved
                ? formatInr(item.approvedAmount)
                : '₹ 0.00',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _moneyTile(
            'Payable',
            item.status == ExpenseStatus.approved
                ? formatInr(item.payableAmount)
                : '₹ 0.00',
          ),
        ),
      ],
    );
  }

  Widget _moneyTile(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
          ),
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

  String _fmt(DateTime date, {bool withTime = false}) {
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
