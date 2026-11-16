import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/discount.dart';

class DiscountField extends StatefulWidget {
  const DiscountField({
    super.key,
    required this.percent,
    required this.onChanged,
    this.enabled = true,
  });

  final double percent;
  final ValueChanged<double> onChanged;
  final bool enabled;

  @override
  State<DiscountField> createState() => _DiscountFieldState();
}

class _DiscountFieldState extends State<DiscountField> {
  late final TextEditingController _controller;
  late final FocusNode _focus;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _label(widget.percent));
    _focus = FocusNode();
  }

  @override
  void didUpdateWidget(DiscountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_focus.hasFocus || oldWidget.percent == widget.percent) return;
    _controller.text = _label(widget.percent);
    _error = null;
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  String _label(double percent) {
    if (percent == 0) return '';
    if (percent == percent.roundToDouble()) return percent.toStringAsFixed(0);
    return percent.toStringAsFixed(2);
  }

  void _commit(String raw) {
    final parsed = PriceQuote.parsePercent(raw);
    setState(() => _error = parsed == null ? '0–100' : null);
    if (parsed == null || parsed == widget.percent) return;
    widget.onChanged(parsed);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 92,
      child: TextField(
        controller: _controller,
        focusNode: _focus,
        enabled: widget.enabled,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d{0,3}(\.\d{0,2})?')),
        ],
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        decoration: InputDecoration(
          labelText: 'Discount %',
          hintText: '0',
          isDense: true,
          errorText: _error,
          filled: true,
          fillColor: const Color(0xFFF7FBF7),
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onChanged: _commit,
      ),
    );
  }
}
