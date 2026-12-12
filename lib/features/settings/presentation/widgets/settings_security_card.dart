import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../security/presentation/pin_setup_sheet.dart';
import '../../../security/providers/pin_lock_provider.dart';
import 'settings_section_card.dart';

class SettingsSecurityCard extends ConsumerWidget {
  final void Function(String message, {bool isError}) onStatus;

  const SettingsSecurityCard({super.key, required this.onStatus});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pinState = ref.watch(pinLockProvider);
    final tr = ref.watch(appStringsProvider);

    return SettingsSectionCard(
      title: tr.secSecurity,
      icon: Icons.fingerprint_rounded,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Kunci PIN 6-Digit',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                  Text('Wajib verifikasi saat membuka DompetGua',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 11)),
                ],
              ),
            ),
            Switch(
              activeThumbColor: AppColors.primary,
              value: pinState.isPinEnabled,
              onChanged: (enable) async {
                final ok =
                    await PinSetupSheet.show(context, disableMode: !enable);
                if (ok == true) {
                  onStatus(
                    enable
                        ? 'Kunci PIN 6-Digit berhasil diaktifkan!'
                        : 'Kunci PIN 6-Digit dinonaktifkan.',
                  );
                }
              },
            ),
          ],
        ),
        if (pinState.isPinEnabled) ...[
          if (pinState.isBiometricSupported) ...[
            const Divider(color: AppColors.border, height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Sidik Jari / Pengenalan Wajah',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700)),
                      Text('Buka kunci cepat menggunakan biometrik HP',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 11)),
                    ],
                  ),
                ),
                Switch(
                  activeThumbColor: AppColors.primary,
                  value: pinState.isBiometricEnabled,
                  onChanged: (v) async {
                    final ok = await ref
                        .read(pinLockProvider.notifier)
                        .toggleBiometric(v);
                    if (!ok) {
                      onStatus(
                        'Verifikasi biometrik gagal atau dibatalkan.',
                        isError: true,
                      );
                    }
                  },
                ),
              ],
            ),
          ],
          const Divider(color: AppColors.border, height: 18),
          SettingsActionTile(
            icon: Icons.password_rounded,
            accentColor: AppColors.primary,
            title: 'Ubah PIN 6-Digit',
            subtitle: 'Ganti kombinasi PIN keamanan perangkat',
            onTap: () async {
              final ok = await PinSetupSheet.show(context);
              if (ok == true) {
                onStatus('PIN keamanan berhasil diperbarui!');
              }
            },
          ),
          const Divider(color: AppColors.border, height: 14),
          SettingsActionTile(
            icon: Icons.phonelink_lock_rounded,
            accentColor: AppColors.warning,
            title: 'Kunci Aplikasi Sekarang',
            subtitle: 'Tutup layar saldo dan minta PIN / Biometrik',
            onTap: () {
              ref.read(pinLockProvider.notifier).lockNow();
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
      ],
    );
  }
}