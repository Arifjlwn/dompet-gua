import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../models/nfc_card_models.dart';

class NfcEmptyCardPlaceholder extends ConsumerWidget {
  final bool isScanning;

  const NfcEmptyCardPlaceholder({super.key, required this.isScanning});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);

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
            child: Icon(LucideIcons.nfc, color: pal.primary, size: 26),
          ),
          const SizedBox(height: 14),
          Text(
            tr.noCardScannedTitle,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: pal.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr.noCardScannedSub,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: pal.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class NfcCardCarouselItem extends ConsumerWidget {
  final NfcCardInfo card;
  final bool isScanning;
  final bool hideBalance;
  final NumberFormat rp;
  final VoidCallback onToggleHide;
  final VoidCallback onEditLabel;

  const NfcCardCarouselItem({
    super.key,
    required this.card,
    required this.isScanning,
    required this.hideBalance,
    required this.rp,
    required this.onToggleHide,
    required this.onEditLabel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(appStringsProvider);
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
                child: const Icon(
                  LucideIcons.nfc,
                  color: Color(0xFF090D16),
                  size: 20,
                ),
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
                          const Icon(
                            Iconsax.edit_2_copy,
                            size: 13,
                            color: AppColors.textSecondary,
                          ),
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
                  hideBalance ? Iconsax.eye_slash : Iconsax.eye,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              const Icon(
                Iconsax.clock,
                size: 13,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${tr.lastScannedLabel}: ${dateFmt.format(card.lastScannedAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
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