import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/providers/user_prefs_provider.dart';
import '../../../../core/widgets/smooth_motion.dart';

class ProPlanSheet extends ConsumerWidget {
  const ProPlanSheet({super.key});

  static Future<void> show(BuildContext context) {
    final pal = context.colors;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: pal.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const ProPlanSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final prefs = ref.watch(userPrefsProvider);
    if (!prefs.isAdmin) return const SizedBox.shrink();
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
                Text(
                  '${tr.planSheetTitle} (Admin)',
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (isPro ? pal.primary : pal.warning)
                        .withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isPro ? 'PRO' : 'FREE',
                    style: TextStyle(
                      color: isPro ? pal.primary : pal.warning,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _planCard(
              pal: pal,
              title: 'DompetGua Free',
              price: 'Rp 0',
              active: !isPro,
              features: const [
                '3 Wallets / Accounts',
                'Offline-First Daily Mutations',
                '2 Active Installment Contracts',
              ],
            ),
            const SizedBox(height: 12),
            _planCard(
              pal: pal,
              title: 'DompetGua PRO',
              price: 'Rp 19.000 / mo (Preview)',
              active: isPro,
              isHighlighted: true,
              features: const [
                'Unlimited Wallets, NFC Cards & PayLater',
                'Unlimited Consolidated Installments',
                'Multi-Account Ojol Shift Tracker',
                'Cloud Sync & CSV Export',
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: pal.surfaceLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: pal.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr.testerTierTitle,
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          tr.testerTierSub,
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    activeThumbColor: pal.primary,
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
    required AppPalette pal,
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
            ? pal.primary.withValues(alpha: 0.1)
            : pal.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: active
              ? pal.primary
              : (isHighlighted
                  ? pal.primary.withValues(alpha: 0.4)
                  : pal.border),
          width: active ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                price,
                style: TextStyle(
                  color: isHighlighted ? pal.primary : pal.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...features.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 15,
                    color: isHighlighted ? pal.primary : pal.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      f,
                      style: TextStyle(fontSize: 12, color: pal.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}