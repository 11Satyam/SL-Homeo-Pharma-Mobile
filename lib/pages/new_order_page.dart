import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/responsive.dart';
import '../core/theme.dart';
import '../models/cart.dart';
import '../models/dashboard_data.dart';
import '../models/party.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/order_list_provider.dart';
import '../providers/party_provider.dart';
import '../widgets/discount_field.dart';
import '../widgets/product_thumb.dart';
import 'product_list_page.dart';

const Color primaryGreen = Color(0xFF2E7D32);
const Color darkGreen = Color(0xFF1B5E20);
const Color pageBackground = Color(0xFFF5F8F5);

class NewOrderPage extends StatefulWidget {
  const NewOrderPage({super.key});

  @override
  State<NewOrderPage> createState() => _NewOrderPageState();
}

class _NewOrderPageState extends State<NewOrderPage> {
  Party? party;
  final remarks = TextEditingController();
  Timer? _discountTimer;

  @override
  void dispose() {
    _discountTimer?.cancel();
    remarks.dispose();
    super.dispose();
  }

  Future<void> _loadCart() async {
    if (!mounted) return;
    final selected = party;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (selected == null || token == null) return;
    await context.read<CartProvider>().load(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
      shopId: selected.id,
    );
  }

  Future<void> _addProducts() async {
    final selectedParty = party;
    if (selectedParty == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a party / customer first.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final result = await Navigator.push<List<Map<String, dynamic>>>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductListPage(shopId: selectedParty.id),
      ),
    );

    if (!mounted || result == null || result.isEmpty) return;

