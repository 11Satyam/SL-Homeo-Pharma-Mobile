import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/responsive.dart';
import '../core/attendance_format.dart';
import '../core/theme.dart';
import '../models/dashboard_data.dart';
import '../models/party.dart';
import '../providers/auth_provider.dart';
import '../providers/collection_history_provider.dart';
import '../providers/collection_provider.dart';
import '../providers/party_provider.dart';
import 'collection_history_page.dart';
import 'expense_page.dart';

class CollectionExpensePage extends StatefulWidget {
  final bool expense;

  const CollectionExpensePage({super.key, this.expense = false});

  @override
  State<CollectionExpensePage> createState() => _CollectionExpensePageState();
}

class _CollectionExpensePageState extends State<CollectionExpensePage> {
  static const Color primary = Color(0xFF2E7D32);
  static const Color darkGreen = Color(0xFF1B5E20);
  static const Color background = Color(0xFFF5F8F5);

  late bool expense;

  Party? selectedParty;
  String? expenseCategory;
  String mode = 'Cash';
  bool loadingParties = false;

  final amount = TextEditingController();
  final reference = TextEditingController();
  final remarks = TextEditingController();

  final List<String> expenseCategories = [
    'Travel Expense',
    'Food Expense',
    'Other Expense',
  ];

  static const List<String> _defaultModes = [
    'Cash',
    'UPI',
    'Bank Transfer',
    'Cheque',
  ];

  List<String> get paymentModes {
    final configured =
        context.read<AuthProvider>().loginResponse?.config?.paymentMethods ??
        const <String>[];
    if (configured.isEmpty) return _defaultModes;
    return configured;
  }

