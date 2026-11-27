import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/responsive.dart';
import '../core/theme.dart';
import '../models/dashboard_data.dart';
import '../models/expense.dart';
import '../providers/auth_provider.dart';
import '../providers/expense_category_provider.dart';
import '../providers/expense_history_provider.dart';
import '../providers/expense_provider.dart';

class ExpenseFormPage extends StatefulWidget {
  const ExpenseFormPage({super.key, this.initialCategoryCode});

  final String? initialCategoryCode;

  @override
  State<ExpenseFormPage> createState() => _ExpenseFormPageState();
}

class _ExpenseFormPageState extends State<ExpenseFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _amount = TextEditingController();

  String? selectedCode;
  DateTime expenseDate = DateTime.now();
  ExpenseAttachment? attachment;

  @override
  void initState() {
    super.initState();
    selectedCode = widget.initialCategoryCode;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCategories());
  }

  @override
  void dispose() {
    _description.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    final provider = context.read<ExpenseCategoryProvider>();
    await provider.fetch(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
    );
    if (!mounted) return;
    if (selectedCode == null || provider.byCode(selectedCode) == null) {
      setState(() {
        selectedCode = provider.categories.isEmpty
            ? null
            : provider.categories.first.code;
      });
    } else {
      setState(() {});
    }
  }

  Future<void> _pickDate(ExpenseCategoryProvider categories) async {
    final maxAge = categories.meta.maxAgeDays ?? 365;
    final first = DateTime.now().subtract(Duration(days: maxAge));
    final picked = await showDatePicker(
      context: context,
      initialDate: expenseDate.isBefore(first) ? first : expenseDate,
      firstDate: first,
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => expenseDate = picked);
  }

  Future<void> _pickAttachment() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file == null) return;
    setState(() {
      attachment = ExpenseAttachment(path: file.path, name: file.name);
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final categories = context.read<ExpenseCategoryProvider>();
    final selected = categories.byCode(selectedCode);
    if (selected == null) {
      _show('Please select a category.', error: true);
      return;
    }
    if (selected.descriptionRequired && _description.text.trim().isEmpty) {
      _show('Description is required for this category.', error: true);
      return;
    }
    if (selected.receiptRequired && attachment == null) {
      _show('Please upload a receipt for this category.', error: true);
      return;
    }

    final amount = double.tryParse(_amount.text.trim()) ?? 0;
    final limit = selected.maxAmount ?? categories.meta.maxAmount;
    if (limit != null && amount > limit) {
      _show('Amount cannot exceed ${formatInr(limit)}.', error: true);
      return;
    }

    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) {
      _show('Please log in again.', error: true);
      return;
    }

    final provider = context.read<ExpenseProvider>();
    if (provider.submitting) return;

    final result = await provider.submit(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
      categoryCode: selected.code,
      amount: amount,
      expenseDate: expenseDate,
      description: _description.text,
    );
    if (!mounted) return;
    if (!result.success) {
      _show(result.message ?? 'Could not submit expense.', error: true);
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(
          Icons.hourglass_top_rounded,
          color: Color(0xFFF9A825),
          size: 40,
        ),
        title: const Text('Expense Submitted'),
        content: Text(
          result.message ??
              'Your ${selected.name} claim of ${formatInr(amount)} is submitted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'OK',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (!mounted) return;
    await context.read<ExpenseHistoryProvider>().fetch(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
    );
    if (!mounted) return;
    Navigator.pop(context);
  }

  void _show(String message, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error ? Colors.red : AppColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final submitting = context.watch<ExpenseProvider>().submitting;
    final categories = context.watch<ExpenseCategoryProvider>();
    final selected = categories.byCode(selectedCode);
    final maxAmount = selected?.maxAmount ?? categories.meta.maxAmount;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Submit Expense',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.gradient),
        ),
      ),
      body: Stack(
        children: [
          if (categories.loading && categories.categories.isEmpty)
            const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          else if (categories.categories.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      categories.errorMessage ?? 'No categories found.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: _loadCategories,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else
            Form(
              key: _formKey,
              child: ListView(
                padding: centeredPadding(
                  MediaQuery.sizeOf(context).width,
                  maxWidth: Breakpoints.form,
                  top: 16,
                  bottom: 28,
                ),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.primary.withValues(
                            alpha: 0.15,
                          ),
                          child: const Icon(
                            Icons.category_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                selected?.name ?? 'Select category',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                maxAmount == null
                                    ? 'As per company policy'
                                    : 'Max amount ${formatInr(maxAmount)}',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _label('Expense Category'),
                  DropdownButtonFormField<String>(
                    value:
                        selectedCode != null &&
                            categories.byCode(selectedCode) != null
                        ? selectedCode
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.category_outlined),
                      hintText: 'Select category',
                    ),
                    items: [
                      for (final item in categories.categories)
                        DropdownMenuItem(
                          value: item.code,
                          child: Text(
                            item.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        selectedCode = value;
                        attachment = null;
                      });
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Category is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  _label('Expense Date'),
                  InkWell(
                    onTap: () => _pickDate(categories),
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.calendar_month_rounded),
                      ),
                      child: Text(
                        '${expenseDate.day.toString().padLeft(2, '0')}/'
                        '${expenseDate.month.toString().padLeft(2, '0')}/'
                        '${expenseDate.year}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  if (categories.meta.maxAgeDays != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Expense date can be up to ${categories.meta.maxAgeDays} days old.',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _label(
                    selected?.descriptionRequired == true
                        ? 'Description *'
                        : 'Description',
                  ),
                  TextFormField(
                    controller: _description,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Describe the expense',
                      prefixIcon: Icon(Icons.notes_rounded),
                    ),
                    validator: (value) {
                      if (selected?.descriptionRequired == true &&
                          (value == null || value.trim().isEmpty)) {
                        return 'Description is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  _label('Claimed Amount *'),
                  TextFormField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    decoration: const InputDecoration(
                      hintText: 'Enter amount',
                      prefixIcon: Icon(Icons.currency_rupee_rounded),
                    ),
                    validator: (value) {
                      final amount = double.tryParse(value?.trim() ?? '');
                      if (amount == null || amount <= 0) {
                        return 'Enter a valid amount';
                      }
                      final limit =
                          selected?.maxAmount ?? categories.meta.maxAmount;
                      if (limit != null && amount > limit) {
                        return 'Max allowed is ${formatInr(limit)}';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  _label(
                    selected?.receiptRequired == true
                        ? 'Attachment / Bill Upload *'
                        : 'Attachment / Bill Upload (optional)',
                  ),
                  _attachmentBox(selected?.receiptRequired == true),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFFE082)),
                    ),
                    child: const Text(
                      'Submission does not mean automatic approval. The claim stays pending until company review.',
                      style: TextStyle(
                        color: Color(0xFF8D6E00),
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 54,
                    child: ElevatedButton(
                      onPressed: submitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        disabledForegroundColor: Colors.white70,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: submitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Submit for Approval',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          if (submitting)
            const ColoredBox(
              color: Color(0xB3FFFFFF),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
        ],
      ),
    );
  }

  Widget _attachmentBox(bool required) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: _pickAttachment,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: attachment == null
                  ? AppColors.inputBorder
                  : AppColors.primary.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: [
              Icon(
                attachment == null
                    ? Icons.upload_file_rounded
                    : Icons.insert_drive_file_rounded,
                color: AppColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  attachment?.name ??
                      (required
                          ? 'Tap to upload receipt (required)'
                          : 'Tap to upload bill / receipt'),
                  style: TextStyle(
                    color: attachment == null
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                    fontWeight: attachment == null
                        ? FontWeight.w400
                        : FontWeight.w600,
                  ),
                ),
              ),
              if (attachment != null)
                IconButton(
                  onPressed: () => setState(() => attachment = null),
                  icon: const Icon(Icons.close_rounded),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
