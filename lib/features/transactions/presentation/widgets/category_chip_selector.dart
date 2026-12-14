import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/providers/custom_presets_provider.dart';
import '../../../../core/utils/tx_category_helper.dart';

typedef CategoryItem = Map<String, dynamic>;
typedef CategoryList = List<CategoryItem>;
typedef CategoryMap = Map<String, CategoryList>;

class CategoryChipSelector extends ConsumerStatefulWidget {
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
      {'label': 'Makan & Minum', 'en': 'Food & Drink', 'icon': LucideIcons.utensils},
      {'label': 'Bensin & Parkir', 'en': 'Fuel & Parking', 'icon': LucideIcons.fuel},
      {'label': 'Tagihan & Listrik', 'en': 'Bills & Utilities', 'icon': LucideIcons.receipt},
      {'label': 'Belanja', 'en': 'Shopping', 'icon': LucideIcons.shoppingBag},
      {'label': 'Kopi & Jajan', 'en': 'Coffee & Snacks', 'icon': Icons.local_cafe_rounded},
      {'label': 'Servis & Oli', 'en': 'Service & Oil', 'icon': Icons.build_rounded},
    ],
    'income': [
      {'label': 'Gaji Bulanan', 'en': 'Monthly Salary', 'icon': Iconsax.money_4},
      {'label': 'Bonus / THR', 'en': 'Bonus / Allowance', 'icon': LucideIcons.gift},
      {'label': 'Cashback / Bunga', 'en': 'Cashback / Interest', 'icon': Icons.savings_rounded},
      {'label': 'Lainnya', 'en': 'Other', 'icon': Icons.label_outline_rounded},
    ],
    'side_income': [
      {'label': 'Tarikan Reguler', 'en': 'Regular Trips', 'icon': LucideIcons.bike},
      {'label': 'Order Food / Express', 'en': 'Food / Express', 'icon': Icons.delivery_dining_rounded},
      {'label': 'Insentif / Bonus Poin', 'en': 'Incentive / Bonus', 'icon': LucideIcons.zap},
      {'label': 'Tips Pelanggan', 'en': 'Customer Tips', 'icon': Icons.volunteer_activism_rounded},
    ],
  };

  @override
  ConsumerState<CategoryChipSelector> createState() =>
      _CategoryChipSelectorState();
}

class _CategoryChipSelectorState extends ConsumerState<CategoryChipSelector> {
  bool _manageMode = false;

