import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/responsive.dart';
import '../core/theme.dart';
import '../models/dashboard_data.dart';
import '../models/order_record.dart';
import '../providers/order_list_provider.dart';
import '../widgets/order_invoice_share_button.dart';

class OrderDetailPage extends StatelessWidget {
  const OrderDetailPage({super.key, required this.orderId});

  final int orderId;

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderListProvider>().byId(orderId);

    return AppText.scale(
      context,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(
            order?.number.isNotEmpty == true ? order!.number : 'Order Detail',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: AppText.pageTitle,
            ),
          ),
          foregroundColor: Colors.white,
          flexibleSpace: Container(
            decoration: const BoxDecoration(gradient: AppColors.gradient),
          ),
          actions: [
            if (order != null)
              IconButton(
                tooltip: 'Share Invoice PDF',
                onPressed: () => shareOrderInvoice(context, order),
                icon: const Icon(Icons.share_rounded),
              ),
          ],
        ),
        body: order == null
            ? const Center(
                child: Text(
                  'Order not found.',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: AppText.body,
                  ),
                ),
              )
            : ListView(
                padding: centeredPadding(
                  MediaQuery.sizeOf(context).width,
                  maxWidth: Breakpoints.content,
                  top: 16,
                  bottom: 28,
                ),
                children: [
                  _header(order),
                  const SizedBox(height: 14),
                  OrderInvoiceShareButton(order: order, expanded: true),
                  const SizedBox(height: 14),
                  _infoCard(order),
                  const SizedBox(height: 14),
                  _itemsCard(order),
                  const SizedBox(height: 14),
                  _totalsCard(order),
                  if (order.remarks != null || order.failureReason != null) ...[
                    const SizedBox(height: 14),
                    _notesCard(order),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _header(OrderRecord order) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4ECE4)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: order.status.color.withValues(alpha: 0.12),
            child: Icon(order.status.icon, color: order.status.color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.shop.name.isEmpty ? 'Unknown shop' : order.shop.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: AppText.title,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  order.number,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: AppText.caption,
                  ),
                ),
              ],
            ),
          ),
          _StatusChip(status: order.status, raw: order.rawStatus),
        ],
      ),
    );
  }

  Widget _infoCard(OrderRecord order) {
    return _section(
      title: 'Order Info',
      child: Column(
        children: [
          _row('Staff', order.staff.name.isEmpty ? '—' : order.staff.name),
          _row(
            'Created',
            order.createdAt == null ? '—' : _formatDateTime(order.createdAt!),
          ),
          _row(
            'Delivered',
            order.deliveredAt == null
                ? '—'
                : _formatDateTime(order.deliveredAt!),
          ),
          if (order.invoice != null) _row('Invoice', order.invoice!),
        ],
      ),
    );
  }

  Widget _itemsCard(OrderRecord order) {
    return _section(
      title: 'Items (${order.items.length})',
      child: Column(
        children: [
          for (var i = 0; i < order.items.length; i++) ...[
            if (i > 0) const Divider(height: 16),
            _itemTile(order.items[i]),
          ],
        ],
      ),
    );
  }

  Widget _itemTile(OrderItem item) {
    final unit = item.unit.isEmpty ? 'pcs' : item.unit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.name,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: AppText.title,
          ),
        ),
        if (item.sku.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            'SKU: ${item.sku}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: AppText.meta,
            ),
          ),
        ],
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                '${item.qty} $unit × ${formatInr(item.price)}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: AppText.caption,
                ),
              ),
            ),
            Text(
              formatInr(item.total),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: AppText.amount,
                color: AppColors.darkGreen,
              ),
            ),
          ],
        ),
        if (item.discount > 0 || item.tax > 0) ...[
          const SizedBox(height: 4),
          Text(
            [
              if (item.discount > 0) 'Disc ${formatInr(item.discount)}',
              if (item.tax > 0)
                'Tax ${formatInr(item.tax)} (${item.taxRate.toStringAsFixed(0)}%)',
            ].join(' · '),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: AppText.meta,
            ),
          ),
        ],
      ],
    );
  }

  Widget _totalsCard(OrderRecord order) {
    return _section(
      title: 'Amount Summary',
      child: Column(
        children: [
          _row('Subtotal', formatInr(order.subtotal)),
          _row('Discount', formatInr(order.discountTotal)),
          _row('Tax', formatInr(order.taxTotal)),
          const Divider(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Grand Total',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: AppText.section,
                  ),
                ),
              ),
              Text(
                formatInr(order.total),
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: AppText.amountLarge,
                  color: AppColors.darkGreen,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _notesCard(OrderRecord order) {
    return _section(
      title: 'Notes',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (order.remarks != null) ...[
            const Text(
              'Remarks',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: AppText.caption,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              order.remarks!,
              style: const TextStyle(
                height: 1.35,
                fontSize: AppText.body,
              ),
            ),
          ],
          if (order.failureReason != null) ...[
            if (order.remarks != null) const SizedBox(height: 12),
            const Text(
              'Failure reason',
              style: TextStyle(
                color: Color(0xFFC62828),
                fontSize: AppText.caption,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              order.failureReason!,
              style: const TextStyle(
                color: Color(0xFFC62828),
                height: 1.35,
                fontSize: AppText.body,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _section({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4ECE4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: AppText.section,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: AppText.body,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: AppText.body,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime value) {
    final d = value.day.toString().padLeft(2, '0');
    final m = value.month.toString().padLeft(2, '0');
    final y = value.year.toString();
    final h = value.hour.toString().padLeft(2, '0');
    final min = value.minute.toString().padLeft(2, '0');
    return '$d/$m/$y · $h:$min';
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status, required this.raw});

  final OrderStatus status;
  final String raw;

  @override
  Widget build(BuildContext context) {
    final label = status == OrderStatus.unknown && raw.isNotEmpty
        ? raw
        : status.label;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: status.color,
          fontWeight: FontWeight.w700,
          fontSize: AppText.chip,
        ),
      ),
    );
  }
}
