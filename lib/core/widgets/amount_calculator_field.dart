import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../utils/currency_formatter.dart';

class AmountCalculatorField extends StatefulWidget {
  final TextEditingController controller;
  final String label;

  const AmountCalculatorField({
    super.key,
    required this.controller,
    this.label = 'Nominal (Rp)',
  });

  @override
  State<AmountCalculatorField> createState() => _AmountCalculatorFieldState();
}

class _AmountCalculatorFieldState extends State<AmountCalculatorField> {
  final _exprCtrl = TextEditingController();
  bool _showCalc = false;

  @override
  void initState() {
    super.initState();
    _exprCtrl.text = widget.controller.text;
    _exprCtrl.addListener(_syncResult);
  }

  @override
  void dispose() {
    _exprCtrl.removeListener(_syncResult);
    _exprCtrl.dispose();
    super.dispose();
  }

  void _syncResult() {
    final val = _evaluate(_exprCtrl.text);
    widget.controller.text = val > 0 ? '$val' : '';
    setState(() {});
  }

  int _evaluate(String raw) {
    final clean = raw.replaceAll(' ', '').replaceAll('x', '*').replaceAll('×', '*').replaceAll('÷', '/');
    if (clean.isEmpty) return 0;

    try {
      final tokens = RegExp(r'(\d+\.?\d*|[+\-*/])').allMatches(clean).map((m) => m.group(0)!).toList();
      if (tokens.isEmpty) return 0;

      // Pass 1: * dan /
      final pass1 = <String>[];
      int i = 0;
      while (i < tokens.length) {
        final t = tokens[i];
        if ((t == '*' || t == '/') && pass1.isNotEmpty && i + 1 < tokens.length) {
          final prev = double.tryParse(pass1.removeLast()) ?? 0;
          final next = double.tryParse(tokens[i + 1]) ?? 0;
          final res = t == '*' ? (prev * next) : (next == 0 ? 0.0 : prev / next);
          pass1.add('$res');
          i += 2;
        } else {
          pass1.add(t);
          i++;
        }
      }

      // Pass 2: + dan -
      double total = double.tryParse(pass1.first) ?? 0;
      for (int j = 1; j < pass1.length; j += 2) {
        if (j + 1 >= pass1.length) break;
        final op = pass1[j];
        final numVal = double.tryParse(pass1[j + 1]) ?? 0;
        if (op == '+') total += numVal;
        if (op == '-') total -= numVal;
      }
      return total < 0 ? 0 : total.round();
    } catch (_) {
      return int.tryParse(clean) ?? 0;
    }
  }

  void _append(String char) {
    _exprCtrl.text = '${_exprCtrl.text}$char';
  }

  void _addQuick(int add) {
    final current = int.tryParse(widget.controller.text) ?? 0;
    final next = current + add;
    _exprCtrl.text = '$next';
  }

  @override
  Widget build(BuildContext context) {
    final evaluated = int.tryParse(widget.controller.text) ?? 0;
    final hasOperator = RegExp(r'[+\-*/x×÷]').hasMatch(_exprCtrl.text);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _exprCtrl,
          keyboardType: TextInputType.text,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: 'Contoh: 25000 atau 15000+12000',
            filled: true,
            fillColor: AppColors.surfaceLight,
            suffixIcon: IconButton(
              tooltip: 'Buka / Tutup Kalkulator',
              onPressed: () => setState(() => _showCalc = !_showCalc),
              icon: Icon(
                Icons.calculate_rounded,
                color: _showCalc ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
        ),
        if (hasOperator && evaluated > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              '= ${CurrencyFormatter.format(evaluated)}',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            _quickChip('+10rb', () => _addQuick(10000)),
            const SizedBox(width: 6),
            _quickChip('+20rb', () => _addQuick(20000)),
            const SizedBox(width: 6),
            _quickChip('+50rb', () => _addQuick(50000)),
            const SizedBox(width: 6),
            _quickChip('+100rb', () => _addQuick(100000)),
            const SizedBox(width: 6),
            _quickChip('Reset', () => _exprCtrl.clear(), isDanger: true),
          ],
        ),
        if (_showCalc) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _calcRow(['7', '8', '9', '÷']),
                const SizedBox(height: 6),
                _calcRow(['4', '5', '6', '×']),
                const SizedBox(height: 6),
                _calcRow(['1', '2', '3', '-']),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _calcBtn('0'),
                    const SizedBox(width: 6),
                    _calcBtn('000'),
                    const SizedBox(width: 6),
                    _calcBtn('⌫', isAccent: true, onTap: () {
                      if (_exprCtrl.text.isNotEmpty) {
                        _exprCtrl.text = _exprCtrl.text.substring(0, _exprCtrl.text.length - 1);
                      }
                    }),
                    const SizedBox(width: 6),
                    _calcBtn('+', isAccent: true),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _quickChip(String label, VoidCallback onTap, {bool isDanger = false}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isDanger
                ? AppColors.danger.withValues(alpha: 0.14)
                : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isDanger ? AppColors.danger.withValues(alpha: 0.4) : AppColors.border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: isDanger ? AppColors.danger : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _calcRow(List<String> keys) {
    return Row(
      children: [
        for (int i = 0; i < keys.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          _calcBtn(keys[i], isAccent: i == 3),
        ],
      ],
    );
  }

  Widget _calcBtn(String label, {bool isAccent = false, VoidCallback? onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap ?? () => _append(label),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 38,
          decoration: BoxDecoration(
            color: isAccent
                ? AppColors.primary.withValues(alpha: 0.18)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: isAccent ? AppColors.primary : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}