import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../models/expense_record.dart';

class ExpenseStatusChip extends StatelessWidget {
  const ExpenseStatusChip({
    super.key,
    this.status,
    this.recordStatus,
  }) : assert(status != null || recordStatus != null);

  final ExpenseStatus? status;
  final ExpenseRecordStatus? recordStatus;

  @override
  Widget build(BuildContext context) {
    final label = recordStatus?.label ?? status!.label;
    final color = recordStatus?.color ?? status!.color;
    final icon = recordStatus?.icon ?? status!.icon;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
