import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/responsive.dart';
import '../core/theme.dart';
import '../models/collection_record.dart';
import '../models/dashboard_data.dart';
import '../providers/auth_provider.dart';
import '../providers/collection_history_provider.dart';

class CollectionHistoryPage extends StatefulWidget {
  const CollectionHistoryPage({super.key, this.highlightId});

  final int? highlightId;

  @override
  State<CollectionHistoryPage> createState() => _CollectionHistoryPageState();
}

class _CollectionHistoryPageState extends State<CollectionHistoryPage> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _load();
      final id = widget.highlightId;
      if (!mounted || id == null) return;
      final item = context.read<CollectionHistoryProvider>().byId(id);
      if (item != null) _openDetails(item);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    await context.read<CollectionHistoryProvider>().fetch(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
      clearStatus: true,
      clearShop: true,
      clearDates: true,
    );
  }

  void _onScroll() {
    if (!_scroll.hasClients || _scroll.position.extentAfter > 240) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    context.read<CollectionHistoryProvider>().loadMore(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
    );
  }

  void _openDetails(CollectionRecord item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _CollectionDetailSheet(item: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Collection History',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.gradient),
        ),
      ),
      body: Consumer<CollectionHistoryProvider>(
        builder: (context, provider, _) {
          return LayoutBuilder(
            builder: (context, constraints) => Column(
              children: [
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: centeredPadding(
                    constraints.maxWidth,
                    maxWidth: Breakpoints.wide,
                    horizontal: 12,
                    top: 12,
                    bottom: 10,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _summaryChip(
                              'Total',
                              formatInr(provider.totalAmount),
                              const Color(0xFF1565C0),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _summaryChip(
                              'Verified',
                              formatInr(provider.verifiedAmount),
                              AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _summaryChip(
                              'Entries',
                              '${provider.total}',
                              const Color(0xFF6A1B9A),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          provider.loading && provider.items.isEmpty
                              ? 'Loading collections...'
                              : '${provider.total} collection${provider.total == 1 ? '' : 's'}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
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
          );
        },
      ),
    );
  }

  Widget _buildBody(CollectionHistoryProvider provider, double width) {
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
                    ? Icons.payments_outlined
                    : Icons.error_outline_rounded,
                size: 52,
                color: error == null ? AppColors.primary : Colors.red,
              ),
              const SizedBox(height: 12),
              Text(
                error ?? 'No collections found',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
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
            top: 16,
            bottom: 16,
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
                  padding: EdgeInsets.symmetric(vertical: 16),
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
                  for (final item in provider.items.skip(start).take(columns))
                    CollectionHistoryCard(
                      item: item,
                      onTap: () => _openDetails(item),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _summaryChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CollectionHistoryCard extends StatelessWidget {
  const CollectionHistoryCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  final CollectionRecord item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE4ECE4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    child: const Icon(
                      Icons.payments_rounded,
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
                          item.shop.name.isEmpty
                              ? 'Unknown shop'
                              : item.shop.name,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        if (item.receiptNumber.isNotEmpty)
                          Text(
                            item.receiptNumber,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(child: _StatusChip(item: item)),
                ],
              ),
              const SizedBox(height: 12),
              _row('Amount', formatInr(item.amount)),
              _row('Method', item.methodLabel),
              _row('Collected', _fmt(item.collectedAt)),
              if ((item.remarks ?? '').isNotEmpty)
                _row('Remarks', item.remarks!),
              const SizedBox(height: 6),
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
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(DateTime? date) {
    if (date == null) return '—';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.item});

  final CollectionRecord item;

  @override
  Widget build(BuildContext context) {
    final color = item.verified
        ? AppColors.primary
        : item.status.toLowerCase() == 'collected'
        ? const Color(0xFF1565C0)
        : const Color(0xFFF9A825);
    final label = item.verified ? 'Verified' : item.statusLabel;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _CollectionDetailSheet extends StatelessWidget {
  const _CollectionDetailSheet({required this.item});

  final CollectionRecord item;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            item.shop.name.isEmpty ? 'Collection Detail' : item.shop.name,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          const SizedBox(height: 4),
          Text(
            formatInr(item.amount),
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 16),
          _line(
            'Receipt',
            item.receiptNumber.isEmpty ? '—' : item.receiptNumber,
          ),
          _line('Method', item.methodLabel),
          _line('Reference', item.reference ?? '—'),
          _line('Remarks', item.remarks ?? '—'),
          _line('Status', item.statusLabel),
          _line('Verified', item.verified ? 'Yes' : 'No'),
          _line('Collected At', _fmt(item.collectedAt, withTime: true)),
          _line('Recorded At', _fmt(item.recordedAt, withTime: true)),
        ],
      ),
    );
  }

  Widget _line(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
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
