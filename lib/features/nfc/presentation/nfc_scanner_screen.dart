import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../models/nfc_card_models.dart';
import '../providers/nfc_provider.dart';
import 'nfc_transaction_detail_screen.dart';
import 'widgets/nfc_admin_debug_panel.dart';
import 'widgets/nfc_card_carousel_item.dart';
import 'widgets/nfc_card_history_section.dart';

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
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 64,
                      height: 64,
                      child: CircularProgressIndicator(
                        strokeWidth: 3.5,
                        color: pal.primary,
                      ),
                    ),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: pal.primary.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        LucideIcons.nfc,
                        color: pal.primary,
                        size: 22,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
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
                const SizedBox(height: 26),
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
    final isAdmin = ref.watch(userPrefsProvider.select((s) => s.isAdmin));
    final nfcState = ref.watch(nfcProvider);
    final notifier = ref.read(nfcProvider.notifier);
    final activeCard = nfcState.activeCard;
    final rp = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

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
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          if (nfcState.cards.isEmpty)
            NfcEmptyCardPlaceholder(isScanning: nfcState.isScanning)
          else ...[
            SizedBox(
              height: nfcState.isScanning ? 242 : 218,
              child: PageView.builder(
                controller: _pageController,
                itemCount: nfcState.cards.length,
                onPageChanged: notifier.selectCard,
                itemBuilder: (context, idx) {
                  final card = nfcState.cards[idx];
                  return NfcCardCarouselItem(
                    card: card,
                    isScanning: nfcState.isScanning,
                    hideBalance: nfcState.hideBalance,
                    rp: rp,
                    onToggleHide: notifier.toggleHideBalance,
                    onEditLabel: () =>
                        _showRenameDialog(context, card, notifier, tr),
                    onSyncWallet: () {
                      HapticFeedback.lightImpact();
                      notifier.syncActiveCardToWallet();
                    },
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
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Icon(LucideIcons.nfc, size: 21),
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
                  Icon(LucideIcons.info, size: 16, color: pal.primary),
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
          if (isAdmin)
            NfcAdminDebugPanel(
              debugLog: nfcState.lastDebugLog ?? activeCard?.debugLog,
              onSimulateCard: (provider) {
                notifier.simulateTap(provider);
                if (_pageController.hasClients) {
                  _pageController.animateToPage(
                    0,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                  );
                }
              },
            ),
          const SizedBox(height: 18),
          if (activeCard != null)
            NfcCardHistorySection(
              card: activeCard,
              historyTab: _historyTab,
              rp: rp,
              onTabChanged: (idx) => setState(() => _historyTab = idx),
              onTapTransaction: (tx) => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => NfcTransactionDetailScreen(
                    cardNumber: activeCard.cardNumber,
                    transactionId: tx.id,
                  ),
                ),
              ),
            ),
        ],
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
        title: Text(
          tr.cardNameTitle,
          style: TextStyle(
            color: pal.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(color: pal.textPrimary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr.cancel),
          ),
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