  Future<void> _openAddDialog() async {
    final pal = context.colors;
    final tr = ref.read(appStringsProvider);
    final ctrl = TextEditingController();
    String selectedIconKey = CategoryIconCatalog.options.first.key;

    final result = await showDialog<({String name, String iconKey})>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: pal.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(
            tr.isEn ? 'New Category' : 'Kategori Baru',
            style: TextStyle(
              color: pal.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: SizedBox(
            width: 340,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: InputDecoration(
                      labelText: tr.isEn ? 'Category Name' : 'Nama Kategori',
                      hintText: tr.isEn ? 'e.g. Gym, Skincare' : 'Contoh: Gym, Skincare',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    tr.isEn ? 'CHOOSE ICON' : 'PILIH IKON',
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: CategoryIconCatalog.options.map((opt) {
                      final active = selectedIconKey == opt.key;
                      return InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setDlgState(() => selectedIconKey = opt.key);
                        },
                        borderRadius: BorderRadius.circular(11),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: active
                                ? pal.primary.withValues(alpha: 0.20)
                                : pal.surfaceLight,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: active ? pal.primary : pal.border,
                              width: active ? 1.5 : 1.0,
                            ),
                          ),
                          child: Icon(
                            opt.icon,
                            size: 18,
                            color: active ? pal.primary : pal.textSecondary,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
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
              onPressed: () {
                final clean = ctrl.text.trim();
                if (clean.isEmpty) return;
                Navigator.pop(ctx, (name: clean, iconKey: selectedIconKey));
              },
              child: Text(
                tr.save,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();

    if (result != null && result.name.isNotEmpty) {
      await ref.read(customPresetsProvider.notifier).addCategory(
            widget.transactionType,
            result.name,
            iconKey: result.iconKey,
          );
      widget.onSelected(result.name);
    }
  }

  Future<void> _deleteCategory({
    required String label,
    required bool isDefault,
    required List<CategoryItem> currentItems,
  }) async {
    HapticFeedback.lightImpact();
    await ref.read(customPresetsProvider.notifier).removeCategory(
          widget.transactionType,
          label,
          isDefault: isDefault,
        );
    if (widget.selectedCategory == label) {
      final remaining =
          currentItems.where((e) => e['label'] != label).toList();
      widget.onSelected(
        remaining.isNotEmpty ? (remaining.first['label'] as String) : '',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final presets = ref.watch(customPresetsProvider);

    final baseList =
        CategoryChipSelector.defaultCategories[widget.transactionType] ??
            const [];
    final customList = presets.categoriesFor(widget.transactionType);
    final hasHidden = presets.hasHiddenIn(widget.transactionType);

    final items = <CategoryItem>[
      for (final b in baseList)
        if (!presets.isHidden(widget.transactionType, b['label'] as String))
          {
            ...b,
            'isDefault': true,
          },
      for (final c in customList)
        {
          'label': c,
          'en': c,
          'icon': CategoryIconCatalog.byKey(
                presets.iconKeyFor(widget.transactionType, c),
              ) ??
              Icons.label_outline_rounded,
          'isDefault': false,
        },
    ];

    if (widget.selectedCategory.isNotEmpty &&
        !items.any((e) => e['label'] == widget.selectedCategory) &&
        !presets.isHidden(widget.transactionType, widget.selectedCategory)) {
      items.insert(0, {
        'label': widget.selectedCategory,
        'en': widget.selectedCategory,
        'icon': Icons.bookmark_outline_rounded,
        'isDefault': false,
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasHidden)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ref
                            .read(customPresetsProvider.notifier)
                            .restoreDefaultCategories(widget.transactionType);
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: pal.secondary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tr.isEn ? 'Restore' : 'Reset Bawaan',
                          style: TextStyle(
                            color: pal.secondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (items.isNotEmpty)
                  InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _manageMode = !_manageMode);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _manageMode
                            ? pal.danger.withValues(alpha: 0.16)
                            : pal.surfaceLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _manageMode ? pal.danger : pal.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _manageMode ? LucideIcons.check : Iconsax.trash_copy,
                            size: 11,
                            color:
                                _manageMode ? pal.danger : pal.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _manageMode
                                ? (tr.isEn ? 'Done' : 'Selesai')
                                : (tr.isEn ? 'Delete' : 'Hapus'),
                            style: TextStyle(
                              color:
                                  _manageMode ? pal.danger : pal.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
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
              final isDefault = cat['isDefault'] == true;
              final active =
                  !_manageMode && widget.selectedCategory == rawKey;

              return InkWell(
                onTap: () {
                  if (_manageMode) {
                    _deleteCategory(
                      label: rawKey,
                      isDefault: isDefault,
                      currentItems: items,
                    );
                  } else {
                    widget.onSelected(rawKey);
                  }
                },
                onLongPress: () => _deleteCategory(
                  label: rawKey,
                  isDefault: isDefault,
                  currentItems: items,
                ),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: _manageMode
                        ? pal.danger.withValues(alpha: 0.10)
                        : (active
                            ? pal.primary.withValues(alpha: 0.18)
                            : pal.surfaceLight),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _manageMode
                          ? pal.danger.withValues(alpha: 0.55)
                          : (active ? pal.primary : pal.border),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: 14,
                        color: _manageMode
                            ? pal.danger
                            : (active ? pal.primary : pal.textSecondary),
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
                      if (_manageMode) ...[
                        const SizedBox(width: 5),
                        Icon(
                          LucideIcons.x,
                          size: 12,
                          color: pal.danger,
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
            InkWell(
              onTap: _openAddDialog,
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
                    Icon(Iconsax.add, size: 14, color: pal.primary),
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