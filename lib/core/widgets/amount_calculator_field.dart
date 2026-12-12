import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_colors.dart';
import '../localization/app_strings.dart';
import '../utils/currency_formatter.dart';
import '../utils/thousands_formatter.dart';

class _MathExpressionFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cleaned = newValue.text.replaceAll(RegExp(r'[^0-9+\-*/×÷]'), '');
    if (cleaned.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final formatted = cleaned.replaceAllMapped(RegExp(r'\d+'), (match) {
      final numVal = int.tryParse(match.group(0)!) ?? 0;
      return ThousandsSeparatorFormatter.formatNumber(numVal);
    });

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class AmountCalculatorField extends ConsumerStatefulWidget {
  final TextEditingController controller;
  final String? label;
  const AmountCalculatorField({
    super.key,
    required this.controller,
    this.label,
  });

  static int resolveAmount(String rawText) {
    final cleaned = rawText
        .replaceAll('.', '')
        .replaceAll(',', '')
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll(' ', '');
    if (cleaned.isEmpty) return 0;

    final tokens = RegExp(r'(\d+|[+\-*/])')
        .allMatches(cleaned)
        .map((m) => m.group(0)!)
        .toList();
    if (tokens.isEmpty) return 0;

    final List<String> pass1 = [];
    int i = 0;
    while (i < tokens.length) {
      final t = tokens[i];
      if ((t == '*' || t == '/') &&
          pass1.isNotEmpty &&
          i + 1 < tokens.length) {
        final left = double.tryParse(pass1.removeLast()) ?? 0;
        final right = double.tryParse(tokens[i + 1]) ?? 0;
        final res = t == '*' ? left * right : (right == 0 ? 0.0 : left / right);
        pass1.add(res.round().toString());
        i += 2;
      } else {
        pass1.add(t);
        i++;
      }
    }

    int total = int.tryParse(pass1.first) ?? 0;
    int j = 1;
    while (j + 1 < pass1.length) {
      final op = pass1[j];
      final val = int.tryParse(pass1[j + 1]) ?? 0;
      if (op == '+') total += val;
      if (op == '-') total -= val;
      j += 2;
    }
    return total < 0 ? 0 : total;
  }

  @override
  ConsumerState<AmountCalculatorField> createState() =>
      _AmountCalculatorFieldState();
}

class _AmountCalculatorFieldState extends ConsumerState<AmountCalculatorField> {
  bool _showCalc = true;

  void _setFormattedFromRaw(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9+\-*/×÷]'), '');
    final formatted = cleaned.replaceAllMapped(RegExp(r'\d+'), (match) {
      final numVal = int.tryParse(match.group(0)!) ?? 0;
      return ThousandsSeparatorFormatter.formatNumber(numVal);
    });
    widget.controller.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  void _addPreset(int addValue) {
    final current = AmountCalculatorField.resolveAmount(widget.controller.text);
    final next = current + addValue;
    _setFormattedFromRaw('$next');
  }

  void _onKey(String key) {
    final text = widget.controller.text;
    if (key == 'C') {
      widget.controller.clear();
      return;
    }
    if (key == 'DEL') {
      if (text.isNotEmpty) {
        _setFormattedFromRaw(text.substring(0, text.length - 1));
      }
      return;
    }
    if (key == '=') {
      final res = AmountCalculatorField.resolveAmount(text);
      _setFormattedFromRaw(res == 0 ? '' : '$res');
      return;
    }

    const ops = ['+', '-', '×', '÷'];
    if (ops.contains(key)) {
      if (text.isEmpty) return;
      final lastChar = text[text.length - 1];
      if (ops.contains(lastChar)) {
        _setFormattedFromRaw(text.substring(0, text.length - 1) + key);
        return;
      }
    }

    _setFormattedFromRaw('$text$key');
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: widget.controller,
          keyboardType: TextInputType.number,
          inputFormatters: [_MathExpressionFormatter()],
          style: TextStyle(
            color: pal.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
          decoration: InputDecoration(
            labelText: widget.label ?? tr.amountLabel,
            prefixText: CurrencyFormatter.symbol,
            prefixStyle: TextStyle(
              color: pal.primary,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
            suffixIcon: IconButton(
              icon: Icon(
                Icons.calculate_rounded,
                color: _showCalc ? pal.primary : pal.textSecondary,
              ),
              onPressed: () => setState(() => _showCalc = !_showCalc),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _presetChip(pal, '+10k', () => _addPreset(10000)),
            const SizedBox(width: 6),
            _presetChip(pal, '+20k', () => _addPreset(20000)),
            const SizedBox(width: 6),
            _presetChip(pal, '+50k', () => _addPreset(50000)),
            const SizedBox(width: 6),
            _presetChip(pal, '+100k', () => _addPreset(100000)),
            const SizedBox(width: 6),
            Expanded(
              child: InkWell(
                onTap: () => _onKey('C'),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    color: pal.danger.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: pal.danger.withValues(alpha: 0.5)),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    tr.resetBtn,
                    style: TextStyle(
                      color: pal.danger,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_showCalc) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: pal.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: pal.border),
            ),
            child: Column(
              children: [
                _calcRow(pal, ['7', '8', '9', '÷']),
                const SizedBox(height: 6),
                _calcRow(pal, ['4', '5', '6', '×']),
                const SizedBox(height: 6),
                _calcRow(pal, ['1', '2', '3', '-']),
                const SizedBox(height: 6),
                _calcRow(pal, ['0', '000', 'DEL', '+']),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  height: 36,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: pal.primary.withValues(alpha: 0.18),
                      foregroundColor: pal.primary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                            color: pal.primary.withValues(alpha: 0.5)),
                      ),
                    ),
                    onPressed: () => _onKey('='),
                    child: Text(
                      tr.calcResultBtn,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _presetChip(AppPalette pal, String label, VoidCallback onTap) =>
      Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              color: pal.surfaceLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: pal.border),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: pal.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );

  Widget _calcRow(AppPalette pal, List<String> keys) => Row(
        children: keys.asMap().entries.map((entry) {
          final idx = entry.key;
          final k = entry.value;
          final isOp = ['÷', '×', '-', '+', 'DEL'].contains(k);
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: idx == keys.length - 1 ? 0 : 6),
              child: InkWell(
                onTap: () => _onKey(k),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  height: 38,
                  decoration: BoxDecoration(
                    color: isOp
                        ? pal.primary.withValues(alpha: 0.14)
                        : pal.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: pal.border),
                  ),
                  alignment: Alignment.center,
                  child: k == 'DEL'
                      ? Icon(Icons.backspace_outlined,
                          size: 16, color: pal.primary)
                      : Text(
                          k,
                          style: TextStyle(
                            color: isOp ? pal.primary : pal.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                ),
              ),
            ),
          );
        }).toList(),
      );
}