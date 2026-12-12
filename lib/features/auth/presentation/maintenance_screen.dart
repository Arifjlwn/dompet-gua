import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/dompet_gua_logo.dart';
import '../models/system_status_model.dart';
import '../providers/auth_provider.dart';

class MaintenanceScreen extends ConsumerWidget {
  final SystemStatusModel status;
  final VoidCallback? onAdminLoginTap;

  const MaintenanceScreen({
    super.key,
    required this.status,
    this.onAdminLoginTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = status.bannerTitle.trim().isNotEmpty
        ? status.bannerTitle
        : 'Pemeliharaan Sistem Sedang Berlangsung';
    final msg = status.bannerMessage.trim().isNotEmpty
        ? status.bannerMessage
        : 'Kami sedang melakukan peningkatan layanan server & keamanan. Silakan coba beberapa saat lagi.';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Align(
                  alignment: Alignment.centerLeft, child: DompetGuaLogo()),
              const Spacer(),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.engineering_rounded,
                    color: AppColors.warning, size: 36),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                msg,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.background,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => ref.invalidate(systemStatusProvider),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Cek Status Server Lagi',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
              if (onAdminLoginTap != null) ...[
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: onAdminLoginTap,
                  icon: const Icon(Icons.admin_panel_settings_outlined,
                      size: 16, color: AppColors.textSecondary),
                  label: const Text(
                    'Akses Login Admin',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}