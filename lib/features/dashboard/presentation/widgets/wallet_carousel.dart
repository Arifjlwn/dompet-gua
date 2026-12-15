import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/card_brand_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/presentation/sheets/add_wallet_sheet.dart';
import '../../../wallets/providers/wallet_provider.dart';
import 'wallet_card_item.dart';

class WalletCarousel extends ConsumerStatefulWidget {
  final List<WalletModel> wallets;
  final String? selectedCategory;
  final ValueChanged<String>? onCategoryChanged;
  final String? selectedWalletId;
  final ValueChanged<String?>? onWalletSelected;

  const WalletCarousel({
    super.key,
    required this.wallets,
    this.selectedCategory,
    this.onCategoryChanged,
    this.selectedWalletId,
    this.onWalletSelected,
  });

  @override
  ConsumerState<WalletCarousel> createState() => _WalletCarouselState();
}

class _WalletCarouselState extends ConsumerState<WalletCarousel> {
  String _localTab = 'all';
  String? _expandedWalletId;

  String get _selectedTab => widget.selectedCategory ?? _localTab;

  int _typePriority(String type) {
    switch (type) {
      case 'cash':
        return 1;
      case 'nfc_card':
        return 2;
      case 'ewallet':
        return 3;
      case 'credit':
        return 4;
      case 'bank':
        return 5;
      default:
        return 6;
    }
  }

