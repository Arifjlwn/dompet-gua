import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_svg_icon.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/presentation/add_wallet_sheet.dart';

class WalletCarousel extends StatelessWidget {
  final List<WalletModel> wallets;

  const WalletCarousel({super.key, required this.wallets});

  void _openSheet(BuildContext context, [WalletModel? wallet]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AddWalletSheet(wallet: wallet),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('DOMPET & KARTU (KETUK UNTUK EDIT)',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700)),
            TextButton(
              onPressed: () => _openSheet(context),
              child: const Text('+ Tambah', style: TextStyle(color: AppColors.primary)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (wallets.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'Belum ada dompet. Ketuk + Tambah untuk membuat BCA, SeaBank, atau Flazz.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          )
        else
          SizedBox(
            height: 126,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: wallets.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final w = wallets[i];
                final isNfc = w.walletType == 'nfc_card';
                return InkWell(
                  onTap: () => _openSheet(context, w),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    width: 165,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: isNfc ? AppColors.primary : AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AppSvgIcon(
                          isNfc ? AppIcons.nfc : AppIcons.wallet,
                          size: 20,
                          color: isNfc ? AppColors.primary : AppColors.secondary,
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(w.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                            const SizedBox(height: 4),
                            Text(CurrencyFormatter.format(w.balance),
                                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 13)),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}