import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/dashboard_data.dart';
import '../models/expense.dart';
import '../providers/auth_provider.dart';
import '../providers/expense_provider.dart';

class ExpenseFormPage extends StatefulWidget {
  const ExpenseFormPage({super.key, this.initialCategory});

  final ExpenseCategory? initialCategory;

  @override
  State<ExpenseFormPage> createState() => _ExpenseFormPageState();
}

class _ExpenseFormPageState extends State<ExpenseFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _eligibleDays = TextEditingController(text: '1');
  final _travelLocation = TextEditingController();
  final _oneWayKm = TextEditingController();
  final _destination = TextEditingController();
  final _startLocation = TextEditingController();
  final _endLocation = TextEditingController();
  final _approvedKm = TextEditingController();
  final _claimedAmount = TextEditingController();

  late ExpenseCategory category;
  DateTime expenseDate = DateTime.now();
  DateTime? travelStart;
  DateTime? travelEnd;
  OtherExpenseSubcategory? otherSubcategory;
  ExpenseAttachment? attachment;

  @override
  void initState() {
    super.initState();
    category = widget.initialCategory ?? ExpenseCategory.headquarters;
  }

  @override
  void dispose() {
    _description.dispose();
    _eligibleDays.dispose();
    _travelLocation.dispose();
    _oneWayKm.dispose();
    _destination.dispose();
    _startLocation.dispose();
    _endLocation.dispose();
    _approvedKm.dispose();
    _claimedAmount.dispose();
    super.dispose();
  }

  int get _days => int.tryParse(_eligibleDays.text.trim()) ?? 0;
  double get _km => double.tryParse(_oneWayKm.text.trim()) ?? 0;
  double get _approved => double.tryParse(_approvedKm.text.trim()) ?? 0;
  double get _manual => double.tryParse(_claimedAmount.text.trim()) ?? 0;

  double _computed(ExpenseProvider provider) {
    return provider.calculateClaimed(
      category: category,
      eligibleDays: _days,
      approvedKm: _approved,
      claimedAmount: _manual,
    );
  }

  Future<void> _pickDate({
    required ValueChanged<DateTime> onPicked,
    DateTime? initial,
    DateTime? first,
    DateTime? last,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial ?? DateTime.now(),
      firstDate: first ?? DateTime(DateTime.now().year - 1),
      lastDate: last ?? DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) onPicked(picked);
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
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in again.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final provider = context.read<ExpenseProvider>();
    if (provider.submitting) return;
    final result = await provider.submit(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
      category: category,
      expenseDate: expenseDate,
      description: _description.text,
      eligibleDays: [
        ExpenseCategory.headquarters,
        ExpenseCategory.exHeadquarters,
        ExpenseCategory.outstation,
      ].contains(category)
          ? _days
          : null,
      travelLocation: category == ExpenseCategory.exHeadquarters
          ? _travelLocation.text
          : null,
      oneWayDistanceKm:
          category == ExpenseCategory.exHeadquarters ? _km : null,
      destination: category == ExpenseCategory.outstation
          ? _destination.text
          : null,
      travelStart: category == ExpenseCategory.outstation ? travelStart : null,
      travelEnd: category == ExpenseCategory.outstation ? travelEnd : null,
      startLocation:
          category == ExpenseCategory.travel ? _startLocation.text : null,
      endLocation:
          category == ExpenseCategory.travel ? _endLocation.text : null,
      approvedKm: category == ExpenseCategory.travel ? _approved : null,
      otherSubcategory:
          category == ExpenseCategory.other ? otherSubcategory : null,
      manualClaimedAmount:
          category == ExpenseCategory.other ? _manual : null,
      attachment: attachment,
    );
    if (!mounted) return;
    if (!result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message ?? 'Could not submit expense.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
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
              'Your ${category.shortTitle} claim of '
                  '${formatInr(result.entry!.claimedAmount)} is pending company approval.',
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
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final submitting = provider.submitting;
    final claimed = _computed(provider);
    final accent = category.accent;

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
          Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: accent.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: accent.withValues(alpha: 0.15),
                    child: Icon(category.icon, color: accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          category.rateLabel(provider.rates),
                          style: TextStyle(
                            color: accent,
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
            DropdownButtonFormField<ExpenseCategory>(
              value: category,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: [
                for (final item in ExpenseCategory.values)
                  DropdownMenuItem(
                    value: item,
                    child: Text(item.shortTitle),
                  ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  category = value;
                  attachment = null;
                });
              },
            ),
            const SizedBox(height: 16),
            _label('Expense Date'),
            _dateField(
              value: expenseDate,
              onTap: () => _pickDate(
                initial: expenseDate,
                last: DateTime.now(),
                onPicked: (date) => setState(() => expenseDate = date),
              ),
            ),
            const SizedBox(height: 16),
            ..._categoryFields(provider),
            _label('Description'),
            TextFormField(
              controller: _description,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Describe the expense / travel purpose',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Description is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            if (category == ExpenseCategory.other) ...[
              _label('Claimed Amount'),
              TextFormField(
                controller: _claimedAmount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                decoration: const InputDecoration(
                  hintText: 'Enter claimed amount',
                  prefixIcon: Icon(Icons.currency_rupee_rounded),
                ),
                onChanged: (_) => setState(() {}),
                validator: (value) {
                  final amount = double.tryParse(value?.trim() ?? '');
                  if (amount == null || amount <= 0) {
                    return 'Enter a valid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
            ] else ...[
              _label('Claimed Amount (auto-calculated)'),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.inputBorder),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calculate_rounded,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        formatInr(claimed),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const Text(
                      'Not approved yet',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            _label(
              category == ExpenseCategory.travel ||
                      category == ExpenseCategory.other
                  ? 'Attachment / Bill Upload *'
                  : 'Attachment / Bill Upload (optional)',
            ),
            _attachmentBox(),
            if (category.requiresCompanyApproval) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFE082)),
                ),
                child: Text(
                  category == ExpenseCategory.outstation
                      ? 'Outstation allowance requires company approval before final payment. Status will show as Pending until reviewed.'
                      : 'This claim is subject to company policy and approved bills. Submission does not mean automatic approval.',
                  style: const TextStyle(
                    color: Color(0xFF8D6E00),
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ),
            ],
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

  List<Widget> _categoryFields(ExpenseProvider provider) {
    switch (category) {
      case ExpenseCategory.headquarters:
        return [
          _label('Eligible Working Days'),
          _daysField(),
          const SizedBox(height: 8),
          _calcHint(
            'H.Q. Allowance = Eligible Days × ₹${provider.rates.hqPerDay.toStringAsFixed(0)}',
          ),
          const SizedBox(height: 16),
        ];
      case ExpenseCategory.exHeadquarters:
        return [
          _label('Travel Location'),
          TextFormField(
            controller: _travelLocation,
            decoration: const InputDecoration(
              hintText: 'Where did you travel?',
              prefixIcon: Icon(Icons.place_outlined),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Travel location is required';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _label('One-way Distance (KM)'),
          TextFormField(
            controller: _oneWayKm,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            decoration: InputDecoration(
              hintText:
                  'Minimum ${provider.rates.exHqMinOneWayKm.toStringAsFixed(0)} KM',
              prefixIcon: const Icon(Icons.straighten_rounded),
            ),
            onChanged: (_) => setState(() {}),
            validator: (value) {
              final km = double.tryParse(value?.trim() ?? '');
              if (km == null || km <= 0) return 'Enter a valid distance';
              if (!provider.rates.isExHqEligible(km)) {
                return 'Must be ${provider.rates.exHqMinOneWayKm.toStringAsFixed(0)} KM or more';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _label('Eligible Working Days'),
          _daysField(),
          const SizedBox(height: 8),
          _calcHint(
            'Ex-H.Q. Allowance = Eligible Days × ₹${provider.rates.exHqPerDay.toStringAsFixed(0)}',
          ),
          const SizedBox(height: 16),
        ];
      case ExpenseCategory.outstation:
        return [
          _label('Destination'),
          TextFormField(
            controller: _destination,
            decoration: const InputDecoration(
              hintText: 'Outstation destination',
              prefixIcon: Icon(Icons.location_city_rounded),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Destination is required';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _label('Travel Start Date'),
          _dateField(
            value: travelStart,
            hint: 'Select start date',
            onTap: () => _pickDate(
              initial: travelStart ?? expenseDate,
              onPicked: (date) => setState(() => travelStart = date),
            ),
          ),
          const SizedBox(height: 16),
          _label('Travel End Date'),
          _dateField(
            value: travelEnd,
            hint: 'Select end date',
            onTap: () => _pickDate(
              initial: travelEnd ?? travelStart ?? expenseDate,
              first: travelStart,
              onPicked: (date) => setState(() => travelEnd = date),
            ),
          ),
          const SizedBox(height: 16),
          _label('Eligible Days'),
          _daysField(),
          const SizedBox(height: 8),
          _calcHint(
            'Outstation Allowance = Eligible Days × ₹${provider.rates.outstationPerDay.toStringAsFixed(0)}',
          ),
          const SizedBox(height: 8),
          const Text(
            'Approval status will remain Pending until company review.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 16),
        ];
      case ExpenseCategory.travel:
        return [
          _label('Starting Location'),
          TextFormField(
            controller: _startLocation,
            decoration: const InputDecoration(
              hintText: 'From',
              prefixIcon: Icon(Icons.trip_origin_rounded),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Starting location is required';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _label('Destination'),
          TextFormField(
            controller: _endLocation,
            decoration: const InputDecoration(
              hintText: 'To',
              prefixIcon: Icon(Icons.flag_rounded),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Destination is required';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _label('Total Approved Kilometres'),
          TextFormField(
            controller: _approvedKm,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            decoration: const InputDecoration(
              hintText: 'Approved KM',
              prefixIcon: Icon(Icons.speed_rounded),
            ),
            onChanged: (_) => setState(() {}),
            validator: (value) {
              final km = double.tryParse(value?.trim() ?? '');
              if (km == null || km <= 0) return 'Enter approved kilometres';
              return null;
            },
          ),
          const SizedBox(height: 8),
          _calcHint(
            'Travel Allowance = Approved KM × ₹${provider.rates.travelPerKm.toStringAsFixed(2)}',
          ),
          const SizedBox(height: 16),
        ];
      case ExpenseCategory.other:
        return [
          _label('Expense Subcategory'),
          DropdownButtonFormField<OtherExpenseSubcategory>(
            value: otherSubcategory,
            decoration: const InputDecoration(
              hintText: 'Select subcategory',
              prefixIcon: Icon(Icons.list_alt_rounded),
            ),
            items: [
              for (final item in OtherExpenseSubcategory.values)
                DropdownMenuItem(value: item, child: Text(item.label)),
            ],
            onChanged: (value) => setState(() => otherSubcategory = value),
            validator: (value) {
              if (value == null) return 'Select a subcategory';
              return null;
            },
          ),
          const SizedBox(height: 8),
          _calcHint(
            'Other expenses = actual claimed amount, subject to policy and approved bills.',
          ),
          const SizedBox(height: 16),
        ];
    }
  }

  Widget _daysField() {
    return TextFormField(
      controller: _eligibleDays,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: const InputDecoration(
        hintText: 'Number of eligible days',
        prefixIcon: Icon(Icons.event_available_rounded),
      ),
      onChanged: (_) => setState(() {}),
      validator: (value) {
        final days = int.tryParse(value?.trim() ?? '');
        if (days == null || days < 1) return 'Enter at least 1 day';
        return null;
      },
    );
  }

  Widget _dateField({
    required VoidCallback onTap,
    DateTime? value,
    String hint = 'Select date',
  }) {
    final text = value == null
        ? hint
        : '${value.day.toString().padLeft(2, '0')}/'
            '${value.month.toString().padLeft(2, '0')}/'
            '${value.year}';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.calendar_month_rounded),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: value == null
                ? AppColors.textSecondary
                : AppColors.textPrimary,
            fontWeight: value == null ? FontWeight.w400 : FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _attachmentBox() {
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
                  attachment?.name ?? 'Tap to upload bill / travel document',
                  style: TextStyle(
                    color: attachment == null
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                    fontWeight:
                        attachment == null ? FontWeight.w400 : FontWeight.w600,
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

  Widget _calcHint(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 12,
        fontStyle: FontStyle.italic,
      ),
    );
  }
}
