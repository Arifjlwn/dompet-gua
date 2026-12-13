import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../wallets/models/wallet_model.dart';

class MutationFilterSelectorButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const MutationFilterSelectorButton({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: active ? pal.primary.withValues(alpha: 0.14) : pal.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: active ? pal.primary : pal.border),
          boxShadow: pal.cardShadow,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 15,
              color: active ? pal.primary : pal.textSecondary,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: active ? pal.primary : pal.textPrimary,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: active ? pal.primary : pal.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class MutationTypeSegmentBar extends ConsumerWidget {
  final String selectedFilter;
  final ValueChanged<String> onChanged;

  const MutationTypeSegmentBar({
    super.key,
    required this.selectedFilter,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pal.border),
      ),
      child: Row(
        children: [
          _item(pal, 'all', tr.filterAll),
          _item(pal, 'expense', tr.filterOut),
          _item(pal, 'income', tr.filterIn),
          _item(pal, 'side_income', tr.filterOjol),
        ],
      ),
    );
  }

  Widget _item(AppPalette pal, String key, String label) {
    final active = selectedFilter == key;
    return Expanded(
      child: InkWell(
        onTap: () => onChanged(key),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? pal.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: active ? const Color(0xFF090D16) : pal.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showMutationWalletPicker({
  required BuildContext context,
  required List<WalletModel> wallets,
  required String? selectedWalletId,
  required AppStrings tr,
  required ValueChanged<String?> onSelected,
}) async {
  final pal = context.colors;
  final maxSheetHeight = MediaQuery.of(context).size.height * 0.72;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: pal.surface,
    constraints: const BoxConstraints(maxWidth: 430),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr.selectWalletLabel,
                style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _pickerTile(
                        pal: pal,
                        title: tr.allAccountsLabel,
                        selected: selectedWalletId == null,
                        onTap: () {
                          onSelected(null);
                          Navigator.pop(ctx);
                        },
                      ),
                      ...wallets.map(
                        (w) => _pickerTile(
                          pal: pal,
                          title: w.name,
                          subtitle: CurrencyFormatter.format(w.balance),
                          selected: selectedWalletId == w.id,
                          onTap: () {
                            onSelected(w.id);
                            Navigator.pop(ctx);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showMutationPeriodPicker({
  required BuildContext context,
  required String currentPreset,
  required DateTimeRange? customRange,
  required AppStrings tr,
  required ValueChanged<String> onPresetSelected,
  required ValueChanged<DateTimeRange> onCustomRangeSelected,
}) async {
  final pal = context.colors;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: pal.surface,
    constraints: const BoxConstraints(maxWidth: 430),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr.txTimeHeader,
              style: TextStyle(
                color: pal.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            for (final entry in [
              ('all', tr.allTimeLabel),
              ('cycle', tr.cycleOnlyTab),
              ('today', tr.todayLabel),
              ('7d', tr.last7DaysLabel),
              ('30d', tr.last30DaysLabel),
            ])
              _pickerTile(
                pal: pal,
                title: entry.$2,
                selected: currentPreset == entry.$1,
                onTap: () {
                  onPresetSelected(entry.$1);
                  Navigator.pop(ctx);
                },
              ),
            _pickerTile(
              pal: pal,
              title: tr.customDateLabel,
              selected: currentPreset == 'custom',
              onTap: () async {
                Navigator.pop(ctx);
                final now = DateTime.now();
                final picked = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2020),
                  lastDate: now.add(const Duration(days: 365)),
                  initialDateRange: customRange ??
                      DateTimeRange(
                        start: now.subtract(const Duration(days: 7)),
                        end: now,
                      ),
                );
                if (picked != null) {
                  onCustomRangeSelected(picked);
                }
              },
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _pickerTile({
  required AppPalette pal,
  required String title,
  String? subtitle,
  required bool selected,
  required VoidCallback onTap,
}) {
  return ListTile(
    contentPadding: EdgeInsets.zero,
    dense: true,
    title: Text(
      title,
      style: TextStyle(
        fontWeight: FontWeight.w700,
        color: selected ? pal.primary : pal.textPrimary,
      ),
    ),
    subtitle: subtitle != null
        ? Text(subtitle, style: TextStyle(color: pal.textSecondary, fontSize: 11))
        : null,
    trailing: selected
        ? Icon(Icons.check_circle_rounded, color: pal.primary, size: 20)
        : null,
    onTap: onTap,
  );
}