import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/providers/user_prefs_provider.dart';
import '../../../../core/theme/card_brand_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../auto_capture/models/captured_tx_candidate.dart';
import '../../../auto_capture/providers/auto_capture_provider.dart';
import '../../../transactions/presentation/sheets/add_transaction_sheet.dart';
import '../../../wallets/models/wallet_model.dart';

class AutoCaptureBanner extends ConsumerStatefulWidget {
  final List<WalletModel> wallets;

  const AutoCaptureBanner({super.key, required this.wallets});

  @override
  ConsumerState<AutoCaptureBanner> createState() => _AutoCaptureBannerState();
}

class _AutoCaptureBannerState extends ConsumerState<AutoCaptureBanner> {
  String? _selectedWalletId;
  bool _recording = false;

  Future<void> _recordNow(CapturedTxCandidate item) async {
    setState(() => _recording = true);
    HapticFeedback.mediumImpact();
    try {
      await ref.read(autoCaptureProvider.notifier).confirmCandidate(
            item,
            overrideWalletId: _selectedWalletId,
          );
    } finally {
      if (mounted) {
        setState(() {
          _recording = false;
          _selectedWalletId = null;
        });
      }
    }
  }

  void _openEditSheet(CapturedTxCandidate item) {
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
      builder: (_) => AddTransactionSheet(
        initialCandidate: item,
        onCandidateSaved: () {
          ref.read(autoCaptureProvider.notifier).dismissCandidate(item.id);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = ref.watch(userPrefsProvider).isAdmin;
    if (!isAdmin) return const SizedBox.shrink();

    final pal = context.colors;
    final captureState = ref.watch(autoCaptureProvider);
    final designMap = ref.watch(cardDesignProvider);

    final debugItems = captureState.pendingItems
        .where((e) => e.source == 'debug_sim')
        .toList();

    if (debugItems.isEmpty) {
      return const SizedBox.shrink();
    }

    final item = debugItems.first;
    final extraCount = debugItems.length - 1;
    final nonCreditWallets =
        widget.wallets.where((w) => !w.isCredit).toList();

    final effectiveWalletId = (_selectedWalletId != null &&
            nonCreditWallets.any((w) => w.id == _selectedWalletId))
        ? _selectedWalletId
        : (item.matchedWalletId != null &&
                nonCreditWallets.any((w) => w.id == item.matchedWalletId))
            ? item.matchedWalletId
            : (nonCreditWallets.isNotEmpty ? nonCreditWallets.first.id : null);

    final targetWallet = effectiveWalletId != null
        ? nonCreditWallets.firstWhere((w) => w.id == effectiveWalletId)
        : null;

    final isIncome = item.type == 'income';
    final amtColor = isIncome ? pal.secondary : pal.danger;
    final brandCfg = CardBrandConfig.resolveWithDesign(
      walletName: targetWallet?.name ?? item.providerName,
      walletType: targetWallet?.walletType ?? 'bank',
      walletId: targetWallet?.id,
      designMap: designMap,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: pal.primary.withValues(alpha: 0.55),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: pal.primary.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: pal.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.flaskConical,
                      size: 12,
                      color: pal.primary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'SIMULASI ADMIN • ${item.providerName}',
                      style: TextStyle(
                        color: pal.primary,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
              if (extraCount > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: pal.surfaceLight,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    '+$extraCount',
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  ref
                      .read(autoCaptureProvider.notifier)
                      .dismissCandidate(item.id);
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    LucideIcons.x,
                    size: 15,
                    color: pal.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.merchantOrTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: pal.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.suggestedCategory} • ${targetWallet?.name ?? item.providerName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${isIncome ? '+' : '-'} ${CurrencyFormatter.format(item.amount)}',
                style: TextStyle(
                  color: amtColor,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          if (nonCreditWallets.length > 1) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: nonCreditWallets.map((w) {
                  final active = w.id == effectiveWalletId;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedWalletId = w.id);
                      },
                      borderRadius: BorderRadius.circular(9),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? pal.primary.withValues(alpha: 0.16)
                              : pal.surfaceLight,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: active ? pal.primary : pal.border,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (active) ...[
                              BrandLogoBadge(config: brandCfg, height: 15),
                              const SizedBox(width: 5),
                            ],
                            Text(
                              w.name,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color:
                                    active ? pal.primary : pal.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: SizedBox(
                  height: 38,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: pal.primary,
                      foregroundColor: const Color(0xFF090D16),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    onPressed: _recording || nonCreditWallets.isEmpty
                        ? null
                        : () => _recordNow(item),
                    icon: const Icon(Iconsax.tick_circle, size: 16),
                    label: Text(
                      _recording ? '...' : 'Catat Sekarang',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 38,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: pal.textPrimary,
                      side: BorderSide(color: pal.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    onPressed: () => _openEditSheet(item),
                    icon: const Icon(Iconsax.edit_2_copy, size: 14),
                    label: const Text(
                      'Ubah',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}