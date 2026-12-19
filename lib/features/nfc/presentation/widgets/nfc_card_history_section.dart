import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../models/nfc_card_models.dart';

class NfcCardHistorySection extends ConsumerWidget {
  final NfcCardInfo card;
  final int historyTab;
  final NumberFormat rp;
  final ValueChanged<int> onTabChanged;
  final ValueChanged<NfcTransactionItem> onTapTransaction;

  const NfcCardHistorySection({
    super.key,
    required this.card,
    required this.historyTab,
    required this.rp,
    required this.onTabChanged,
    required this.onTapTransaction,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final items = historyTab == 0
        ? card.chipTransactions
        : card.savedTransactions;
    final dayFmt = DateFormat('EEE, d MMM');
    final timeFmt = DateFormat('HH:mm');
    final showLockedChipLogNotice =
        historyTab == 0 && card.isChipLogUnsupported && items.isEmpty;
    final showBetaChipNotice =
        historyTab == 0 &&
        !card.isChipLogUnsupported &&
        !card.provider.supportsChipHistory &&
        items.isEmpty;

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
              color: pal.textSecondary,
            ),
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
                  active: historyTab == 0,
                  onTap: () => onTabChanged(0),
                ),
                _tabPill(
                  pal: pal,
                  label: '${tr.savedTab} • ${card.savedTransactions.length}',
                  active: historyTab == 1,
                  onTap: () => onTabChanged(1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (showLockedChipLogNotice)
            _buildChipNotice(
              pal: pal,
              icon: Icons.lock_outline_rounded,
              accentColor: const Color(0xFF38BDF8),
              badgeText: tr.isEn ? 'Chip Log Locked' : 'Log Chip Terkunci',
              message: tr.isEn
                  ? 'This ${card.provider.displayName} chip revision does not expose internal transaction logs (status 6D 00). Balance and changes on every tap are still recorded automatically in the Saved tab.'
                  : 'Seri chip ${card.provider.displayName} ini tidak membuka riwayat transaksi internal (kode 6D 00). Tenang, saldo & perubahan tiap tap tetap tercatat otomatis di tab Tersimpan.',
            )
          else if (showBetaChipNotice)
            _buildChipNotice(
              pal: pal,
              icon: LucideIcons.info,
              accentColor: const Color(0xFFFBBF24),
              badgeText: tr.isEn ? 'In Development' : 'Tahap Pengembangan',
              message: tr.isEn
                  ? 'Balance and chip history reading for ${card.provider.displayName} is still in development (parser has not been tested with a physical card yet). Full reading is currently available for Mandiri e-Money & BCA Flazz. If the balance is read successfully, changes are still recorded automatically in the Saved tab.'
                  : 'Pembacaan saldo & riwayat chip untuk ${card.provider.displayName} masih dalam tahap pengembangan (parser belum diuji dengan kartu fisik). Saat ini pembacaan penuh tersedia untuk Mandiri e-Money & BCA Flazz. Jika saldo berhasil terbaca, perubahannya tetap tercatat otomatis di tab Tersimpan.',
            )
          else if (items.isEmpty)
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
              final loc = (tx.location ?? '').trim();
              final primaryTitle = loc.isNotEmpty ? loc : tx.title;
              final categoryPrefix = (loc.isNotEmpty && loc != tx.title)
                  ? '${tx.title} • '
                  : '';

              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onTapTransaction(tx),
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
                              color: pal.textPrimary,
                            ),
                          ),
                          Text(
                            isPositive
                                ? '${tr.topUpLabel} $absRp'
                                : '${tr.spentLabel} $absRp',
                            style: TextStyle(
                              fontSize: 11,
                              color: pal.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color:
                                  (isPositive ? pal.primary : pal.textPrimary)
                                      .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: pal.border),
                            ),
                            child: Icon(
                              isPositive
                                  ? LucideIcons.arrowDownLeft
                                  : LucideIcons.arrowUpRight,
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
                                  primaryTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: pal.textPrimary,
                                  ),
                                ),
                                Text(
                                  '$categoryPrefix${timeFmt.format(tx.timestamp)} • ${tr.endingBalanceLabel}: ${rp.format(tx.balanceAfter)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: pal.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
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

  Widget _buildChipNotice({
    required AppPalette pal,
    required IconData icon,
    required Color accentColor,
    required String badgeText,
    required String message,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: accentColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: pal.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
