import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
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
      {'label': 'Makan & Minum', 'icon': Icons.restaurant_rounded},
      {'label': 'Bensin & Parkir', 'icon': Icons.local_gas_station_rounded},
      {'label': 'Tagihan & Listrik', 'icon': Icons.receipt_long_rounded},
      {'label': 'Belanja', 'icon': Icons.shopping_bag_rounded},
      {'label': 'Kopi & Jajan', 'icon': Icons.local_cafe_rounded},
      {'label': 'Servis & Oli', 'icon': Icons.build_rounded},
    ],
    'income': [
      {'label': 'Gaji Bulanan', 'icon': Icons.payments_rounded},
      {'label': 'Bonus / THR', 'icon': Icons.card_giftcard_rounded},
      {'label': 'Cashback / Bunga', 'icon': Icons.savings_rounded},
      {'label': 'Lainnya', 'icon': Icons.add_circle_outline_rounded},
    ],
    'side_income': [
      {'label': 'Tarikan Reguler', 'icon': Icons.two_wheeler_rounded},
      {'label': 'Order Food / Express', 'icon': Icons.delivery_dining_rounded},
      {'label': 'Insentif / Bonus Poin', 'icon': Icons.bolt_rounded},
      {'label': 'Tips Pelanggan', 'icon': Icons.volunteer_activism_rounded},
    ],
  };

  Future<void> _openAddDialog(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    final added = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Tambah Kategori Cepat',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: 'Nama Kategori',
            filled: true,
            fillColor: AppColors.surfaceLight,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.background,
            ),
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Simpan',
                style: TextStyle(fontWeight: FontWeight.w800)),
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
    final baseList = defaultCategories[transactionType] ?? const [];
    final customList =
        ref.watch(customPresetsProvider).categoriesFor(transactionType);

    final items = <CategoryItem>[
      ...baseList,
      ...customList
          .map((c) => {'label': c, 'icon': Icons.label_outline_rounded}),
    ];

    final hasMatch = items.any((e) => e['label'] == selectedCategory);
    if (!hasMatch && selectedCategory.isNotEmpty) {
      items.insert(0, {
        'label': selectedCategory,
        'icon': Icons.bookmark_outline_rounded,
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'KATEGORI TRANSAKSI',
          style: TextStyle(
            color: AppColors.textSecondary,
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
              final label = cat['label'] as String;
              final icon = cat['icon'] as IconData;
              final active = selectedCategory == label;
              return InkWell(
                onTap: () => onSelected(label),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.primary.withValues(alpha: 0.2)
                        : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: active ? AppColors.primary : AppColors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: 14,
                        color: active
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: active ? AppColors.primary : Colors.white,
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
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 14, color: AppColors.primary),
                    SizedBox(width: 4),
                    Text(
                      'Kategori',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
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