  @override
  void initState() {
    super.initState();
    expense = false;
    expenseCategory = expenseCategories.first;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.expense) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ExpensePage()),
        );
        return;
      }
      final modes = paymentModes;
      if (modes.isNotEmpty && !modes.contains(mode)) {
        setState(() => mode = modes.first);
      }
      _loadParties();
      _loadHistory();
    });
  }

  @override
  void dispose() {
    amount.dispose();
    reference.dispose();
    remarks.dispose();
    super.dispose();
  }

  Future<void> _loadParties() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    setState(() => loadingParties = true);
    await context.read<PartyProvider>().fetch(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
    );
    if (!mounted) return;
    setState(() => loadingParties = false);
  }

  Future<void> _loadHistory() async {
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

  InputDecoration inputDecoration({required String hint, Widget? prefix}) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: prefix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFDCE8DD)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFDCE8DD)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: primary, width: 1.5),
      ),
    );
  }

  Widget fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF172B32),
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Future<void> saveEntry() async {
    FocusScope.of(context).unfocus();
    if (expense) {
      _saveExpenseLocally();
      return;
    }
    await _saveCollection();
  }

  void _saveExpenseLocally() {
    final parsedAmount = double.tryParse(amount.text.trim());
    if (parsedAmount == null || parsedAmount <= 0) {
      _show('Please enter a valid amount greater than zero', error: true);
      return;
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(
          Icons.check_circle_outline_rounded,
          color: primary,
          size: 42,
        ),
        title: const Text('Entry Saved'),
        content: Text(
          'Expense saved on this device.\n\n'
          'Category: $expenseCategory\n'
          'Amount: ₹${parsedAmount.toStringAsFixed(2)}',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              amount.clear();
              remarks.clear();
            },
            child: const Text(
              'OK',
              style: TextStyle(color: primary, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveCollection() async {
    final party = selectedParty;
    final parsedAmount = double.tryParse(amount.text.trim());
    if (party == null) {
      _show('Please select a party.', error: true);
      return;
    }
    if (parsedAmount == null || parsedAmount <= 0) {
      _show('Please enter a valid amount greater than zero', error: true);
      return;
    }
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) {
      _show('Please log in again.', error: true);
      return;
    }
    final referenceText = reference.text.trim();
    final method = _methodCode(mode);
    final needsReference =
        auth.loginResponse?.config?.referenceRequiredMethods
            .map(_methodCode)
            .contains(method) ??
        false;
    if (needsReference && referenceText.isEmpty) {
      _show('Please enter a reference for this payment mode.', error: true);
      return;
    }
    final result = await context.read<CollectionProvider>().save(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
      shopId: party.id,
      amount: parsedAmount.toStringAsFixed(2),
      method: method,
      reference: referenceText.isEmpty ? null : referenceText,
      remarks: remarks.text.trim(),
      collectedAt: clientTimestamp(),
    );
    if (!mounted) return;
    if (!result.success) {
      _show(result.message, error: true);
      return;
    }
    amount.clear();
    reference.clear();
    remarks.clear();
    _show(result.message);
    await _loadHistory();
  }

  String _methodCode(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
  }

  void _show(String message, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error ? Colors.red : primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Collection',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [primary, darkGreen],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CollectionHistoryPage(),
                ),
              );
              if (mounted) await _loadHistory();
            },
            icon: const Icon(Icons.history_rounded, color: Colors.white),
            label: const Text('History', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            color: primary,
            onRefresh: () async {
              await Future.wait([_loadParties(), _loadHistory()]);
            },
            child: ListView(
        padding: centeredPadding(
          MediaQuery.sizeOf(context).width,
          maxWidth: Breakpoints.form,
          top: 16,
          bottom: 16,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [primary, darkGreen]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Container(
                  height: 52,
                  width: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    expense
                        ? Icons.receipt_long_rounded
                        : Icons.account_balance_wallet_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        expense ? 'Record an Expense' : 'Record Collection',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 19,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        expense
                            ? 'Track your business spending'
                            : 'Record payments received from parties',
                        style: const TextStyle(
                          color: Color(0xFFE4F2E5),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE4ECE4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment<bool>(
                      value: false,
                      label: Text('Collection'),
                      icon: Icon(Icons.payments_outlined),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      label: Text('Expense'),
                      icon: Icon(Icons.receipt_long_outlined),
                    ),
                  ],
                  selected: {expense},
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    foregroundColor: primary,
                    selectedForegroundColor: Colors.white,
                    selectedBackgroundColor: primary,
                  ),
                  onSelectionChanged: (values) {
                    final next = values.first;
                    if (next) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ExpensePage(),
                        ),
                      );
                      return;
                    }
                    setState(() => expense = false);
                    if (context.read<PartyProvider>().parties.isEmpty) {
                      _loadParties();
                    }
                  },
                ),
                const SizedBox(height: 24),

                fieldLabel(expense ? 'Expense Category' : 'Select Party'),

                if (expense)
                  DropdownButtonFormField<String>(
                    key: const ValueKey('expense-category'),
                    value: expenseCategory,
                    isExpanded: true,
                    decoration: inputDecoration(
                      hint: 'Select a category',
                      prefix: const Icon(
                        Icons.category_outlined,
                        color: primary,
                      ),
                    ),
                    items: expenseCategories.map((item) {
                      return DropdownMenuItem<String>(
                        value: item,
                        child: Text(item, overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => expenseCategory = value);
                    },
                  )
                else
                  _partyField(),
                const SizedBox(height: 20),

                fieldLabel('Amount (₹)'),

                TextField(
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: inputDecoration(
                    hint: 'Enter amount',
                    prefix: const Icon(
                      Icons.currency_rupee_rounded,
                      color: primary,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                fieldLabel('Payment Mode'),

                DropdownButtonFormField<String>(
                  key: ValueKey('mode-$mode'),
                  value: paymentModes.contains(mode)
                      ? mode
                      : paymentModes.first,
                  isExpanded: true,
                  decoration: inputDecoration(
                    hint: 'Select payment mode',
                    prefix: const Icon(
                      Icons.account_balance_outlined,
                      color: primary,
                    ),
                  ),
                  items: paymentModes.map((item) {
                    return DropdownMenuItem<String>(
                      value: item,
                      child: Text(item),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => mode = value);
                    }
                  },
                ),
                const SizedBox(height: 20),

                if (!expense) ...[
                  fieldLabel('Reference (optional)'),
                  TextField(
                    controller: reference,
                    decoration: inputDecoration(
                      hint: 'UPI reference or cheque number',
                      prefix: const Icon(Icons.tag_rounded, color: primary),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                fieldLabel('Remarks (Optional)'),

                TextField(
                  controller: remarks,
                  maxLines: 3,
                  decoration: inputDecoration(
                    hint: 'Add notes or reference details',
                    prefix: const Icon(Icons.notes_rounded, color: primary),
                  ),
                ),
                const SizedBox(height: 26),

                SizedBox(
                  height: 54,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [primary, darkGreen],
                      ),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: ElevatedButton(
                      onPressed: context.watch<CollectionProvider>().submitting
                          ? null
                          : saveEntry,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        disabledForegroundColor: Colors.white70,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: context.watch<CollectionProvider>().submitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.check_circle_outline_rounded),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Text(
                                    expense ? 'Save Expense' : 'Save Collection',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (expense) ...[
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'Expense entries are saved on this device.',
                style: TextStyle(color: Color(0xFF829096), fontSize: 11),
              ),
            ),
          ],
          const SizedBox(height: 22),
          _historySection(),
        ],
            ),
          ),
          if (context.watch<CollectionProvider>().submitting)
            const ColoredBox(
              color: Color(0xB3FFFFFF),
              child: Center(child: CircularProgressIndicator(color: primary)),
            ),
        ],
      ),
    );
  }

  Widget _historySection() {
    final history = context.watch<CollectionHistoryProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Collection History',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            TextButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CollectionHistoryPage(),
                  ),
                );
                if (mounted) await _loadHistory();
              },
              child: const Text('View all'),
            ),
          ],
        ),
        if (history.loading && history.items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Center(child: CircularProgressIndicator(color: primary)),
          )
        else if (history.items.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE4ECE4)),
            ),
            child: Text(
              history.errorMessage ??
                  'No collections yet. Save a collection to see history here.',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          )
        else ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE4ECE4)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${history.total} entries',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  formatInr(history.totalAmount),
                  style: const TextStyle(
                    color: primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          ...history.items.take(4).map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: CollectionHistoryCard(
                item: item,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          CollectionHistoryPage(highlightId: item.id),
                    ),
                  );
                },
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _partyField() {
    final parties = context.watch<PartyProvider>().parties;
    final error = context.watch<PartyProvider>().errorMessage;
    if (loadingParties && parties.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Center(child: CircularProgressIndicator(color: primary)),
      );
    }
    if (parties.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            error ?? 'No parties found.',
            style: const TextStyle(color: Colors.red),
          ),
          TextButton(onPressed: _loadParties, child: const Text('Retry')),
        ],
      );
    }
    final selectedId = parties.any((party) => party.id == selectedParty?.id)
        ? selectedParty?.id
        : null;
    return DropdownButtonFormField<int>(
      key: ValueKey('party-$selectedId'),
      value: selectedId,
      isExpanded: true,
      decoration: inputDecoration(
        hint: 'Select a party',
        prefix: const Icon(Icons.storefront_outlined, color: primary),
      ),
      items: [
        for (final party in parties)
          DropdownMenuItem<int>(
            value: party.id,
            child: Text(
              party.area.isEmpty ? party.name : '${party.name} · ${party.area}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (id) {
        if (id == null) return;
        setState(() {
          selectedParty = parties.firstWhere((party) => party.id == id);
        });
      },
    );
  }
}