    await _loadCart();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${result.length} product selection(s) added to order'),
        backgroundColor: primaryGreen,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadParties());
  }

  Future<void> _loadParties() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    await context.read<PartyProvider>().fetch(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
    );
  }

  Future<void> _selectParty() async {
    final selected = await showModalBottomSheet<Party>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _PartyPickerSheet(selected: party),
    );
    if (!mounted || selected == null) return;
    setState(() => party = selected);
    await _loadCart();
  }

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error ? Colors.red : primaryGreen,
        ),
      );
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(action, style: const TextStyle(color: Color(0xFFC62828))),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _updateQty(CartLine item, int qty) async {
    final selected = party;
    if (selected == null || qty == item.qty) return;
    if (qty < 1) {
      await _removeItem(item);
      return;
    }
    final max = item.availableQty > 0 ? item.availableQty : 9999;
    final next = qty.clamp(1, max);
    if (next == item.qty) {
      _showMessage('Only ${item.availableQty} available.', error: true);
      return;
    }

    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) {
      _showMessage('Please log in again.', error: true);
      return;
    }
    final result = await context.read<CartProvider>().updateQty(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
      shopId: selected.id,
      productId: item.productId,
      qty: next,
      discountPercent: item.discountPercent,
      unitPrice: double.tryParse(item.price),
      taxRate: double.tryParse(item.taxRate),
    );
    if (!mounted || result.success) return;
    _showMessage(result.message, error: true);
  }

  void _changeDiscount(CartLine item, double percent) {
    final selected = party;
    if (selected == null) return;
    final cartShopId = context.read<CartProvider>().cart?.shop.id ?? 0;
    final shopId = cartShopId > 0 ? cartShopId : selected.id;
    context.read<CartProvider>().setLineDiscount(
      shopId: shopId,
      productId: item.productId,
      percent: percent,
    );
    _discountTimer?.cancel();
    _discountTimer = Timer(const Duration(milliseconds: 450), () {
      _syncDiscount(item.productId, percent);
    });
  }

  Future<void> _syncDiscount(int productId, double percent) async {
    final selected = party;
    if (!mounted || selected == null) return;
    final provider = context.read<CartProvider>();
    CartLine? line;
    for (final item in provider.cart?.items ?? const <CartLine>[]) {
      if (item.productId == productId) line = item;
    }
    if (line == null) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    final shopId = provider.cart?.shop.id ?? selected.id;
    final result = await provider.updateQty(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
      shopId: shopId > 0 ? shopId : selected.id,
      productId: productId,
      qty: line.qty,
      discountPercent: percent,
      unitPrice: double.tryParse(line.price),
      taxRate: double.tryParse(line.taxRate),
    );
    if (!mounted || result.success) return;
    _showMessage(result.message, error: true);
  }

  Future<void> _removeItem(CartLine item) async {
    final selected = party;
    if (selected == null) return;
    final confirmed = await _confirm(
      title: 'Remove product',
      message: 'Remove ${item.name} from this order?',
      action: 'Remove',
    );
    if (!mounted || !confirmed) return;

    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) {
      _showMessage('Please log in again.', error: true);
      return;
    }
    final result = await context.read<CartProvider>().removeItem(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
      shopId: selected.id,
      productId: item.productId,
    );
    if (!mounted) return;
    _showMessage(result.message, error: !result.success);
  }

  Future<void> _clearCart() async {
    final selected = party;
    final cart = context.read<CartProvider>().cart;
    if (selected == null || cart == null || cart.items.isEmpty) return;
    final confirmed = await _confirm(
      title: 'Clear order',
      message:
          'Remove all ${cart.lineCount} products from ${selected.name}?',
      action: 'Clear',
    );
    if (!mounted || !confirmed) return;

    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) {
      _showMessage('Please log in again.', error: true);
      return;
    }
    final result = await context.read<CartProvider>().clear(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
      shopId: selected.id,
    );
    if (!mounted) return;
    _showMessage(
      result.success ? 'Order cleared.' : result.message,
      error: !result.success,
    );
  }

  Future<void> _submitOrder(ShopCart cart) async {
    final selectedParty = party;
    if (selectedParty == null) {
      _showMessage('Please select a party / customer first.', error: true);
      return;
    }
    if (context.read<CartProvider>().submitting) return;

    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) {
      _showMessage('Please log in again.', error: true);
      return;
    }

    final partyName = cart.shop.name.isEmpty
        ? selectedParty.name
        : cart.shop.name;
    final shopId = cart.shop.id > 0 ? cart.shop.id : selectedParty.id;
    final CheckoutResult result;
    try {
      result = await context.read<CartProvider>().checkout(
        token: token,
        tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
        shopId: shopId,
        remarks: remarks.text.trim(),
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage(error.toString(), error: true);
      return;
    }
    if (!mounted) return;
    if (!result.success) {
      _showMessage(result.message, error: true);
      return;
    }
    remarks.clear();
    await context.read<OrderListProvider>().fetch(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
      clearDates: true,
      clearShop: true,
    );
    if (!mounted) return;
    await _showOrderSuccess(
      partyName: partyName,
      products: cart.lineCount,
      quantity: cart.unitCount,
      total: formatInr(cart.payableTotal),
      message: result.message,
      orderLabel: result.orderLabel,
    );
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _showOrderSuccess({
    required String partyName,
    required int products,
    required int quantity,
    required String total,
    required String message,
    required String? orderLabel,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        // Readable width on tablets; scrolls on short landscape screens.
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE8F5E9),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: primaryGreen,
                    size: 52,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Order placed',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppText.heading,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.black54,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F8F4),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      if (orderLabel != null) ...[
                        _successRow('Order', orderLabel),
                        const SizedBox(height: 8),
                      ],
                      _successRow('Party', partyName),
                      const SizedBox(height: 8),
                      _successRow('Products', '$products'),
                      const SizedBox(height: 8),
                      _successRow('Quantity', '$quantity'),
                      const Divider(height: 18),
                      _successRow('Total', total, emphasize: true),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    style: FilledButton.styleFrom(
                      backgroundColor: primaryGreen,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: AppText.heading,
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

  Widget _successRow(String label, String value, {bool emphasize = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.black54,
            fontSize: AppText.subHeading,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: emphasize ? FontWeight.w900 : FontWeight.w700,
              fontSize: emphasize ? AppText.heading : AppText.subHeading,
              color: emphasize ? darkGreen : Colors.black87,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartState = context.watch<CartProvider>();
    final cart = cartState.shopId == party?.id ? cartState.cart : null;
    final lines = cart?.items ?? const <CartLine>[];
    final hasParty = party != null;

    return AppText.scale(
      context,
      child: Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        title: const Text(
          'New Order',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: AppText.pageTitle,
          ),
        ),
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [primaryGreen, darkGreen],
            ),
          ),
        ),
        actions: [
          if (lines.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${lines.length} item${lines.length == 1 ? '' : 's'}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: AppText.meta,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            color: primaryGreen,
            onRefresh: () async {
              if (party == null) {
                await _loadParties();
              } else {
                await _loadCart();
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: centeredPadding(
                MediaQuery.sizeOf(context).width,
                maxWidth: Breakpoints.content,
                top: 14,
                bottom: 28,
              ),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE4ECE4)),
                    boxShadow: [
                      BoxShadow(
                        color: primaryGreen.withValues(alpha: 0.05),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Party / Customer',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: AppText.section,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Select a shop before adding products.',
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: AppText.caption,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _PartyField(party: party, onTap: _selectParty),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Order Items',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: AppText.section,
                          color: darkGreen,
                        ),
                      ),
                    ),
                    if (lines.isNotEmpty)
                      TextButton.icon(
                        onPressed: cartState.clearing ? null : _clearCart,
                        icon: cartState.clearing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFFC62828),
                                ),
                              )
                            : const Icon(
                                Icons.delete_sweep_outlined,
                                size: 18,
                              ),
                        label: Text(
                          cartState.clearing ? 'Clearing...' : 'Clear',
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFC62828),
                        ),
                      ),
                    FilledButton.icon(
                      onPressed: cartState.clearing ? null : _addProducts,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add'),
                      style: FilledButton.styleFrom(
                        backgroundColor: primaryGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (cartState.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      cartState.errorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                if (cart != null && cart.issues.isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBEE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      cart.issues.join('\n'),
                      style: const TextStyle(
                        color: Color(0xFFC62828),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (cartState.loading && lines.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: CircularProgressIndicator(color: primaryGreen),
                    ),
                  )
                else if (!hasParty)
                  _emptyCard(
                    icon: Icons.storefront_outlined,
                    title: 'Select a party first',
                    subtitle:
                        'Choose a customer above, then add products to create the order.',
                  )
                else if (lines.isEmpty)
                  _emptyCard(
                    icon: Icons.shopping_cart_outlined,
                    title: 'No products added yet',
                    subtitle:
                        'Tap Add to select products and build this order.',
                  )
                else
                  ...lines.map(
                    (item) => _CartItemCard(
                      item: item,
                      removing:
                          cartState.removingProductId == item.productId,
                      updating:
                          cartState.updatingProductId == item.productId,
                      locked: cartState.clearing || cartState.submitting,
                      onRemove:
                          cartState.clearing ? null : () => _removeItem(item),
                      onQty: cartState.clearing
                          ? null
                          : (qty) => _updateQty(item, qty),
                      onDiscount: cartState.clearing
                          ? null
                          : (percent) => _changeDiscount(item, percent),
                    ),
                  ),
                if (cart != null && lines.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFC8E6C9)),
                    ),
                    child: Column(
                      children: [
                        _summaryRow(
                          'Subtotal (before discount)',
                          formatInr(cart.payableBeforeDiscount),
                        ),
                        const SizedBox(height: 10),
                        _summaryRow(
                          'Total discount',
                          formatInr(cart.payableDiscount),
                        ),
                        if (!cart.hasLineDiscount) ...[
                          const SizedBox(height: 10),
                          _summaryRow('Tax', formatInr(cart.taxTotal)),
                        ],
                        const Divider(height: 22),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Grand total',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: AppText.section,
                                ),
                              ),
                            ),
                            Text(
                              formatInr(cart.payableTotal),
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: AppText.amountLarge,
                                color: darkGreen,
                              ),
                            ),
                          ],
                        ),
                        if (cart.hasLineDiscount) ...[
                          const SizedBox(height: 6),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'GST is included in these prices.',
                              style: TextStyle(
                                color: Colors.black45,
                                fontSize: AppText.meta,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: remarks,
                    enabled: !cartState.submitting,
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 2,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: 'Remarks',
                      hintText: 'Deliver before 11 AM',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: Color(0xFFDCE8DD),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 54,
                    child: FilledButton.icon(
                      onPressed: cartState.submitting
                          ? null
                          : () => _submitOrder(cart),
                      icon: cartState.submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline_rounded),
                      label: Text(
                        cartState.submitting
                            ? 'Submitting...'
                            : 'Submit Order',
                        style: const TextStyle(
                          fontSize: AppText.button,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: primaryGreen,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFFB7D0B8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (cartState.submitting)
            const ColoredBox(
              color: Color(0xB3FFFFFF),
              child: Center(
                child: CircularProgressIndicator(color: primaryGreen),
              ),
            ),
        ],
      ),
    ),
    );
  }

  Widget _emptyCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4ECE4)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 46, color: primaryGreen),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: AppText.section,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: AppText.body,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: AppText.body,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: AppText.body,
          ),
        ),
      ],
    );
  }
}

