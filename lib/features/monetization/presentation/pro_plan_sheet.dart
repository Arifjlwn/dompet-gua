import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../../core/widgets/smooth_motion.dart';

class ProPlanSheet extends ConsumerWidget {
  const ProPlanSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const ProPlanSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(userPrefsProvider);
    final isPro = prefs.isPro;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetDragHandle(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Paket DompetGua',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (isPro ? AppColors.primary : AppColors.warning)
                        .withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isPro ? 'STATUS: PRO AKTIF' : 'STATUS: FREE TIER',
                    style: TextStyle(
                      color: isPro ? AppColors.primary : AppColors.warning,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Rancangan paket berlangganan siap integrasi Midtrans QRIS / Virtual Account.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 16),
            _planCard(
              title: 'DompetGua Free',
              price: 'Rp 0 / selamanya',
              active: !isPro,
              features: const [
                'Maksimal 3 dompet / rekening',
                'Pencatatan mutasi harian & offline mode',
                'Maksimal 2 kontrak cicilan aktif',
              ],
            ),
            const SizedBox(height: 12),
            _planCard(
              title: 'DompetGua PRO',
              price: 'Rp 19.000 / bulan (Midtrans Ready)',
              active: isPro,
              isHighlighted: true,
              features: const [
                'Unlimited dompet, kartu NFC & limit PayLater',
                'Unlimited sub-kontrak cicilan & tagihan gabungan',
                'Mode Shift Ojol multi-akun & kalkulator setoran',
                'Cloud Sync multi-perangkat & ekspor laporan CSV',
              ],
            ),
            const SizedBox(height: 16),
            // Kontrol simulasi selama masa tester sebelum Midtrans Snap diaktifkan
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Simulasi Tier (Mode Tester)',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w800)),
                        Text('Uji tampilan Free vs Pro sebelum live Midtrans',
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 10)),
                      ],
                    ),
                  ),
                  Switch(
                    activeThumbColor: AppColors.primary,
                    value: prefs.planTier == 'pro',
                    onChanged: (v) => ref
                        .read(userPrefsProvider.notifier)
                        .setPlanTier(v ? 'pro' : 'free'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _planCard({
    required String title,
    required String price,
    required bool active,
    required List<String> features,
    bool isHighlighted = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isHighlighted
            ? AppColors.primary.withValues(alpha: 0.1)
            : AppColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: active
              ? AppColors.primary
              : (isHighlighted
                  ? AppColors.primary.withValues(alpha: 0.4)
                  : AppColors.border),
          width: active ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800)),
              Text(price,
                  style: TextStyle(
                    color: isHighlighted
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  )),
            ],
          ),
          const SizedBox(height: 10),
          ...features.map((f) => Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 15,
                      color: isHighlighted
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(f,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.white)),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}