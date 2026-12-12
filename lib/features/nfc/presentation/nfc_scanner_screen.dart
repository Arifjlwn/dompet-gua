import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../models/nfc_card_models.dart';
import '../providers/nfc_provider.dart';
import 'nfc_transaction_detail_screen.dart';

class NfcScannerScreen extends ConsumerStatefulWidget {
  const NfcScannerScreen({super.key});

  @override
  ConsumerState<NfcScannerScreen> createState() => _NfcScannerScreenState();
}

class _NfcScannerScreenState extends ConsumerState<NfcScannerScreen> {
  final PageController _pageController = PageController();
  int _historyTab = 0;
  bool _isScanSheetOpen = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openScanningSheet(NfcNotifier notifier, AppStrings tr) {
    if (_isScanSheetOpen || !mounted) return;
    _isScanSheetOpen = true;
    final pal = context.colors;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: pal.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: CircularProgressIndicator(
                    strokeWidth: 4.5,
                    color: pal.primary,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  tr.readyToScanTitle,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: pal.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr.tapCardInstruction,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: pal.textSecondary),
                ),
                const SizedBox(height: 28),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    tr.cancel,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: pal.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(() {
      _isScanSheetOpen = false;
      if (mounted && ref.read(nfcProvider).isScanning) {
        notifier.toggleScan();
      }
    });
  }

  void _closeScanningSheet() {
    if (_isScanSheetOpen && mounted) {
      Navigator.of(context, rootNavigator: false).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final nfcState = ref.watch(nfcProvider);
    final notifier = ref.read(nfcProvider.notifier);
    final activeCard = nfcState.activeCard;
    final rp = NumberFormat.currency(
        locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    ref.listen<NfcState>(nfcProvider, (prev, next) {
      if (next.isScanning && prev?.isScanning != true) {
        HapticFeedback.lightImpact();
        _openScanningSheet(notifier, tr);
      }

      if (!next.isScanning && prev?.isScanning == true) {
        _closeScanningSheet();
        if (next.activeCard != null &&
            (prev?.activeCard?.lastScannedAt !=
                next.activeCard?.lastScannedAt)) {
          HapticFeedback.heavyImpact();
        } else if (next.feedbackMessage != null) {
          HapticFeedback.vibrate();
        }
      }
    });

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Text(
          tr.nfcTitle,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          if (activeCard?.debugLog != null)
            IconButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: activeCard!.debugLog!));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(tr.copiedToClipboard),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              icon: Icon(Icons.bug_report_outlined, color: pal.primary),
            ),
          PopupMenuButton<EWalletCardProvider>(
            icon: Icon(Icons.add_card_rounded, color: pal.textSecondary),
            color: pal.surface,
            onSelected: (provider) {
              HapticFeedback.mediumImpact();
              notifier.simulateTap(provider);
              if (_pageController.hasClients) {
                _pageController.animateToPage(
                  0,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: EWalletCardProvider.mandiriEmoney,
                child: Text('Simulasi Mandiri e-Money'),
              ),
              PopupMenuItem(
                value: EWalletCardProvider.bcaFlazz,
                child: Text('Simulasi BCA Flazz'),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (nfcState.cards.isEmpty)
            _buildEmptyCardPlaceholder(pal, tr, nfcState.isScanning)
          else ...[
            SizedBox(
              height: nfcState.isScanning ? 242 : 218,
              child: PageView.builder(
                controller: _pageController,
                itemCount: nfcState.cards.length,
                onPageChanged: notifier.selectCard,
                itemBuilder: (context, idx) {
                  final card = nfcState.cards[idx];
                  return _buildCardTile(
                    pal: pal,
                    tr: tr,
                    card: card,
                    isScanning: nfcState.isScanning,
                    hideBalance: nfcState.hideBalance,
                    rp: rp,
                    onToggleHide: notifier.toggleHideBalance,
                    onEditLabel: () =>
                        _showRenameDialog(context, card, notifier, tr),
                  );
                },
              ),
            ),
            if (nfcState.cards.length > 1) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(nfcState.cards.length, (i) {
                  final selected = i == nfcState.selectedIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: selected ? 20 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: selected ? pal.primary : pal.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ],
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: notifier.toggleScan,
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    nfcState.isScanning ? pal.surfaceLight : pal.primary,
                foregroundColor: nfcState.isScanning
                    ? pal.textSecondary
                    : const Color(0xFF090D16),
                shape: const StadiumBorder(),
                elevation: 0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (nfcState.isScanning)
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: pal.textSecondary,
                      ),
                    )
                  else
                    const SizedBox(width: 22),
                  Text(
                    nfcState.isScanning ? tr.scanningBtn : tr.scanCardBtn,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const Icon(Icons.contactless_rounded, size: 22),
                ],
              ),
            ),
          ),
          if (nfcState.feedbackMessage != null && !nfcState.isScanning) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: pal.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: pal.border),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 16, color: pal.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      nfcState.feedbackMessage!,
                      style: TextStyle(fontSize: 12, color: pal.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          if (activeCard != null) _buildHistorySection(pal, tr, activeCard, rp),
        ],
      ),
    );
  }

  Widget _buildEmptyCardPlaceholder(
      AppPalette pal, AppStrings tr, bool isScanning) {
    return Container(
      height: 218,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isScanning ? pal.primary : pal.border,
          width: isScanning ? 1.5 : 1,
        ),
        boxShadow: pal.cardShadow,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: pal.primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.contactless_rounded, color: pal.primary, size: 28),
          ),
          const SizedBox(height: 14),
          Text(
            tr.noCardScannedTitle,
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: pal.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            tr.noCardScannedSub,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 12, color: pal.textSecondary, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildCardTile({
    required AppPalette pal,
    required AppStrings tr,
    required NfcCardInfo card,
    required bool isScanning,
    required bool hideBalance,
    required NumberFormat rp,
    required VoidCallback onToggleHide,
    required VoidCallback onEditLabel,
  }) {
    final accent = card.provider.accentColor;
    final dateFmt = DateFormat('EEE, d MMM yyyy, HH:mm');

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF132238), Color(0xFF0E1726)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isScanning ? accent : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                child: const Icon(Icons.contactless_rounded,
                    color: Color(0xFF090D16), size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    InkWell(
                      onTap: onEditLabel,
                      borderRadius: BorderRadius.circular(6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              card.titleLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Icon(Icons.edit_rounded,
                              size: 13, color: AppColors.textSecondary),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      card.cardNumber.replaceAll(' ', ''),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            tr.balanceHeader,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                hideBalance ? 'Rp ••••••' : rp.format(card.balance),
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: -0.6,
                ),
              ),
              IconButton(
                onPressed: onToggleHide,
                icon: Icon(
                  hideBalance
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              const Icon(Icons.access_time_rounded,
                  size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${tr.lastScannedLabel}: ${dateFmt.format(card.lastScannedAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection(
      AppPalette pal, AppStrings tr, NfcCardInfo card, NumberFormat rp) {
    final items =
        _historyTab == 0 ? card.chipTransactions : card.savedTransactions;
    final dayFmt = DateFormat('EEE, d MMM');
    final timeFmt = DateFormat('HH:mm');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: pal.border),
        boxShadow: pal.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr.recentMutations,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: pal.textSecondary),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: pal.surfaceLight,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: pal.border),
            ),
            child: Row(
              children: [
                _tabPill(
                  pal: pal,
                  label: '${tr.fromCardTab} • ${card.chipTransactions.length}',
                  active: _historyTab == 0,
                  onTap: () => setState(() => _historyTab = 0),
                ),
                _tabPill(
                  pal: pal,
                  label: '${tr.savedTab} • ${card.savedTransactions.length}',
                  active: _historyTab == 1,
                  onTap: () => setState(() => _historyTab = 1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  tr.emptyMutationsPeriod,
                  style: TextStyle(fontSize: 12, color: pal.textSecondary),
                ),
              ),
            )
          else
            ...items.map((tx) {
              final isPositive = tx.isTopUp;
              final absRp = rp.format(tx.amount.abs());
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NfcTransactionDetailScreen(
                      cardNumber: card.cardNumber,
                      transactionId: tx.id,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            dayFmt.format(tx.timestamp),
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: pal.textPrimary),
                          ),
                          Text(
                            isPositive
                                ? '${tr.topUpLabel} $absRp'
                                : '${tr.spentLabel} $absRp',
                            style: TextStyle(
                                fontSize: 11, color: pal.textSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: pal.surfaceLight,
                              shape: BoxShape.circle,
                              border: Border.all(color: pal.border),
                            ),
                            child: Icon(
                              isPositive
                                  ? Icons.south_west_rounded
                                  : Icons.north_east_rounded,
                              size: 16,
                              color: isPositive ? pal.primary : pal.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tx.title,
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: pal.textPrimary),
                                ),
                                Text(
                                  '${timeFmt.format(tx.timestamp)} • ${tr.endingBalanceLabel}: ${rp.format(tx.balanceAfter)}',
                                  style: TextStyle(
                                      fontSize: 11, color: pal.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            isPositive ? '+$absRp' : '-$absRp',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: isPositive ? pal.primary : pal.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _tabPill({
    required AppPalette pal,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? pal.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active ? const Color(0xFF090D16) : pal.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showRenameDialog(
    BuildContext context,
    NfcCardInfo card,
    NfcNotifier notifier,
    AppStrings tr,
  ) async {
    final pal = context.colors;
    final controller = TextEditingController(text: card.titleLabel);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text(tr.cardNameTitle,
            style: TextStyle(
                color: pal.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(color: pal.textPrimary),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: Text(tr.save),
          ),
        ],
      ),
    );
    if (result != null && result.trim().isNotEmpty) {
      notifier.renameCard(card.cardNumber, result.trim());
    }
  }
}