import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_colors.dart';
import '../localization/app_strings.dart';
import '../utils/currency_formatter.dart';
import '../utils/thousands_formatter.dart';

class AmountCalculatorField extends ConsumerStatefulWidget {
  final TextEditingController controller;
  final String? label;
  final VoidCallback? onSave;
  final String? saveLabel;
  final bool canSave;
  final bool saving;

  const AmountCalculatorField({
    super.key,
    required this.controller,
    this.label,
    this.onSave,
    this.saveLabel,
    this.canSave = true,
    this.saving = false,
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
    HapticFeedback.selectionClick();
    final current = AmountCalculatorField.resolveAmount(widget.controller.text);
    _setFormattedFromRaw('${current + addValue}');
  }

  void _onKey(String key) {
    HapticFeedback.lightImpact();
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
    final rawText = widget.controller.text;
    final hasExpression = RegExp(r'[+\-×÷]').hasMatch(rawText);
    final evaluated = AmountCalculatorField.resolveAmount(rawText);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: widget.controller,
          readOnly: true,
          showCursor: true,
          onTap: () {
            if (!_showCalc) setState(() => _showCalc = true);
          },
          style: TextStyle(
            color: pal.textPrimary,
            fontSize: 21,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.3,
          ),
          decoration: InputDecoration(
            labelText: widget.label ?? tr.amountLabel,
            prefixText: CurrencyFormatter.symbol,
            prefixStyle: TextStyle(
              color: pal.primary,
              fontWeight: FontWeight.w900,
              fontSize: 20,
            ),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasExpression && evaluated > 0)
                  Container(
                    margin: const EdgeInsets.only(right: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: pal.primary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '= ${CurrencyFormatter.format(evaluated)}',
                      style: TextStyle(
                        color: pal.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                IconButton(
                  icon: Icon(
                    LucideIcons.calculator,
                    size: 19,
                    color: _showCalc ? pal.primary : pal.textSecondary,
                  ),
                  onPressed: () => setState(() => _showCalc = !_showCalc),
                ),
              ],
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
                    border:
                        Border.all(color: pal.danger.withValues(alpha: 0.5)),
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
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: pal.border),
            ),
            child: Column(
              children: [
                // Baris Operator Kalkulator (÷ × - + =)
                Row(
                  children: [
                    _opPill(pal, '÷'),
                    const SizedBox(width: 6),
                    _opPill(pal, '×'),
                    const SizedBox(width: 6),
                    _opPill(pal, '-'),
                    const SizedBox(width: 6),
                    _opPill(pal, '+'),
                    const SizedBox(width: 6),
                    _opPill(pal, '=', highlight: true),
                  ],
                ),
                const SizedBox(height: 6),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          children: [
                            _numRow(pal, ['7', '8', '9']),
                            const SizedBox(height: 6),
                            _numRow(pal, ['4', '5', '6']),
                            const SizedBox(height: 6),
                            _numRow(pal, ['1', '2', '3']),
                            const SizedBox(height: 6),
                            _numRow(pal, ['0', '000', 'DEL']),
                          ],
                        ),
                      ),
                      if (widget.onSave != null) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 1,
                          child: InkWell(
                            onTap: (widget.canSave && !widget.saving)
                                ? () {
                                    HapticFeedback.mediumImpact();
                                    widget.onSave!();
                                  }
                                : null,
                            borderRadius: BorderRadius.circular(14),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              decoration: BoxDecoration(
                                color: (widget.canSave && !widget.saving)
                                    ? pal.primary
                                    : pal.surfaceLight,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: (widget.canSave && !widget.saving)
                                    ? [
                                        BoxShadow(
                                          color: pal.primary
                                              .withValues(alpha: 0.32),
                                          blurRadius: 14,
                                          offset: const Offset(0, 4),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Iconsax.tick_circle,
                                    size: 22,
                                    color: (widget.canSave && !widget.saving)
                                        ? const Color(0xFF090D16)
                                        : pal.textSecondary,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    widget.saving
                                        ? '...'
                                        : (widget.saveLabel ??
                                            (tr.isEn ? 'Save' : 'Simpan')),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: (widget.canSave && !widget.saving)
                                          ? const Color(0xFF090D16)
                                          : pal.textSecondary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _opPill(AppPalette pal, String op, {bool highlight = false}) {
    return Expanded(
      child: InkWell(
        onTap: () => _onKey(op),
        borderRadius: BorderRadius.circular(9),
        child: Container(
          height: 32,
          decoration: BoxDecoration(
            color: highlight
                ? pal.primary.withValues(alpha: 0.24)
                : pal.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: highlight
                  ? pal.primary
                  : pal.primary.withValues(alpha: 0.35),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            op,
            style: TextStyle(
              color: pal.primary,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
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

  Widget _numRow(AppPalette pal, List<String> keys) => Row(
        children: keys.asMap().entries.map((entry) {
          final idx = entry.key;
          final k = entry.value;
          final isDel = k == 'DEL';
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: idx == keys.length - 1 ? 0 : 6),
              child: InkWell(
                onTap: () => _onKey(k),
                borderRadius: BorderRadius.circular(11),
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: isDel
                        ? pal.danger.withValues(alpha: 0.12)
                        : pal.surface,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: isDel
                          ? pal.danger.withValues(alpha: 0.35)
                          : pal.border,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: isDel
                      ? Icon(
                          LucideIcons.delete,
                          size: 16,
                          color: pal.danger,
                        )
                      : Text(
                          k,
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                ),
              ),
            ),
          );
        }).toList(),
      );
}