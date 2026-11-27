import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/responsive.dart';
import '../core/theme.dart';
import '../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/product_provider.dart';

/// Shows full details for one product, loaded from `/products/{id}`.
///
/// [product] is shown immediately while the latest details load. Pops with
/// the chosen quantity (`int`) when the user confirms, or `null` on back.
class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({
    super.key,
    required this.product,
    this.initialQuantity = 0,
  });

  final Product product;
  final int initialQuantity;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  static const Color green = Color(0xFF2E7D32);
  static const Color darkGreen = Color(0xFF1B5E20);
  static const Color background = Color(0xFFF5F7F5);
  static const Color ink = Color(0xFF172B32);
  static const Color muted = Color(0xFF829096);
  static const Color border = Color(0xFFE4ECE4);
  static const Color red = Color(0xFFC62828);
  static const int maxQuantity = 9999;

  late Product product = widget.product;
  late int quantity = widget.initialQuantity;
  late final TextEditingController quantityController = TextEditingController(
    text: '$quantity',
  );
  bool loading = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    quantityController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;

    setState(() {
      loading = true;
      errorMessage = null;
    });
    final result = await context.read<ProductProvider>().fetchProduct(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
      id: widget.product.id,
    );
    if (!mounted) return;
    setState(() {
      loading = false;
      errorMessage = result.error;
      if (result.product != null) product = result.product!;
    });
  }

  void _setQuantity(int value) {
    if (!product.inStock) return;
    final qty = value.clamp(0, maxQuantity);
    setState(() {
      quantity = qty;
      quantityController.value = TextEditingValue(
        text: '$qty',
        selection: TextSelection.collapsed(offset: '$qty'.length),
      );
    });
  }

  void _copySku() {
    Clipboard.setData(ClipboardData(text: product.sku));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('SKU copied'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _money(double value) => '₹${value.toStringAsFixed(2)}';

  String _rate(double rate) => rate == rate.roundToDouble()
      ? rate.toStringAsFixed(0)
      : rate.toStringAsFixed(2);

  String _capitalize(String value) =>
      value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final twoColumn = screenWidth >= Breakpoints.expanded;
    final isUpdate = widget.initialQuantity > 0;
    final buttonLabel = quantity == 0
        ? (isUpdate ? 'Remove from Order' : 'Select Quantity')
        : (isUpdate ? 'Update Order' : 'Add to Cart');

    return AppText.scale(
      context,
      child: Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text(
          'Product Details',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: AppText.heading,
          ),
        ),
        iconTheme: const IconThemeData(size: 20),
        actionsIconTheme: const IconThemeData(size: 20),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [green, darkGreen],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded, size: 20),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: green,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            if (loading) const LinearProgressIndicator(minHeight: 2),
            _header(),
            if (errorMessage != null)
              MaxWidthBox(child: _errorBanner(errorMessage!)),
            Padding(
              // Pricing and details sit side by side on tablets.
              padding: centeredPadding(
                screenWidth,
                maxWidth: twoColumn ? Breakpoints.wide : Breakpoints.content,
                top: 16,
                bottom: 24,
              ),
              child: twoColumn
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _priceCard()),
                        const SizedBox(width: 16),
                        Expanded(child: _detailsCard()),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _priceCard(),
                        const SizedBox(height: 14),
                        _detailsCard(),
                      ],
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: centeredPadding(
            screenWidth,
            maxWidth: Breakpoints.content,
            top: 12,
            bottom: 12,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.07),
                blurRadius: 15,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Line total',
                          style: TextStyle(
                            fontSize: AppText.meta,
                            color: muted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _money(product.priceInclTax * quantity),
                            style: const TextStyle(
                              fontSize: AppText.heading,
                              fontWeight: FontWeight.w800,
                              color: darkGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (product.inStock) _quantityControl(),
                ],
              ),
              if (!product.inStock) ...[
                const SizedBox(height: 4),
                const Text(
                  'This product is currently not available',
                  style: TextStyle(
                    color: red,
                    fontSize: AppText.subHeading,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton.icon(
                  onPressed: !product.inStock || (quantity == 0 && !isUpdate)
                      ? null
                      : () => Navigator.pop(context, quantity),
                  icon: Icon(
                    quantity == 0 && isUpdate
                        ? Icons.remove_shopping_cart_outlined
                        : Icons.add_shopping_cart_rounded,
                    size: 18,
                  ),
                  label: Text(
                    buttonLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: AppText.subHeading,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: quantity == 0 && isUpdate ? red : green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [green, darkGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.medication_rounded, size: 30, color: green),
          ),
          const SizedBox(height: 10),
          Text(
            product.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: AppText.heading,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              if (product.category.isNotEmpty)
                _headerChip(Icons.category_outlined, product.category),
              _stockChip(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: AppText.meta,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stockChip() {
    final String label;
    final Color color;
    final IconData icon;
    if (!product.tracksStock) {
      label = 'Available';
      color = green;
      icon = Icons.check_circle_rounded;
    } else if (product.availableQty > 0) {
      label = 'In stock: ${product.availableQty}';
      color = green;
      icon = Icons.check_circle_rounded;
    } else {
      label = 'Out of stock';
      color = red;
      icon = Icons.error_rounded;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: AppText.meta,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorBanner(String message) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3F3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF5C9C9)),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, color: red, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$message\nShowing saved details.',
              style: const TextStyle(color: red, fontSize: AppText.meta),
            ),
          ),
          TextButton(
            onPressed: _load,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              textStyle: const TextStyle(fontSize: AppText.subHeading),
            ),
            child: const Text('Retry', style: TextStyle(color: red)),
          ),
        ],
      ),
    );
  }

  Widget _card({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: AppText.heading,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _priceCard() {
    final taxAmount = product.priceInclTax - product.sellingPrice;
    return _card(
      title: 'Pricing',
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: _money(product.priceInclTax),
                        style: const TextStyle(
                          fontSize: AppText.heading,
                          fontWeight: FontWeight.w900,
                          color: green,
                        ),
                      ),
                      if (product.unit.isNotEmpty)
                        TextSpan(
                          text: ' / ${product.unit}',
                          style: const TextStyle(
                            fontSize: AppText.meta,
                            color: muted,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF5EB),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: const Text(
                  'incl. GST',
                  style: TextStyle(
                    color: darkGreen,
                    fontSize: AppText.meta,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF6FAF6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _priceRow('Selling price', _money(product.sellingPrice)),
                const SizedBox(height: 8),
                _priceRow(
                  'GST (${_rate(product.taxRate)}%)',
                  '+ ${_money(taxAmount)}',
                ),
                const Divider(height: 18),
                _priceRow(
                  'Price incl. GST',
                  _money(product.priceInclTax),
                  bold: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _priceRow(String label, String value, {bool bold = false}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: bold ? ink : Colors.black54,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              fontSize: AppText.subHeading,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: bold ? darkGreen : ink,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            fontSize: AppText.subHeading,
          ),
        ),
      ],
    );
  }

  Widget _detailsCard() {
    final rows = <Widget>[
      if (product.sku.isNotEmpty)
        _detailRow(
          Icons.qr_code_2_rounded,
          'SKU',
          product.sku,
          trailing: IconButton(
            tooltip: 'Copy SKU',
            visualDensity: VisualDensity.compact,
            onPressed: _copySku,
            icon: const Icon(Icons.copy_rounded, size: 14, color: green),
          ),
        ),
      if (product.category.isNotEmpty)
        _detailRow(Icons.category_outlined, 'Category', product.category),
      if (product.unit.isNotEmpty)
        _detailRow(
          Icons.inventory_2_outlined,
          'Unit',
          _capitalize(product.unit),
        ),
      _detailRow(
        Icons.percent_rounded,
        'GST rate',
        '${_rate(product.taxRate)}%',
      ),
      if (product.tracksStock)
        _detailRow(
          Icons.warehouse_outlined,
          'Available quantity',
          '${product.availableQty} ${product.unit}'.trim(),
          valueColor: product.availableQty > 0 ? green : red,
        ),
      if (product.tracking.isNotEmpty)
        _detailRow(
          Icons.track_changes_rounded,
          'Stock tracking',
          _capitalize(product.tracking),
        ),
    ];

    return _card(
      title: 'Product Information',
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: border),
            rows[i],
          ],
        ],
      ),
    );
  }

  Widget _detailRow(
    IconData icon,
    String label,
    String value, {
    Color? valueColor,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF5EB),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 14, color: green),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: AppText.subHeading,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor ?? ink,
                fontWeight: FontWeight.w700,
                fontSize: AppText.subHeading,
              ),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _quantityButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Material(
      color: enabled ? green : const Color(0xFFDCE4DC),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(
            icon,
            size: 16,
            color: enabled ? Colors.white : Colors.grey,
          ),
        ),
      ),
    );
  }

  Widget _quantityControl() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F7F0),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFDCE9DD)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _quantityButton(
            icon: Icons.remove_rounded,
            enabled: quantity > 0,
            onTap: () => _setQuantity(quantity - 1),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 48,
            child: TextField(
              controller: quantityController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textAlign: TextAlign.center,
              maxLength: maxQuantity.toString().length,
              style: const TextStyle(
                fontSize: AppText.heading,
                fontWeight: FontWeight.w800,
              ),
              decoration: const InputDecoration(
                counterText: '',
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 6),
              ),
              onChanged: (value) =>
                  setState(() => quantity = int.tryParse(value) ?? 0),
            ),
          ),
          const SizedBox(width: 10),
          _quantityButton(
            icon: Icons.add_rounded,
            enabled: quantity < maxQuantity,
            onTap: () => _setQuantity(quantity + 1),
          ),
        ],
      ),
    );
  }
}
