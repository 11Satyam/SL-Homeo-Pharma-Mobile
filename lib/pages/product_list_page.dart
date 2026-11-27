import 'dart:async';

import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../core/discount.dart';

import '../core/responsive.dart';

import '../core/theme.dart';

import '../models/product.dart';

import '../providers/auth_provider.dart';

import '../providers/cart_provider.dart';

import '../providers/product_provider.dart';

import '../widgets/product_thumb.dart';

import 'product_detail_page.dart';

/// Lets the user pick products and quantities. Pops with a

/// `List<Map<String, dynamic>>` of the selected lines (empty selections pop

/// nothing).

class ProductListPage extends StatefulWidget {

  const ProductListPage({super.key, this.shopId});

  /// Party selected on the order. Sent as `shop_id` with each cart item.

  final int? shopId;

  @override

  State<ProductListPage> createState() => _ProductListPageState();

}

class _ProductListPageState extends State<ProductListPage> {

  static const Color green = Color(0xFF2E7D32);

  static const Color darkGreen = Color(0xFF1B5E20);

  static const Color background = Color(0xFFF5F7F5);

  static const Color ink = Color(0xFF172B32);

  static const Color muted = Color(0xFF829096);

  static const int maxQuantity = 9999;

  final TextEditingController searchController = TextEditingController();

  final ScrollController scrollController = ScrollController();

  Timer? _debounce;

  /// Selected products keyed by id, so selections survive search/filter

  /// changes that replace the visible list.

  final Map<int, Product> selectedProducts = {};

  final Map<int, int> quantities = {};

  final Map<int, TextEditingController> quantityControllers = {};
  final Map<int, TextEditingController> discountControllers = {};

  final Map<int, double> discounts = {};
  final Set<int> openOffers = {};

  final List<Map<String, dynamic>> _posted = [];

  bool submitting = false;

  @override

  void initState() {

    super.initState();

    scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback(

      (_) => _fetch(category: '', inStockOnly: false),

    );

  }

  @override

  void dispose() {

    _debounce?.cancel();

    searchController.dispose();

    scrollController.dispose();

    for (final controller in quantityControllers.values) {
      controller.dispose();
    }
    for (final controller in discountControllers.values) {
      controller.dispose();
    }

    super.dispose();

  }

  Future<void> _fetch({String? category, bool? inStockOnly}) async {

    if (!mounted) return;

    final auth = context.read<AuthProvider>();

    final token = auth.token;

    if (token == null) return;

    final provider = context.read<ProductProvider>();

    await provider.fetch(

      token: token,

      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',

      search: searchController.text,

      category: category ?? provider.category,

      inStockOnly: inStockOnly ?? provider.inStockOnly,

    );

  }

  void _onSearchChanged(String _) {

    setState(() {});

    _debounce?.cancel();

    _debounce = Timer(const Duration(milliseconds: 400), _fetch);

  }

  void _onScroll() {

    if (scrollController.position.extentAfter > 300) return;

    final auth = context.read<AuthProvider>();

    final token = auth.token;

    if (token == null) return;

    context.read<ProductProvider>().loadMore(

      token: token,

      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',

    );

  }

  Product _current(Product product) {

    for (final item in context.read<ProductProvider>().products) {

      if (item.id == product.id) return item;

    }

    return product;

  }

  List<Map<String, dynamic>> get cartItems {

    return selectedProducts.values

        .map(_current)

        .where((product) => product.inStock && (quantities[product.id] ?? 0) > 0)

        .map((product) {

          final qty = quantities[product.id]!;

          final quote = PriceQuote(

            originalUnit: product.priceInclTax,

            percent: discounts[product.id] ?? 0,

            quantity: qty,

          );

          return <String, dynamic>{

            'id': product.id,

            'name': product.name,

            'sku': product.sku,

            'unit': product.unit,

            'category': product.category,

            'price': product.priceInclTax,

            'sellingPrice': product.sellingPrice,

            'taxRate': product.taxRate,

            'discountPercent': quote.percent,

            'discountAmount': quote.discountAmount,

            'finalUnit': quote.finalUnit,

            'qty': qty,

            'total': quote.lineTotal,

            'imageUrl': product.imageUrl,

          };

        })

        .toList();

  }

  int get totalQuantity =>

      cartItems.fold(0, (sum, item) => sum + (item['qty'] as int));

  double get totalAmount =>

