import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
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
  int _historyTab = 0; // 0 = Dari kartu (chip), 1 = Tersimpan (Smart Diff)
  bool _isScanSheetOpen = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openScanningSheet(NfcNotifier notifier) {
    if (_isScanSheetOpen || !mounted) return;
    _isScanSheetOpen = true;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF06090F),
      barrierColor: Colors.black.withValues(alpha: 0.72),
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
                const SizedBox(
                  width: 52,
                  height: 52,
                  child: CircularProgressIndicator(
                    strokeWidth: 4.5,
                    color: Color(0xFF60A5FA),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Siap memindai',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Tempelkan kartu ke belakang ponsel.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 28),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'Batal',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF60A5FA),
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
    final nfcState = ref.watch(nfcProvider);
    final notifier = ref.read(nfcProvider.notifier);
    final activeCard = nfcState.activeCard;
    final rp = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    ref.listen<NfcState>(nfcProvider, (prev, next) {
      // 1. Sesi NFC hardware baru dimulai -> getar ringan & buka bottom sheet "Siap memindai"
      if (next.isScanning && prev?.isScanning != true) {
        HapticFeedback.lightImpact();
        _openScanningSheet(notifier);
      }

      // 2. Sesi NFC selesai (berhasil baca kartu atau error) -> tutup bottom sheet
      if (!next.isScanning && prev?.isScanning == true) {
        _closeScanningSheet();
        if (next.activeCard != null &&
            (prev?.activeCard?.lastScannedAt != next.activeCard?.lastScannedAt)) {
          // Getaran hardware kuat saat kartu berhasil dibaca!
          HapticFeedback.heavyImpact();
        } else if (next.feedbackMessage != null) {
          HapticFeedback.vibrate();
        }
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Cek Saldo NFC',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          if (activeCard?.debugLog != null)
            IconButton(
              tooltip: 'Salin Diagnostik Chip',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: activeCard!.debugLog!));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Diagnostik chip disalin ke clipboard!'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              icon: const Icon(Icons.bug_report_outlined, color: AppColors.primary),
            ),
          PopupMenuButton<EWalletCardProvider>(
            tooltip: 'Simulasi Tap Kartu',
            icon: const Icon(Icons.add_card_rounded, color: AppColors.textSecondary),
            color: AppColors.surface,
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
                child: Text('Simulasi Tap Mandiri e-Money'),
              ),
              PopupMenuItem(
                value: EWalletCardProvider.bcaFlazz,
                child: Text('Simulasi Tap BCA Flazz'),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // 1. MULTI-CARD CAROUSEL
          if (nfcState.cards.isEmpty)
            _buildEmptyCardPlaceholder(nfcState.isScanning)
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
                    context: context,
                    card: card,
                    isScanning: nfcState.isScanning,
                    hideBalance: nfcState.hideBalance,
                    rp: rp,
                    onToggleHide: notifier.toggleHideBalance,
                    onEditLabel: () => _showRenameDialog(context, card, notifier),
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
                      color: selected ? AppColors.primary : AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ],
          ],

          const SizedBox(height: 16),

          // 2. TOMBOL PINDAI KARTU (PILL BUTTON)
          SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: notifier.toggleScan,
              style: ElevatedButton.styleFrom(
                backgroundColor: nfcState.isScanning
                    ? const Color(0xFF1E293B)
                    : Colors.white,
                foregroundColor: nfcState.isScanning
                    ? AppColors.textSecondary
                    : const Color(0xFF090D16),
                shape: const StadiumBorder(),
                elevation: 0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (nfcState.isScanning)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.textSecondary,
                      ),
                    )
                  else
                    const SizedBox(width: 22),
                  Text(
                    nfcState.isScanning ? 'Memindai...' : 'Pindai kartu',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: nfcState.isScanning
                          ? AppColors.textSecondary
                          : const Color(0xFF090D16),
                    ),
                  ),
                  Icon(
                    Icons.contactless_rounded,
                    color: nfcState.isScanning
                        ? AppColors.textSecondary
                        : const Color(0xFF090D16),
                    size: 22,
                  ),
                ],
              ),
            ),
          ),

          if (nfcState.feedbackMessage != null && !nfcState.isScanning) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      nfcState.feedbackMessage!,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 18),

          // 3. RIWAYAT TRANSAKSI (DARI KARTU VS TERSIMPAN)
          if (activeCard != null) _buildHistorySection(activeCard, rp),
        ],
      ),
    );
  }

  Widget _buildEmptyCardPlaceholder(bool isScanning) {
    return Container(
      height: 218,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isScanning ? AppColors.primary : AppColors.border,
          width: isScanning ? 1.5 : 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.contactless_rounded, color: AppColors.primary, size: 28),
          ),
          const SizedBox(height: 14),
          const Text(
            'Belum Ada Kartu Dipindai',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tekan "Pindai kartu" lalu tempelkan Mandiri e-Money, Flazz, TapCash, Brizzi, atau KMT ke belakang HP.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildCardTile({
    required BuildContext context,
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
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isScanning ? accent.withValues(alpha: 0.6) : AppColors.border,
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
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.contactless_rounded, color: Color(0xFF090D16), size: 22),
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
                          const Icon(Icons.edit_rounded, size: 13, color: AppColors.textSecondary),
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
          const Text(
            'SALDO',
            style: TextStyle(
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
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: -0.6,
                ),
              ),
              IconButton(
                onPressed: onToggleHide,
                icon: Icon(
                  hideBalance ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.access_time_rounded, size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Terakhir dipindai ${dateFmt.format(card.lastScannedAt)}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (isScanning) ...[
                      const SizedBox(height: 6),
                      const Row(
                        children: [
                          Icon(Icons.info_outline_rounded, size: 14, color: AppColors.textSecondary),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Tempelkan kartu ke belakang ponsel.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (card.provider.maxChipRecords > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Chip: maks. ${card.provider.maxChipRecords}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection(NfcCardInfo card, NumberFormat rp) {
    final items = _historyTab == 0 ? card.chipTransactions : card.savedTransactions;
    final dayFmt = DateFormat('EEE, d MMM');
    final timeFmt = DateFormat('HH:mm');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Riwayat transaksi',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                _tabPill(
                  label: 'Dari kartu • ${card.chipTransactions.length}',
                  active: _historyTab == 0,
                  onTap: () => setState(() => _historyTab = 0),
                ),
                _tabPill(
                  label: 'Tersimpan • ${card.savedTransactions.length}',
                  active: _historyTab == 1,
                  onTap: () => setState(() => _historyTab = 1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '${items.length} transaksi',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Column(
                  children: [
                    Text(
                      _historyTab == 0
                          ? (card.provider.maxChipRecords > 0
                              ? 'Log chip belum terbaca untuk revisi kartu ini.\nSalin diagnostik di bawah untuk kalibrasi parser.'
                              : 'Chip kartu ini tidak menyediakan log transaksi mentah.\nGunakan tab Tersimpan untuk pantau selisih saldo otomatis.')
                          : 'Belum ada riwayat tersimpan. Pindai ulang kartu setelah bertransaksi.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    if (_historyTab == 0 && card.debugLog != null) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: card.debugLog!));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Diagnostik chip disalin ke clipboard!'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 14),
                        label: const Text('Salin Diagnostik Chip', style: TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ],
                  ],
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
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            dayFmt.format(tx.timestamp),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            isPositive ? 'Top up $absRp' : 'Terpakai $absRp',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Icon(
                              isPositive
                                  ? Icons.south_west_rounded
                                  : Icons.north_east_rounded,
                              size: 16,
                              color: isPositive ? AppColors.primary : Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tx.title,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  timeFmt.format(tx.timestamp),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  'Saldo akhir: ${rp.format(tx.balanceAfter)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Icon(
                                      tx.fromChip
                                          ? Icons.memory_rounded
                                          : Icons.cloud_done_outlined,
                                      size: 12,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      tx.fromChip
                                          ? 'Di chip kartu'
                                          : 'Tersimpan otomatis',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                if (tx.location != null)
                                  Text(
                                    'Lokasi: ${tx.location}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                isPositive ? '+$absRp' : '-$absRp',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: isPositive ? AppColors.primary : Colors.white,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            ],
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
            color: active ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? Colors.white : AppColors.textSecondary,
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
  ) async {
    final controller = TextEditingController(text: card.titleLabel);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Nama Kartu', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Contoh: e-Money Utama / Flazz Kantor'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (result != null && result.trim().isNotEmpty) {
      notifier.renameCard(card.cardNumber, result.trim());
    }
  }
}