  void _openSheet([WalletModel? wallet]) {
    HapticFeedback.lightImpact();
    final pal = context.colors;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: pal.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AddWalletSheet(existing: wallet),
    );
  }

  Future<void> _showCardActions(WalletModel w) async {
    HapticFeedback.mediumImpact();
    final pal = context.colors;
    final tr = ref.read(appStringsProvider);
    final isSelected = widget.selectedWalletId == w.id;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: pal.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(w.name,
                  style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                w.isCredit
                    ? '${CurrencyFormatter.format(w.balance)} / ${CurrencyFormatter.format(w.effectiveMaxLimit)}'
                    : CurrencyFormatter.format(w.balance),
                style: TextStyle(color: pal.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  isSelected
                      ? Iconsax.filter_remove_copy
                      : Iconsax.filter_copy,
                  color: pal.primary,
                ),
                title: Text(
                  isSelected ? tr.seeAll : '${tr.recentMutations}: ${w.name}',
                  style: TextStyle(
                      color: pal.textPrimary, fontWeight: FontWeight.w700),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onWalletSelected?.call(isSelected ? null : w.id);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Iconsax.edit_2_copy, color: pal.primary),
                title: Text(
                  w.isCredit ? tr.editLimitDue : tr.editWalletInfo,
                  style: TextStyle(
                      color: pal.textPrimary, fontWeight: FontWeight.w700),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _openSheet(w);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Iconsax.trash_copy, color: pal.danger),
                title: Text(tr.deleteWallet,
                    style: TextStyle(
                        color: pal.danger, fontWeight: FontWeight.w700)),
                onTap: () async {
                  Navigator.pop(ctx);
                  if (isSelected) widget.onWalletSelected?.call(null);
                  await ref.read(walletsProvider.notifier).deleteWallet(w.id);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final designMap = ref.watch(cardDesignProvider);

    final sortedAll = [...widget.wallets]..sort((a, b) {
        final p =
            _typePriority(a.walletType).compareTo(_typePriority(b.walletType));
        if (p != 0) return p;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    final filtered = sortedAll.where((w) {
      if (_selectedTab == 'bank_cash') {
        return w.walletType == 'bank' || w.walletType == 'cash';
      }
      if (_selectedTab == 'ewallet') return w.walletType == 'ewallet';
      if (_selectedTab == 'nfc_card') return w.walletType == 'nfc_card';
      if (_selectedTab == 'credit') return w.isCredit;
      return true;
    }).toList();

    final tabSubtotal = filtered.fold<int>(0, (sum, w) => sum + w.balance);
    final bankCashCount = sortedAll
        .where((w) => w.walletType == 'bank' || w.walletType == 'cash')
        .length;
    final ewalletCount =
        sortedAll.where((w) => w.walletType == 'ewallet').length;
    final nfcCount =
        sortedAll.where((w) => w.walletType == 'nfc_card').length;
    final creditCount = sortedAll.where((w) => w.isCredit).length;

    final deckCards = [...filtered];
    final targetFrontId = widget.selectedWalletId ?? _expandedWalletId;
    if (targetFrontId != null) {
      final idx = deckCards.indexWhere((w) => w.id == targetFrontId);
      if (idx != -1 && idx != deckCards.length - 1) {
        final picked = deckCards.removeAt(idx);
        deckCards.add(picked);
      }
    }

    const double peekOffset = 46.0;
    const double frontCardHeight = 172.0;
    final double totalStackHeight = deckCards.isEmpty
        ? 0
        : ((deckCards.length - 1) * peekOffset) + frontCardHeight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  tr.myWalletsHeader,
                  style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${filtered.length} ${tr.statAccounts}',
                  style: TextStyle(
                    color: pal.textSecondary.withValues(alpha: 0.75),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            InkWell(
              onTap: () => _openSheet(),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: pal.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Iconsax.add, size: 14, color: pal.primary),
                    const SizedBox(width: 3),
                    Text(
                      tr.addBtn.replaceFirst('+ ', ''),
                      style: TextStyle(
                        color: pal.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              _categoryTab('all', '${tr.catAll} (${sortedAll.length})'),
              const SizedBox(width: 6),
              _categoryTab('bank_cash', '${tr.catBankCash} ($bankCashCount)'),
              const SizedBox(width: 6),
              _categoryTab('ewallet', '${tr.catEwallet} ($ewalletCount)'),
              const SizedBox(width: 6),
              _categoryTab('nfc_card', '${tr.catNfc} ($nfcCount)'),
              const SizedBox(width: 6),
              _categoryTab('credit', '${tr.catCredit} ($creditCount)'),
            ],
          ),
        ),
        if (_selectedTab != 'all' && filtered.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                _selectedTab == 'credit'
                    ? '${tr.totalCreditLimitRemaining}: '
                    : '${tr.subtotalCategory}: ',
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              RollingCurrencyText(
                amount: tabSubtotal,
                duration: const Duration(milliseconds: 380),
                style: TextStyle(
                  color: pal.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (deckCards.isEmpty)
          InkWell(
            onTap: () => _openSheet(),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: pal.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: pal.border),
              ),
              child: Text(
                widget.wallets.isEmpty
                    ? tr.emptyWallets
                    : tr.emptyCategoryWallets,
                style: TextStyle(color: pal.textSecondary, fontSize: 13),
              ),
            ),
          )
        else
          SizedBox(
            height: totalStackHeight,
            width: double.infinity,
            child: Stack(
              clipBehavior: Clip.none,
              children: List.generate(deckCards.length, (i) {
                final w = deckCards[i];
                final isFront = i == deckCards.length - 1;
                final isFiltered = widget.selectedWalletId == w.id;
                final topPos = i * peekOffset;

                if (isFront) {
                  return AnimatedPositioned(
                    key: ValueKey('deck_${w.id}'),
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    top: topPos,
                    left: 0,
                    right: 0,
                    height: frontCardHeight,
                    child: WalletCardItem(
                      wallet: w,
                      width: double.infinity,
                      height: frontCardHeight,
                      isSelected: isFiltered,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.onWalletSelected?.call(isFiltered ? null : w.id);
                      },
                      onMoreTap: () => _showCardActions(w),
                    ),
                  );
                }

                final cfg = CardBrandConfig.resolveWithDesign(
                  walletName: w.name,
                  walletType: w.walletType,
                  walletId: w.id,
                  designMap: designMap,
                );

                return AnimatedPositioned(
                  key: ValueKey('deck_${w.id}'),
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  top: topPos,
                  left: 0,
                  right: 0,
                  height: 76,
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _expandedWalletId = w.id);
                      widget.onWalletSelected?.call(w.id);
                    },
                    onLongPress: () => _showCardActions(w),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: cfg.gradient,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(22),
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.24),
                          width: 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.38),
                            blurRadius: 12,
                            offset: const Offset(0, -3),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(21),
                        ),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: CardWatermarkPainter(config: cfg),
                              ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(14, 8, 14, 22),
                              child: Row(
                                children: [
                                  BrandLogoBadge(config: cfg, height: 22),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      w.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (w.walletType == 'nfc_card')
                                    Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: Icon(
                                        LucideIcons.nfc,
                                        size: 14,
                                        color:
                                            Colors.white.withValues(alpha: 0.8),
                                      ),
                                    ),
                                  if (w.isCredit && w.effectiveMaxLimit > 0)
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          CurrencyFormatter.format(w.balance),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            height: 1.1,
                                          ),
                                        ),
                                        Text(
                                          'Limit ${CurrencyFormatter.format(w.effectiveMaxLimit)}',
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.78),
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                            height: 1.15,
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    Text(
                                      CurrencyFormatter.format(w.balance),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget _categoryTab(String key, String label) {
    final pal = context.colors;
    final active = _selectedTab == key;
    return InkWell(
      onTap: () {
        if (_selectedTab == key) return;
        HapticFeedback.selectionClick();
        setState(() {
          _localTab = key;
          _expandedWalletId = null;
        });
        widget.onCategoryChanged?.call(key);
        widget.onWalletSelected?.call(null);
      },
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? pal.primary.withValues(alpha: 0.16) : pal.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? pal.primary : pal.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? pal.primary : pal.textSecondary,
          ),
        ),
      ),
    );
  }
}