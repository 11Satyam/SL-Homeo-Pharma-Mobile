import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/responsive.dart';
import '../core/theme.dart';
import '../models/dashboard_data.dart';
import '../models/order_record.dart';
import '../providers/auth_provider.dart';
import '../providers/order_list_provider.dart';
import '../widgets/order_invoice_share_button.dart';
import 'new_order_page.dart';
import 'order_detail_page.dart';

class OrderPage extends StatefulWidget {
  const OrderPage({super.key});

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;
  String _status = '';

  static const _statusFilters = <({String value, String label})>[
    (value: '', label: 'All'),
    (value: 'confirmed', label: 'Confirmed'),
    (value: 'pending', label: 'Pending'),
    (value: 'processing', label: 'Processing'),
    (value: 'delivered', label: 'Delivered'),
    (value: 'cancelled', label: 'Cancelled'),
  ];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({String? status, String? search}) async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    await context.read<OrderListProvider>().fetch(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
      status: status ?? _status,
      search: search ?? _search.text.trim(),
      clearDates: true,
      clearShop: true,
    );
  }

  void _onScroll() {
    if (!_scroll.hasClients || _scroll.position.extentAfter > 240) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    context.read<OrderListProvider>().loadMore(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
    );
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _load(search: value.trim());
    });
  }

  Future<void> _openNewOrder() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NewOrderPage()),
    );
    if (!mounted) return;
    await _load();
  }

  Future<void> _openDetail(OrderRecord order) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OrderDetailPage(orderId: order.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderListProvider>();

    return AppText.scale(
      context,
      child: Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNewOrder,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New Order',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: AppText.button,
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => Column(
          children: [
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: centeredPadding(
                constraints.maxWidth,
                maxWidth: Breakpoints.wide,
                top: 12,
                bottom: 12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Orders',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: AppText.pageTitle,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          provider.loading && provider.items.isEmpty
                              ? 'Loading...'
                              : '${provider.total} order${provider.total == 1 ? '' : 's'}',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: AppText.meta,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _search,
                    onChanged: _onSearchChanged,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (value) {
                      _debounce?.cancel();
                      _load(search: value.trim());
                    },
                    decoration: InputDecoration(
                      hintText: 'Search order no. or shop',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.primary,
                      ),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _search.clear();
                                _load(search: '');
                                setState(() {});
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                      isDense: true,
                      filled: true,
                      fillColor: AppColors.inputFill,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _statusFilters.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final filter = _statusFilters[index];
                        final selected = _status == filter.value;
                        return ChoiceChip(
                          label: Text(filter.label),
                          selected: selected,
                          onSelected: (_) {
                            setState(() => _status = filter.value);
                            _load(status: filter.value);
                          },
                          selectedColor: AppColors.primary.withValues(
                            alpha: 0.16,
                          ),
                          labelStyle: TextStyle(
                            color: selected
                                ? AppColors.primary
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                            fontSize: AppText.caption,
                          ),
                          side: BorderSide(
                            color: selected
                                ? AppColors.primary.withValues(alpha: 0.4)
                                : const Color(0xFFE0EAE0),
                          ),
                          backgroundColor: Colors.white,
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        );
                      },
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
      ),
    ),
    );
  }

  Widget _buildBody(OrderListProvider provider, double width) {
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
                error ?? 'No orders found',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: AppText.section,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                error == null
                    ? 'Create a new order or change filters to see results.'
                    : 'Pull to refresh or tap retry.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: AppText.body,
                ),
              ),
              const SizedBox(height: 12),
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
            top: 14,
            bottom: 100,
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
                  padding: EdgeInsets.all(16),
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
                  for (final order in provider.items.skip(start).take(columns))
                    _OrderCard(order: order, onTap: () => _openDetail(order)),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final OrderRecord order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final created = order.createdAt;
    final dateLabel = created == null
        ? '—'
        : '${created.day.toString().padLeft(2, '0')}/'
              '${created.month.toString().padLeft(2, '0')}/'
              '${created.year}';
    final itemLabel =
        '${order.items.length} item${order.items.length == 1 ? '' : 's'}'
        '${order.itemCount > 0 ? ' · ${order.itemCount} qty' : ''}';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE4ECE4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: onTap,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            order.number.isEmpty
                                ? 'Order #${order.id}'
                                : order.number,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: AppText.caption,
                              color: AppColors.darkGreen,
                            ),
                          ),
                        ),
                        _StatusChip(
                          status: order.status,
                          raw: order.rawStatus,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.primary.withValues(
                            alpha: 0.12,
                          ),
                          child: const Icon(
                            Icons.storefront_rounded,
                            color: AppColors.primary,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                order.shop.name.isEmpty
                                    ? 'Unknown shop'
                                    : order.shop.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: AppText.title,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                [
                                  if (order.staff.name.isNotEmpty)
                                    order.staff.name,
                                  dateLabel,
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: AppText.caption,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            itemLabel,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: AppText.caption,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              formatInr(order.total),
                              maxLines: 1,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: AppText.amount,
                                color: AppColors.darkGreen,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE4ECE4)),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
              child: OutlinedButton.icon(
                onPressed: () => shareOrderInvoice(context, order),
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                label: const Text(
                  'Share Invoice',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: AppText.caption,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                  visualDensity: VisualDensity.compact,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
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
