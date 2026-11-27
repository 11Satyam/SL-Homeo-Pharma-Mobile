import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/order_record.dart';
import '../providers/auth_provider.dart';
import '../services/order_invoice_service.dart';

Future<void> shareOrderInvoice(
  BuildContext context,
  OrderRecord order,
) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    const SnackBar(
      content: Text('Preparing invoice PDF...'),
      duration: Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
    ),
  );

  try {
    final auth = context.read<AuthProvider>();
    await OrderInvoiceService.shareInvoice(
      order: order,
      staff: auth.loginResponse?.user,
      distributor: auth.loginResponse?.distributor,
    );
  } catch (error) {
    if (!context.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Could not share invoice: $error'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}

class OrderInvoiceShareButton extends StatefulWidget {
  const OrderInvoiceShareButton({
    super.key,
    required this.order,
    this.compact = false,
    this.expanded = false,
  });

  final OrderRecord order;
  final bool compact;
  final bool expanded;

  @override
  State<OrderInvoiceShareButton> createState() =>
      _OrderInvoiceShareButtonState();
}

class _OrderInvoiceShareButtonState extends State<OrderInvoiceShareButton> {
  bool _busy = false;

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await shareOrderInvoice(context, widget.order);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compact) {
      return IconButton(
        tooltip: 'Share Invoice PDF',
        onPressed: _busy ? null : _share,
        icon: _busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              )
            : const Icon(Icons.share_rounded, color: AppColors.primary),
      );
    }

    if (widget.expanded) {
      return SizedBox(
        width: double.infinity,
        height: 50,
        child: FilledButton.icon(
          onPressed: _busy ? null : _share,
          icon: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.picture_as_pdf_rounded),
          label: Text(
            _busy ? 'Preparing PDF...' : 'Share Invoice PDF',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: AppText.button,
            ),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      );
    }

    return TextButton.icon(
      onPressed: _busy ? null : _share,
      icon: _busy
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            )
          : const Icon(Icons.share_rounded, size: 18),
      label: Text(_busy ? 'Preparing...' : 'Share PDF'),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
  }
}
