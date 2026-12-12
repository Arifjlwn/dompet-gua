import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/providers/custom_presets_provider.dart';

typedef CategoryItem = Map<String, dynamic>;
typedef CategoryList = List<CategoryItem>;
typedef CategoryMap = Map<String, CategoryList>;

class CategoryChipSelector extends ConsumerWidget {
  final String transactionType;
  final String selectedCategory;
  final ValueChanged<String> onSelected;

  const CategoryChipSelector({
    super.key,
    required this.transactionType,
    required this.selectedCategory,
    required this.onSelected,
  });

  static const CategoryMap defaultCategories = {
    'expense': [
      {'label': 'Makan & Minum', 'en': 'Food & Drink', 'icon': Icons.restaurant_rounded},
      {'label': 'Bensin & Parkir', 'en': 'Fuel & Parking', 'icon': Icons.local_gas_station_rounded},
      {'label': 'Tagihan & Listrik', 'en': 'Bills & Utilities', 'icon': Icons.receipt_long_rounded},
      {'label': 'Belanja', 'en': 'Shopping', 'icon': Icons.shopping_bag_rounded},
      {'label': 'Kopi & Jajan', 'en': 'Coffee & Snacks', 'icon': Icons.local_cafe_rounded},
      {'label': 'Servis & Oli', 'en': 'Service & Oil', 'icon': Icons.build_rounded},
    ],
    'income': [
      {'label': 'Gaji Bulanan', 'en': 'Monthly Salary', 'icon': Icons.payments_rounded},
      {'label': 'Bonus / THR', 'en': 'Bonus / Allowance', 'icon': Icons.card_giftcard_rounded},
      {'label': 'Cashback / Bunga', 'en': 'Cashback / Interest', 'icon': Icons.savings_rounded},
      {'label': 'Lainnya', 'en': 'Other', 'icon': Icons.add_circle_outline_rounded},
    ],
    'side_income': [
      {'label': 'Tarikan Reguler', 'en': 'Regular Trips', 'icon': Icons.two_wheeler_rounded},
      {'label': 'Order Food / Express', 'en': 'Food / Express', 'icon': Icons.delivery_dining_rounded},
      {'label': 'Insentif / Bonus Poin', 'en': 'Incentive / Bonus', 'icon': Icons.bolt_rounded},
      {'label': 'Tips Pelanggan', 'en': 'Customer Tips', 'icon': Icons.volunteer_activism_rounded},
    ],
  };

  Future<void> _openAddDialog(BuildContext context, WidgetRef ref) async {
    final pal = context.colors;
    final tr = ref.read(appStringsProvider);
    final ctrl = TextEditingController();
    final added = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          tr.addBtn,
          style: TextStyle(
              color: pal.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          style: TextStyle(color: pal.textPrimary),
          decoration: InputDecoration(labelText: tr.quickCatHeader),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: pal.primary,
              foregroundColor: const Color(0xFF090D16),
            ),
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(tr.save,
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (added != null && added.isNotEmpty) {
      await ref
          .read(customPresetsProvider.notifier)
          .addCategory(transactionType, added);
      onSelected(added);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final baseList = defaultCategories[transactionType] ?? const [];
    final customList =
        ref.watch(customPresetsProvider).categoriesFor(transactionType);

    final items = <CategoryItem>[
      ...baseList,
      ...customList
          .map((c) => {'label': c, 'en': c, 'icon': Icons.label_outline_rounded}),
    ];

    final hasMatch = items.any((e) => e['label'] == selectedCategory);
    if (!hasMatch && selectedCategory.isNotEmpty) {
      items.insert(0, {
        'label': selectedCategory,
        'en': selectedCategory,
        'icon': Icons.bookmark_outline_rounded,
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr.quickCatHeader,
          style: TextStyle(
            color: pal.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...items.map((cat) {
              final rawKey = cat['label'] as String;
              final displayLabel =
                  tr.isEn ? ((cat['en'] as String?) ?? rawKey) : rawKey;
              final icon = cat['icon'] as IconData;
              final active = selectedCategory == rawKey;
              return InkWell(
                onTap: () => onSelected(rawKey),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: active
                        ? pal.primary.withValues(alpha: 0.18)
                        : pal.surfaceLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: active ? pal.primary : pal.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: 14,
                        color: active ? pal.primary : pal.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          displayLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: active ? pal.primary : pal.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
            InkWell(
              onTap: () => _openAddDialog(context, ref),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: pal.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: pal.primary),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 14, color: pal.primary),
                    const SizedBox(width: 4),
                    Text(
                      tr.addBtn.replaceAll('+ ', ''),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: pal.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}