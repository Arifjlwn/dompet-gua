import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';

class FinancialSimulatorCard extends StatefulWidget {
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
  State<FinancialSimulatorCard> createState() => _FinancialSimulatorCardState();
}

class _FinancialSimulatorCardState extends State<FinancialSimulatorCard> {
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
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SIMULASI FINANSIAL & TARGET',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Simulasikan kemampuan sisih dana tambahan per bulan untuk pelunasan cicilan & dana darurat.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _extraSaveCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              ThousandsSeparatorFormatter(),
            ],
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              labelText: 'Kemampuan Sisih Dana / Bulan (Rp)',
              prefixText: 'Rp ',
              prefixStyle: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
              filled: true,
              fillColor: AppColors.surfaceLight,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _presetBtn('250rb', 250000),
              const SizedBox(width: 6),
              _presetBtn('500rb', 500000),
              const SizedBox(width: 6),
              _presetBtn('1 Jt', 1000000),
              const SizedBox(width: 6),
              _presetBtn('2 Jt', 2000000),
            ],
          ),
          const SizedBox(height: 14),
          _simResultTile(
            title: 'Estimasi Bebas Sisa Cicilan',
            subtitle: widget.totalDebt == 0
                ? 'Tidak ada tanggungan cicilan aktif'
                : 'Total sisa tanggungan: ${CurrencyFormatter.format(widget.totalDebt)}',
            badge: widget.totalDebt == 0 ? 'LUNAS' : '$monthsToDebtFree Bulan',
            badgeColor:
                widget.totalDebt == 0 ? AppColors.primary : AppColors.warning,
          ),
          const SizedBox(height: 10),
          _simResultTile(
            title: 'Dana Darurat Ideal (3x Pengeluaran)',
            subtitle: emergencyGap == 0
                ? 'Saldo total sudah melampaui target ${CurrencyFormatter.format(emergencyTarget)}'
                : 'Kurang ${CurrencyFormatter.format(emergencyGap)} dari target ${CurrencyFormatter.format(emergencyTarget)}',
            badge: emergencyGap == 0 ? 'AMAN' : '$monthsToEmergency Bulan',
            badgeColor:
                emergencyGap == 0 ? AppColors.primary : AppColors.secondary,
          ),
        ],
      ),
    );
  }

  Widget _presetBtn(String label, int amount) => Expanded(
        child: InkWell(
          onTap: () => _setPreset(amount),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );

  Widget _simResultTile({
    required String title,
    required String subtitle,
    required String badge,
    required Color badgeColor,
  }) =>
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 13)),
                  const SizedBox(height: 3),
                  Text(subtitle,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 11)),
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