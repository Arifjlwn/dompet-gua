import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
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
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final title = status.bannerTitle.trim().isNotEmpty
        ? status.bannerTitle
        : tr.maintenanceDefaultTitle;
    final msg = status.bannerMessage.trim().isNotEmpty
        ? status.bannerMessage
        : tr.maintenanceDefaultMsg;

    return Scaffold(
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
                  color: pal.warning.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.engineering_rounded,
                    color: pal.warning, size: 36),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                msg,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: pal.textSecondary,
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
                    backgroundColor: pal.primary,
                    foregroundColor: const Color(0xFF090D16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => ref.invalidate(systemStatusProvider),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(tr.retryServerBtn,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
              if (onAdminLoginTap != null) ...[
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: onAdminLoginTap,
                  icon: Icon(Icons.admin_panel_settings_outlined,
                      size: 16, color: pal.textSecondary),
                  label: Text(
                    tr.adminLoginBypassBtn,
                    style: TextStyle(
                      color: pal.textSecondary,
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