class _CartItemCard extends StatefulWidget {
  const _CartItemCard({
    required this.item,
    required this.removing,
    required this.updating,
    required this.locked,
    required this.onRemove,
    required this.onQty,
    required this.onDiscount,
  });

  final CartLine item;
  final bool removing;
  final bool updating;
  final bool locked;
  final VoidCallback? onRemove;
  final ValueChanged<int>? onQty;
  final ValueChanged<double>? onDiscount;

  @override
  State<_CartItemCard> createState() => _CartItemCardState();
}

class _CartItemCardState extends State<_CartItemCard> {
  bool open = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final unit = item.unit.isEmpty ? 'pcs' : item.unit;
    final quote = item.quote;
    final busy = widget.updating || widget.removing || widget.locked;
    final percentLabel = item.discountPercent % 1 == 0
        ? item.discountPercent.toStringAsFixed(0)
        : item.discountPercent.toStringAsFixed(2);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE0EAE0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProductThumb(imageUrl: item.imageUrl, size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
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
                          item.sku,
                          style: const TextStyle(
                            color: Colors.black45,
                            fontSize: AppText.meta,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      _QtyStepper(
                        qty: item.qty,
                        unit: unit,
                        price: formatInr(quote.originalUnit),
                        busy: busy,
                        canDecrease: widget.onQty != null && item.qty > 1,
                        canIncrease:
                            widget.onQty != null &&
                            (item.availableQty <= 0 ||
                                item.qty < item.availableQty),
                        onChanged: widget.onQty,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Remove product',
                  visualDensity: VisualDensity.compact,
                  onPressed: busy ? null : widget.onRemove,
                  icon: widget.removing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFFC62828),
                          ),
                        )
                      : const Icon(
                          Icons.delete_outline,
                          color: Color(0xFFC62828),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => open = !open),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    const Icon(
                      Icons.local_offer_outlined,
                      size: 15,
                      color: primaryGreen,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.discountPercent > 0
                            ? '$percentLabel% off · ${formatInr(quote.finalUnit)}'
                            : 'Add offer',
                        style: const TextStyle(
                          fontSize: AppText.caption,
                          fontWeight: FontWeight.w700,
                          color: darkGreen,
                        ),
                      ),
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          formatInr(quote.lineTotal),
                          maxLines: 1,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: AppText.amount,
                            color: darkGreen,
                          ),
                        ),
                      ),
                    ),
                    Icon(
                      open ? Icons.expand_less : Icons.expand_more,
                      size: 18,
                      color: Colors.black45,
                    ),
                  ],
                ),
              ),
            ),
            if (open) ...[
              const SizedBox(height: 6),
              _moneyLine('Original price', formatInr(quote.originalUnit)),
              _moneyLine('Discount', '$percentLabel%'),
              _moneyLine('Discount amount', formatInr(quote.discountAmount)),
              _moneyLine('Final unit price', formatInr(quote.finalUnit)),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: DiscountField(
                  percent: item.discountPercent,
                  enabled: !busy && widget.onDiscount != null,
                  onChanged: (value) => widget.onDiscount?.call(value),
                ),
              ),
            ],
            if (item.issue != null) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  item.issue!,
                  style: const TextStyle(
                    color: Color(0xFFC62828),
                    fontSize: AppText.caption,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _moneyLine(String label, String value, {bool strong = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: strong ? darkGreen : Colors.black54,
                fontSize: strong ? AppText.body : AppText.caption,
                fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: strong ? AppText.title : AppText.caption,
              color: strong ? darkGreen : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
class _QtyStepper extends StatelessWidget {
  const _QtyStepper({
    required this.qty,
    required this.unit,
    required this.price,
    required this.busy,
    required this.canDecrease,
    required this.canIncrease,
    required this.onChanged,
  });

  final int qty;
  final String unit;
  final String price;
  final bool busy;
  final bool canDecrease;
  final bool canIncrease;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _stepButton(
          icon: Icons.remove_rounded,
          enabled: !busy && canDecrease && onChanged != null,
          onTap: () => onChanged?.call(qty - 1),
        ),
        const SizedBox(width: 6),
        busy
            ? const SizedBox(
                width: 36,
                height: 18,
                child: Center(
                  child: SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: primaryGreen,
                    ),
                  ),
                ),
              )
            : Text(
                '$qty',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: AppText.title,
                ),
              ),
        const SizedBox(width: 6),
        _stepButton(
          icon: Icons.add_rounded,
          enabled: !busy && canIncrease && onChanged != null,
          onTap: () => onChanged?.call(qty + 1),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            '$unit × $price',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: AppText.caption,
            ),
          ),
        ),
      ],
    );
  }

  Widget _stepButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Material(
      color: enabled ? primaryGreen : const Color(0xFFE6EDE7),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 28,
          height: 28,
          child: Icon(
            icon,
            size: 16,
            color: enabled ? Colors.white : Colors.grey,
          ),
        ),
      ),
    );
  }
}