      cartItems.fold(0.0, (sum, item) => sum + (item['total'] as double));

  double get subtotalAmount => cartItems.fold(
        0.0,
        (sum, item) =>
            sum + ((item['price'] as num).toDouble() * (item['qty'] as int)),
      );

  double get totalDiscount =>
      (subtotalAmount - totalAmount).clamp(0, double.infinity).toDouble();

  TextEditingController _discountControllerFor(Product product) {
    return discountControllers.putIfAbsent(
      product.id,
      () => TextEditingController(
        text: (discounts[product.id] ?? 0).toStringAsFixed(0),
      ),
    );
  }

  void _setDiscount(
    Product product,
    double value, {
    bool syncController = true,
  }) {
    final safeValue = value.clamp(0.0, 100.0).toDouble();
    setState(() => discounts[product.id] = safeValue);
    if (syncController) {
      final controller = _discountControllerFor(product);
      final text = safeValue.toStringAsFixed(safeValue % 1 == 0 ? 0 : 2);
      controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  TextEditingController _controllerFor(Product product) {

    return quantityControllers.putIfAbsent(

      product.id,

      () => TextEditingController(text: '${quantities[product.id] ?? 0}'),

    );

  }

  void setQuantity(Product product, int value) {

    final current = _current(product);

    if (!current.inStock) {

      showMessage(

        'This product is currently not available',

        error: true,

      );

      return;

    }

    final qty = value.clamp(0, maxQuantity).toInt();

    setState(() {

      selectedProducts[current.id] = current;

      quantities[current.id] = qty;

      _controllerFor(current).value = TextEditingValue(

        text: qty.toString(),

        selection: TextSelection.collapsed(offset: qty.toString().length),

      );

    });

  }

  void onQuantityChanged(Product product, String value) {

    final current = _current(product);

    if (!current.inStock) {

      showMessage(

        'This product is currently not available',

        error: true,

      );

      return;

    }

    final qty = value.isEmpty ? 0 : int.tryParse(value);

    if (qty == null || qty < 0) return;

    setState(() {

      selectedProducts[current.id] = current;

      quantities[current.id] = qty;

    });

  }

  Future<void> openDetails(Product product) async {

    FocusScope.of(context).unfocus();

    final qty = await Navigator.push<int>(

      context,

      MaterialPageRoute(

        builder: (_) => ProductDetailPage(

          product: product,

          initialQuantity: quantities[product.id] ?? 0,

        ),

      ),

    );

    if (!mounted || qty == null) return;

    setQuantity(product, qty);

    if (qty > 0) showMessage('${product.name}: $qty ${product.unit} selected');

  }

  void showMessage(String message, {bool error = false}) {

    if (!mounted) return;

    ScaffoldMessenger.of(context)

      ..hideCurrentSnackBar()

      ..showSnackBar(

        SnackBar(

          content: Text(message),

          backgroundColor: error ? const Color(0xFFC62828) : null,

          behavior: SnackBarBehavior.floating,

        ),

      );

  }

  Future<void> addToOrder() async {

    if (submitting) return;

    final items = cartItems;

    if (items.isEmpty) {

      showMessage('Please select products first.');

      return;

    }

    final shopId = widget.shopId;

    if (shopId == null) {

      showMessage('Please select a party / customer first.');

      return;

    }

    final auth = context.read<AuthProvider>();

    final token = auth.token;

    if (token == null) {

      showMessage('Please log in again.');

      return;

    }

    setState(() => submitting = true);

    final cart = context.read<CartProvider>();

    String? error;

    for (final item in List<Map<String, dynamic>>.from(items)) {

      final result = await cart.addItem(

        token: token,

        tokenType: auth.loginResponse?.tokenType ?? 'Bearer',

        shopId: shopId,

        productId: item['id'] as int,

        qty: item['qty'] as int,

        discountPercent: item['discountPercent'] as double,

        unitPrice: (item['sellingPrice'] as num?)?.toDouble(),

        taxRate: (item['taxRate'] as num?)?.toDouble(),

        imageUrl: item['imageUrl'] as String?,

      );

      if (!mounted) return;

      if (!result.success) {

        error = result.message;

        break;

      }

      final id = item['id'] as int;

      selectedProducts.remove(id);

      quantities.remove(id);

      quantityControllers.remove(id)?.dispose();
      discountControllers.remove(id)?.dispose();
      discounts.remove(id);

      _posted.add(item);

    }

    if (!mounted) return;

    setState(() => submitting = false);

    if (error != null) {

      showMessage(error);

      return;

    }

    Navigator.pop(context, List<Map<String, dynamic>>.from(_posted));

  }

  void showCart() {
    if (cartItems.isEmpty) {
      showMessage('Please select products first.');
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final items = cartItems;
          final subtotal = subtotalAmount;
          final savings = totalDiscount;
          final payable = totalAmount;

          // Short screens (landscape): the whole sheet scrolls.
          final compact = MediaQuery.sizeOf(sheetContext).height < 500;

          return AppText.scale(
            sheetContext,
            child: SafeArea(
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.88,
              ),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: const BoxDecoration(
                color: Color(0xFFF7FAF7),
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              ),
              child: _sheetScroll(
                compact: compact,
                child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _sheetHandle(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your Order Cart',
                              style: TextStyle(
                                fontSize: AppText.heading,
                                fontWeight: FontWeight.w800,
                                color: ink,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Review products and savings',
                              style: TextStyle(
                                fontSize: AppText.subHeading,
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _pill('${items.length} products'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _sheetBody(
                    compact: compact,
                    child: items.isEmpty
                        ? const Center(
                            child: Text(
                              'Your cart is empty',
                              style: TextStyle(fontSize: AppText.subHeading),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            physics: compact
                                ? const NeverScrollableScrollPhysics()
                                : null,
                            itemCount: items.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, index) {
                              final item = items[index];
                              final id = item['id'] as int;
                              final qty = item['qty'] as int;
                              final originalUnit =
                                  (item['price'] as num).toDouble();
                              final finalUnit =
                                  (item['finalUnit'] as num).toDouble();
                              final lineTotal =
                                  (item['total'] as num).toDouble();
                              final discountPercent =
                                  (item['discountPercent'] as num).toDouble();
                              final hasDiscount = discountPercent > 0;
                              final originalLine = originalUnit * qty;
                              final saved = originalLine - lineTotal;

                              return Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFE4ECE4),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ProductThumb(
                                      imageUrl: item['imageUrl'] as String?,
                                      size: 44,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item['name'] as String,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: AppText.heading,
                                              fontWeight: FontWeight.w800,
                                              color: ink,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              if (hasDiscount)
                                                Text(
                                                  '₹${originalUnit.toStringAsFixed(2)}',
                                                  style: const TextStyle(
                                                    fontSize: AppText.meta,
                                                    color: muted,
                                                    decoration: TextDecoration
                                                        .lineThrough,
                                                  ),
                                                ),
                                              Text(
                                                hasDiscount
                                                    ? '₹${finalUnit.toStringAsFixed(2)} / unit'
                                                    : '₹${originalUnit.toStringAsFixed(2)} / unit',
                                                style: const TextStyle(
                                                  fontSize: AppText.subHeading,
                                                  fontWeight: FontWeight.w800,
                                                  color: darkGreen,
                                                ),
                                              ),
                                              if (hasDiscount)
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: const Color(
                                                      0xFFE8F5E9,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      14,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    '${discountPercent.toStringAsFixed(discountPercent % 1 == 0 ? 0 : 2)}% OFF',
                                                    style: const TextStyle(
                                                      color: darkGreen,
                                                      fontSize: AppText.meta,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '$qty ${item['unit']} × ₹${finalUnit.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                              fontSize: AppText.meta,
                                              color: muted,
                                            ),
                                          ),
                                          if (hasDiscount && saved > 0)
                                            Text(
                                              'You save ₹${saved.toStringAsFixed(2)}',
                                              style: const TextStyle(
                                                fontSize: AppText.meta,
                                                color: Color(0xFF2E7D32),
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        if (hasDiscount)
                                          Text(
                                            '₹${originalLine.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                              fontSize: AppText.meta,
                                              color: muted,
                                              decoration:
                                                  TextDecoration.lineThrough,
                                            ),
                                          ),
                                        Text(
                                          '₹${lineTotal.toStringAsFixed(2)}',
                                          style: const TextStyle(
                                            fontSize: AppText.heading,
                                            fontWeight: FontWeight.w800,
                                            color: darkGreen,
                                          ),
                                        ),
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          tooltip: 'Remove product',
                                          onPressed: () {
                                            setState(() {
                                              selectedProducts.remove(id);
                                              quantities.remove(id);
                                              discounts.remove(id);
                                              quantityControllers
                                                  .remove(id)
                                                  ?.dispose();
                                              discountControllers
                                                  .remove(id)
                                                  ?.dispose();
                                            });
                                            setSheetState(() {});
                                          },
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            color: Color(0xFFCC3D3D),
                                            size: 18,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE4ECE4)),
                    ),
                    child: Column(
                      children: [
                        _totalRow('Total quantity', '$totalQuantity'),
                        const SizedBox(height: 8),
                        _totalRow(
                          'Subtotal',
                          '₹${subtotal.toStringAsFixed(2)}',
                        ),
                        if (savings > 0) ...[
                          const SizedBox(height: 8),
                          _totalRow(
                            'Total discount savings',
                            '− ₹${savings.toStringAsFixed(2)}',
                          ),
                        ],
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(height: 1),
                        ),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Payable Total',
                                style: TextStyle(
                                  fontSize: AppText.heading,
                                  fontWeight: FontWeight.w800,
                                  color: ink,
                                ),
                              ),
                            ),
                            Text(
                              '₹${payable.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: AppText.heading,
                                fontWeight: FontWeight.w900,
                                color: darkGreen,
                              ),
                            ),
                          ],
                        ),
                        if (savings > 0) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF6EC),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.celebration_rounded,
                                  color: green,
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Customer saves ₹${savings.toStringAsFixed(2)} on this order',
                                    style: const TextStyle(
                                      color: darkGreen,
                                      fontSize: AppText.meta,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: FilledButton.icon(
                      onPressed: submitting || items.isEmpty
                          ? null
                          : () {
                              Navigator.pop(sheetContext);
                              addToOrder();
                            },
                      icon: const Icon(
                        Icons.add_shopping_cart_rounded,
                        size: 18,
                      ),
                      label: const Text(
                        'Add to Cart',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: AppText.subHeading,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: green,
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
        },
      ),
    );
  }

  /// On short screens (landscape) the whole cart sheet scrolls.
  Widget _sheetScroll({required bool compact, required Widget child}) =>
      compact ? SingleChildScrollView(child: child) : child;

  /// The cart list fills the sheet normally; on short screens it lays out
  /// at full height inside the sheet's scroll view.
  Widget _sheetBody({required bool compact, required Widget child}) =>
      compact ? child : Flexible(child: child);

  Widget _sheetHandle() => Center(

    child: Container(

      width: 42,

      height: 4,

      decoration: BoxDecoration(

        color: Colors.grey.shade300,

        borderRadius: BorderRadius.circular(10),

      ),

    ),

  );

  Widget _pill(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: const Color(0xFFEAF5EB),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: darkGreen,
        fontWeight: FontWeight.w700,
        fontSize: AppText.meta,
      ),
    ),
  );

  Widget _totalRow(String label, String value, {bool bold = false}) => Row(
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

  Widget _quantityButton({

    required IconData icon,

    required bool enabled,

    required VoidCallback onTap,

  }) {

    return Material(

      color: enabled ? green : const Color(0xFFDCE4DC),

      borderRadius: BorderRadius.circular(9),

      child: InkWell(

        onTap: enabled ? onTap : null,

        borderRadius: BorderRadius.circular(8),

        child: SizedBox(

          width: 32,

          height: 34,

          child: Icon(

            icon,

            size: 19,

            color: enabled ? Colors.white : Colors.grey,

          ),

        ),

      ),

    );

  }

  Widget quantityControl(Product product) {

    final qty = quantities[product.id] ?? 0;

    return Container(

      padding: const EdgeInsets.all(4),

      decoration: BoxDecoration(

        color: const Color(0xFFF0F7F0),

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: const Color(0xFFDCE9DD)),

      ),

      child: Row(

        mainAxisSize: MainAxisSize.min,

        children: [

          _quantityButton(

            icon: Icons.remove_rounded,

            enabled: qty > 0,

            onTap: () => setQuantity(product, qty - 1),

          ),

          const SizedBox(width: 4),

          SizedBox(

            width: 46,

            child: TextField(

              controller: _controllerFor(product),

              keyboardType: TextInputType.number,

              textAlign: TextAlign.center,

              maxLength: maxQuantity.toString().length,

              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),

              decoration: const InputDecoration(

                counterText: '',

                border: InputBorder.none,

                isDense: true,

                contentPadding: EdgeInsets.symmetric(vertical: 7),

              ),

              onChanged: (value) => onQuantityChanged(product, value),

            ),

          ),

           const SizedBox(width: 4),

          _quantityButton(

            icon: Icons.add_rounded,

            enabled: qty < maxQuantity,

            onTap: () => setQuantity(product, qty + 1),

          ),

        ],

      ),

    );

  }

  Widget _stockBadge(Product product) {

    if (!product.tracksStock) return const SizedBox.shrink();

    final inStock = product.availableQty > 0;

    final color = inStock ? green : const Color(0xFFC62828);

    return Container(

      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),

      decoration: BoxDecoration(

        color: color.withValues(alpha: 0.08),

        borderRadius: BorderRadius.circular(20),

      ),

      child: Text(

        inStock ? 'In stock: ${product.availableQty}' : 'Out of stock',

        style: TextStyle(

          color: color,

          fontSize: 10.5,

          fontWeight: FontWeight.w700,

        ),

      ),

    );

  }

  Widget _filterChip({

    required String label,

    required bool selected,

    required VoidCallback onTap,

    IconData? icon,

  }) {

    return Padding(

      padding: const EdgeInsets.only(right: 8),

      child: ChoiceChip(

        avatar: icon == null

            ? null

            : Icon(icon, size: 16, color: selected ? Colors.white : green),

        label: Text(label),

        selected: selected,

        showCheckmark: false,

        selectedColor: green,

        backgroundColor: Colors.white,

        side: BorderSide(color: selected ? green : const Color(0xFFDCE6DC)),

        labelStyle: TextStyle(

          color: selected ? Colors.white : green,

          fontWeight: FontWeight.w700,

          fontSize: 12,

        ),

        onSelected: (_) => onTap(),

      ),

    );

  }

  Widget _productCard(Product product) {

    final qty = quantities[product.id] ?? 0;

    final details = [

      if (product.sku.isNotEmpty) product.sku,

      if (product.category.isNotEmpty) product.category,

    ].join('  •  ');

    return GestureDetector(

      behavior: HitTestBehavior.opaque,

      onTap: () => openDetails(product),

      child: Container(

        margin: const EdgeInsets.only(bottom: 11),

        padding: const EdgeInsets.all(14),

        decoration: BoxDecoration(

          color: Colors.white,

          borderRadius: BorderRadius.circular(18),

          border: Border.all(

            color: qty > 0

                ? green.withValues(alpha: 0.45)

                : const Color(0xFFE4ECE4),

          ),

          boxShadow: [

            BoxShadow(

              color: Colors.black.withValues(alpha: 0.025),

              blurRadius: 12,

              offset: const Offset(0, 4),

            ),

          ],

        ),

        child: Column(

          children: [

            Row(

              crossAxisAlignment: CrossAxisAlignment.start,

              children: [

                Container(

                  width: 48,

                  height: 48,

                  decoration: BoxDecoration(

                    color: const Color(0xFFE8F5E9),

                    borderRadius: BorderRadius.circular(14),

                  ),

                  child: ProductThumb(imageUrl: product.imageUrl, size: 48),

                ),

                const SizedBox(width: 11),

                Expanded(

                  child: Column(

                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [

                      Row(

                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [

                          Expanded(

                            child: Text(

                              product.name,

                              style: const TextStyle(

                                fontSize: 14,

                                fontWeight: FontWeight.w800,

                                color: ink,

                              ),

                            ),

                          ),

                          const Icon(

                            Icons.chevron_right_rounded,

                            size: 20,

                            color: muted,

                          ),

                        ],

                      ),

                      if (details.isNotEmpty) ...[

                        const SizedBox(height: 4),

                        Text(

                          details,

                          maxLines: 1,

                          overflow: TextOverflow.ellipsis,

                          style: const TextStyle(fontSize: 11, color: muted),

                        ),

                      ],

                      const SizedBox(height: 6),

                      _stockBadge(product),

                    ],

                  ),

                ),

              ],

            ),

            const SizedBox(height: 12),

            Row(

              crossAxisAlignment: CrossAxisAlignment.end,

              children: [

                Expanded(

                  child: Column(

                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [

                      Text.rich(

                        TextSpan(

                          children: [

                            TextSpan(

                              text:

                                  '₹${product.priceInclTax.toStringAsFixed(2)}',

                              style: const TextStyle(

                                fontSize: 17,

                                fontWeight: FontWeight.w800,

                                color: green,

                              ),

                            ),

                            if (product.unit.isNotEmpty)

                              TextSpan(

                                text: ' / ${product.unit}',

                                style: const TextStyle(

                                  fontSize: 12,

                                  color: muted,

                                ),

                              ),

                          ],

                        ),

                      ),

                      const SizedBox(height: 2),

                      Text(

                        '₹${product.sellingPrice.toStringAsFixed(2)} + '

                        '${_formatRate(product.taxRate)}% GST',

                        style: const TextStyle(fontSize: 11, color: muted),

                      ),

                    ],

                  ),

                ),

                if (product.inStock) quantityControl(product),

              ],

            ),

            if (product.inStock) ...[

              const SizedBox(height: 10),

              _discountPanel(product, qty),

            ],

            if (!product.inStock) ...[

              const SizedBox(height: 10),

              Container(

                width: double.infinity,

                padding: const EdgeInsets.symmetric(

                  horizontal: 12,

                  vertical: 10,

                ),

                decoration: BoxDecoration(

                  color: const Color(0xFFFFEBEE),

                  borderRadius: BorderRadius.circular(11),

                ),

                child: const Text(

                  'This product is currently not available',

                  style: TextStyle(

                    color: Color(0xFFC62828),

                    fontSize: 12.5,

                    fontWeight: FontWeight.w700,

                  ),

                ),

              ),

            ],

            if (product.inStock && qty > 0) ...[

              const SizedBox(height: 12),

              Container(

                padding: const EdgeInsets.symmetric(

                  horizontal: 12,

                  vertical: 10,

                ),

                decoration: BoxDecoration(

                  color: const Color(0xFFF0F8F0),

                  borderRadius: BorderRadius.circular(11),

                ),

                child: Row(

                  children: [

                    Expanded(

                      child: Text(

                        '$qty ${product.unit} added',

                        style: const TextStyle(

                          color: Color(0xFF52735A),

                          fontSize: 12,

                          fontWeight: FontWeight.w600,

                        ),

                      ),

                    ),

                    Text(

                      'Line total: ₹${PriceQuote(originalUnit: product.priceInclTax, percent: discounts[product.id] ?? 0, quantity: qty).lineTotal.toStringAsFixed(2)}',

                      style: const TextStyle(

                        color: darkGreen,

                        fontWeight: FontWeight.w800,

                        fontSize: 12,

                      ),

                    ),

                  ],

                ),

              ),

            ],

          ],

        ),

      ),

    );

  }

  Widget _discountPanel(Product product, int qty) {
    final percent = (discounts[product.id] ?? 0).clamp(0.0, 100.0).toDouble();
    final quote = PriceQuote(
      originalUnit: product.priceInclTax,
      percent: percent,
      quantity: qty > 0 ? qty : 1,
    );
    final open = openOffers.contains(product.id);
    final percentLabel = percent % 1 == 0
        ? percent.toStringAsFixed(0)
        : percent.toStringAsFixed(2);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF7FBF7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE1EDE2)),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() {
              if (open) {
                openOffers.remove(product.id);
              } else {
                openOffers.add(product.id);
              }
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.local_offer_outlined, size: 16, color: green),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      percent > 0
                          ? '$percentLabel% off · Final ₹${quote.finalUnit.toStringAsFixed(2)}'
                          : 'Add offer',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: darkGreen,
                      ),
                    ),
                  ),
                  Icon(
                    open ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: muted,
                  ),
                ],
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final value in const [0.0, 5.0, 10.0, 15.0, 20.0])
                        ChoiceChip(
                          label: Text('${value.toStringAsFixed(0)}%'),
                          selected: percent == value,
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          selectedColor: green,
                          labelStyle: TextStyle(
                            color: percent == value ? Colors.white : ink,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                          onSelected: (_) => _setDiscount(product, value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Original ₹${quote.originalUnit.toStringAsFixed(2)}'
                          '  ·  Save ₹${quote.discountPerUnit.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 11, color: muted),
                        ),
                      ),
                      SizedBox(
                        width: 84,
                        height: 36,
                        child: TextFormField(
                          controller: _discountControllerFor(product),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: darkGreen,
                          ),
                          decoration: InputDecoration(
                            suffixText: '%',
                            isDense: true,
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onChanged: (raw) {
                            final value = double.tryParse(raw);
                            if (value != null) {
                              _setDiscount(product, value, syncController: false);
                            }
                          },
                          onFieldSubmitted: (raw) {
                            final value = double.tryParse(raw);
                            _setDiscount(product, value ?? 0);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _formatRate(double rate) => rate == rate.roundToDouble()

      ? rate.toStringAsFixed(0)

      : rate.toStringAsFixed(2);

  /// Product list slivers: centered state messages, or card rows that use
  /// two or three columns on tablets.
  List<Widget> _productSlivers(ProductProvider provider, double width) {
    final products = provider.products;

    if (products.isEmpty) {
      final Widget state;
      if (provider.loading) {
        state = const CircularProgressIndicator(color: green);
      } else {
        final error = provider.errorMessage;
        state = Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                error == null
                    ? Icons.search_off_rounded
                    : Icons.wifi_off_rounded,
                size: 44,
                color: error == null ? Colors.grey.shade400 : Colors.redAccent,
              ),
              const SizedBox(height: 8),
              Text(
                error ?? 'No products found',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (error != null) ...[
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: _fetch,
                  icon: const Icon(Icons.refresh, color: green),
                  label: const Text('Retry', style: TextStyle(color: green)),
                ),
              ],
            ],
          ),
        );
      }
      return [
        SliverFillRemaining(hasScrollBody: false, child: Center(child: state)),
      ];
    }

    final padding = centeredPadding(
      width,
      maxWidth: Breakpoints.wide,
      horizontal: 12,
      top: 4,
      bottom: 16,
    );
    final columns = listColumnsFor(width - padding.horizontal);
    final rows = (products.length / columns).ceil();
    return [
      SliverPadding(
        padding: padding,
        sliver: SliverList.builder(
          itemCount: rows + (provider.loadingMore ? 1 : 0),
          itemBuilder: (context, row) {
            if (row >= rows) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: green,
                    ),
                  ),
                ),
              );
            }
            final start = row * columns;
            return GridRow(
              columns: columns,
              spacing: 12,
              children: [
                for (final product in products.skip(start).take(columns))
                  _productCard(product),
              ],
            );
          },
        ),
      ),
    ];
  }

  @override

  Widget build(BuildContext context) {

    final provider = context.watch<ProductProvider>();

    final items = cartItems;

    return Scaffold(

      backgroundColor: background,

      appBar: AppBar(

        elevation: 0,

        titleSpacing: 18,

        title: const Column(

          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            Text(

              'Select Products',

              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),

            ),

            SizedBox(height: 2),

            Text(

              'SL Homeo Pharma',

              style: TextStyle(

                fontSize: 10,

                fontWeight: FontWeight.w500,

                color: Colors.white70,

              ),

            ),

          ],

        ),

        foregroundColor: Colors.white,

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

            tooltip: 'View selected',

            onPressed: showCart,

            icon: Badge(

              isLabelVisible: items.isNotEmpty,

              label: Text('${items.length}'),

              backgroundColor: Colors.white,

              textColor: darkGreen,

              child: const Icon(Icons.shopping_bag_outlined),

            ),

          ),

          const SizedBox(width: 4),

        ],

      ),

      body: LayoutBuilder(

        builder: (context, constraints) => RefreshIndicator(

          color: green,

          onRefresh: _fetch,

          child: CustomScrollView(

            controller: scrollController,

            physics: const AlwaysScrollableScrollPhysics(),

            slivers: [

              SliverToBoxAdapter(

                child: Container(

            width: double.infinity,

            padding: centeredPadding(
              constraints.maxWidth,
              maxWidth: Breakpoints.wide,
              top: 10,
              bottom: 12,
            ),

            decoration: const BoxDecoration(

              gradient: LinearGradient(

                colors: [green, darkGreen],

                begin: Alignment.topLeft,

                end: Alignment.bottomRight,

              ),

              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),

            ),

            child: TextField(

              controller: searchController,

              onChanged: _onSearchChanged,

              textInputAction: TextInputAction.search,

              onSubmitted: (_) {

                _debounce?.cancel();

                _fetch();

              },

              style: const TextStyle(color: ink),

              decoration: InputDecoration(

                hintText: 'Search medicines or SKU...',

                prefixIcon: const Icon(Icons.search_rounded, color: green),

                suffixIcon: searchController.text.isEmpty

                    ? null

                    : IconButton(

                        onPressed: () {

                          searchController.clear();

                          _onSearchChanged('');

                        },

                        icon: const Icon(Icons.close),

                      ),

                filled: true,

                fillColor: Colors.white,

                contentPadding: const EdgeInsets.symmetric(vertical: 14),

                border: OutlineInputBorder(

                  borderRadius: BorderRadius.circular(15),

                  borderSide: BorderSide.none,

                ),

              ),

            ),

          ),

              ),

              const SliverToBoxAdapter(child: SizedBox(height: 13)),

              SliverToBoxAdapter(

                child: SizedBox(

            height: 40,

            child: ListView(

              scrollDirection: Axis.horizontal,

              padding: centeredPadding(
                constraints.maxWidth,
                maxWidth: Breakpoints.wide,
                horizontal: 14,
              ),

              children: [

                _filterChip(

                  label: 'In stock',

                  icon: Icons.inventory_2_outlined,

                  selected: provider.inStockOnly,

                  onTap: () => _fetch(inStockOnly: !provider.inStockOnly),

                ),

                _filterChip(

                  label: 'All',

                  selected: provider.category.isEmpty,

                  onTap: () => _fetch(category: ''),

                ),

                for (final category in provider.categories)

                  _filterChip(

                    label: category,

                    selected: provider.category == category,

                    onTap: () => _fetch(category: category),

                  ),

              ],

            ),

          ),

              ),

              SliverToBoxAdapter(

                child: Padding(

            padding: centeredPadding(
              constraints.maxWidth,
              maxWidth: Breakpoints.wide,
              top: 14,
              bottom: 8,
            ),

            child: Row(

              children: [

                const Expanded(

                  child: Text(

                    'Available Products',

                    style: TextStyle(

                      fontSize: 16,

                      fontWeight: FontWeight.w800,

                      color: ink,

                    ),

                  ),

                ),

                Text(

                  '${provider.total} items',

                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),

                ),

              ],

            ),

          ),

              ),

              ..._productSlivers(provider, constraints.maxWidth),

            ],

          ),

        ),

      ),

      bottomNavigationBar: SafeArea(

        top: false,

        child: Container(

          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),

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

          child: Row(

            children: [

              Expanded(

                child: Column(

                  mainAxisSize: MainAxisSize.min,

                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [

                    Text(

                      '$totalQuantity qty • ${items.length} products',

                      style: const TextStyle(fontSize: 11, color: muted),

                    ),

                    const SizedBox(height: 4),

                    FittedBox(

                      fit: BoxFit.scaleDown,

                      alignment: Alignment.centerLeft,

                      child: Text(

                        '₹ ${totalAmount.toStringAsFixed(2)}',

                        style: const TextStyle(

                          fontSize: 18,

                          fontWeight: FontWeight.w800,

                          color: darkGreen,

                        ),

                      ),

                    ),

                  ],

                ),

              ),

              OutlinedButton(

                onPressed: showCart,

                style: OutlinedButton.styleFrom(

                  foregroundColor: green,

                  side: const BorderSide(color: green),

                  padding: const EdgeInsets.symmetric(

                    horizontal: 10,

                    vertical: 10,

                  ),

                  shape: RoundedRectangleBorder(

                    borderRadius: BorderRadius.circular(12),

                  ),

                ),

                child: const Text(
                  'View',
                  style: TextStyle(fontSize: AppText.subHeading),
                ),

              ),

              const SizedBox(width: 8),

              Flexible(

                child: FilledButton.icon(

                onPressed: submitting ? null : addToOrder,

                icon: submitting

                    ? const SizedBox(

                        width: 18,

                        height: 18,

                        child: CircularProgressIndicator(

                          strokeWidth: 2,

                          color: Colors.white,

                        ),

                      )

                    : const Icon(Icons.add_shopping_cart_rounded, size: 19),

                label: Text(

                  submitting ? 'Adding...' : 'Add to Cart',

                  maxLines: 1,

                  overflow: TextOverflow.ellipsis,

                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),

                ),

                style: FilledButton.styleFrom(

                  backgroundColor: green,

                  foregroundColor: Colors.white,

                  padding: const EdgeInsets.symmetric(

                    horizontal: 12,

                    vertical: 12,

                  ),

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

    );

  }

}
