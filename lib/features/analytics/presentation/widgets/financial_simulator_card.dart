import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';

class FinancialSimulatorCard extends ConsumerStatefulWidget {
  final int totalWealth;
  final int totalDebt;
  final int monthlyExpense;

  const FinancialSimulatorCard({
    super.key,
    required this.totalWealth,
    required this.totalDebt,
    required this.monthlyExpense,
  });

  @override
  ConsumerState<FinancialSimulatorCard> createState() =>
      _FinancialSimulatorCardState();
}

class _FinancialSimulatorCardState
    extends ConsumerState<FinancialSimulatorCard> {
  final _extraSaveCtrl = TextEditingController(text: '500.000');

  @override
  void dispose() {
    _extraSaveCtrl.dispose();
    super.dispose();
  }

  void _setPreset(int amount) {
    final formatted = ThousandsSeparatorFormatter.formatNumber(amount);
    _extraSaveCtrl.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final extraMonthly =
        ThousandsSeparatorFormatter.parseNumber(_extraSaveCtrl.text)
            .clamp(10000, 1000000000);

    final monthsToDebtFree =
        widget.totalDebt > 0 ? (widget.totalDebt / extraMonthly).ceil() : 0;

    final baseMonthlyNeed =
        widget.monthlyExpense > 0 ? widget.monthlyExpense : 3000000;
    final emergencyTarget = baseMonthlyNeed * 3;
    final emergencyGap =
        (emergencyTarget - widget.totalWealth).clamp(0, 999999999);
    final monthsToEmergency =
        emergencyGap > 0 ? (emergencyGap / extraMonthly).ceil() : 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: pal.border),
        boxShadow: pal.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr.simulatorHeader,
            style: TextStyle(
              color: pal.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr.simulatorDesc,
            style: TextStyle(color: pal.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _extraSaveCtrl,
            scrollPadding: const EdgeInsets.only(bottom: 180),
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              ThousandsSeparatorFormatter(),
            ],
            onChanged: (_) => setState(() {}),
            style: TextStyle(
                color: pal.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              labelText: tr.monthlySaveLabel,
              prefixText: CurrencyFormatter.symbol,
              prefixStyle: TextStyle(
                color: pal.primary,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _presetBtn(pal, '250k', 250000),
              const SizedBox(width: 6),
              _presetBtn(pal, '500k', 500000),
              const SizedBox(width: 6),
              _presetBtn(pal, '1M', 1000000),
              const SizedBox(width: 6),
              _presetBtn(pal, '2M', 2000000),
            ],
          ),
          const SizedBox(height: 14),
          _simResultTile(
            pal: pal,
            icon: Iconsax.card_tick,
            title: tr.debtFreeEstTitle,
            subtitle: CurrencyFormatter.format(widget.totalDebt),
            badge: widget.totalDebt == 0
                ? tr.paidLabel.toUpperCase()
                : '$monthsToDebtFree ${tr.monthsUnit}',
            badgeColor: widget.totalDebt == 0 ? pal.primary : pal.warning,
          ),
          const SizedBox(height: 10),
          _simResultTile(
            pal: pal,
            icon: Iconsax.shield_tick,
            title: tr.emergencyFundTitle,
            subtitle: CurrencyFormatter.format(emergencyTarget),
            badge: emergencyGap == 0
                ? tr.safeBadge
                : '$monthsToEmergency ${tr.monthsUnit}',
            badgeColor: emergencyGap == 0 ? pal.primary : pal.secondary,
          ),
        ],
      ),
    );
  }

  Widget _presetBtn(AppPalette pal, String label, int amount) => Expanded(
        child: InkWell(
          onTap: () => _setPreset(amount),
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
                color: pal.primary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );

  Widget _simResultTile({
    required AppPalette pal,
    required IconData icon,
    required String title,
    required String subtitle,
    required String badge,
    required Color badgeColor,
  }) =>
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: pal.surfaceLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: pal.border),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 17, color: badgeColor),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          color: pal.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 13)),
                  const SizedBox(height: 3),
                  Text(subtitle,
                      style:
                          TextStyle(color: pal.textSecondary, fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                badge,
                style: TextStyle(
                  color: badgeColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      );
}