class _PartyField extends StatelessWidget {
  const _PartyField({required this.party, required this.onTap});

  final Party? party;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final selected = party;
    final details = selected == null
        ? ''
        : [
            selected.area,
            selected.phone,
          ].where((value) => value.isNotEmpty).join(' • ');

    return Material(
      color: const Color(0xFFF8FBF8),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected == null
                  ? const Color(0xFFDCE8DD)
                  : primaryGreen.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: primaryGreen.withValues(alpha: 0.12),
                child: Icon(
                  selected == null
                      ? Icons.storefront_outlined
                      : Icons.storefront_rounded,
                  color: primaryGreen,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: selected == null
                    ? const Text(
                        'Tap to select party',
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: AppText.body,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selected.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: AppText.title,
                            ),
                          ),
                          if (details.isNotEmpty)
                            Text(
                              details,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: AppText.caption,
                              ),
                            ),
                        ],
                      ),
              ),
              const Icon(Icons.keyboard_arrow_down_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartyPickerSheet extends StatefulWidget {
  const _PartyPickerSheet({required this.selected});

  final Party? selected;

  @override
  State<_PartyPickerSheet> createState() => _PartyPickerSheetState();
}

class _PartyPickerSheetState extends State<_PartyPickerSheet> {
  late final TextEditingController _search;
  final ScrollController _scroll = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: context.read<PartyProvider>().search);
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _fetch(value));
  }

  Future<void> _fetch([String? search]) async {
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    await context.read<PartyProvider>().fetch(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
      search: search ?? _search.text,
    );
  }

  void _onScroll() {
    if (_scroll.position.extentAfter > 200) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    context.read<PartyProvider>().loadMore(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PartyProvider>();

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Select Party / Customer',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: AppText.heading,
                    color: darkGreen,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _search,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                onSubmitted: (value) {
                  _debounce?.cancel();
                  _fetch(value);
                },
                decoration: InputDecoration(
                  hintText: 'Search by name, owner or phone',
                  prefixIcon: const Icon(Icons.search, color: primaryGreen),
                  isDense: true,
                  filled: true,
                  fillColor: pageBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (provider.loading) const LinearProgressIndicator(minHeight: 2),
            Expanded(child: _buildList(provider)),
          ],
        ),
      ),
    );
  }

  Widget _buildList(PartyProvider provider) {
    final parties = provider.parties;

    if (parties.isEmpty) {
      if (provider.loading) return const SizedBox.shrink();
      final error = provider.errorMessage;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                error == null ? Icons.storefront_outlined : Icons.error_outline,
                size: 44,
                color: error == null ? primaryGreen : Colors.red,
              ),
              const SizedBox(height: 10),
              Text(
                error ?? 'No parties found',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (error != null) ...[
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: _fetch,
                  icon: const Icon(Icons.refresh, color: primaryGreen),
                  label: const Text(
                    'Retry',
                    style: TextStyle(color: primaryGreen),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      controller: _scroll,
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: parties.length + (provider.loadingMore ? 1 : 0),
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
      itemBuilder: (context, index) {
        if (index >= parties.length) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
            ),
          );
        }

        final item = parties[index];
        final isSelected = item == widget.selected;
        final subtitle = [
          if (item.owner.isNotEmpty) item.owner,
          if (item.phone.isNotEmpty) item.phone,
          if (item.area.isNotEmpty) item.area,
        ].join(' • ');

        return ListTile(
          onTap: () => Navigator.pop(context, item),
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFE8F5E9),
            child: Text(
              item.name.isEmpty ? '?' : item.name[0].toUpperCase(),
              style: const TextStyle(
                color: primaryGreen,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          title: Text(
            item.name,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: subtitle.isEmpty
              ? null
              : Text(subtitle, overflow: TextOverflow.ellipsis),
          trailing: isSelected
              ? const Icon(Icons.check_circle, color: primaryGreen)
              : null,
        );
      },
    );
  }
}
