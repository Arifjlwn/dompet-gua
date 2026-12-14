import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../security/presentation/sheets/pin_setup_sheet.dart';
import '../../../security/providers/pin_lock_provider.dart';
import 'settings_section_card.dart';

class SettingsSecurityCard extends ConsumerWidget {
  final void Function(String message, {bool isError}) onStatus;

  const SettingsSecurityCard({super.key, required this.onStatus});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final pinState = ref.watch(pinLockProvider);
    final tr = ref.watch(appStringsProvider);

    return SettingsSectionCard(
      title: tr.secSecurity,
      icon: LucideIcons.fingerprint,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr.pinLockTitle,
                      style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                  Text(tr.pinLockSub,
                      style:
                          TextStyle(color: pal.textSecondary, fontSize: 11)),
                ],
              ),
            ),
            Switch(
              activeThumbColor: pal.primary,
              value: pinState.isPinEnabled,
              onChanged: (enable) async {
                final ok =
                    await PinSetupSheet.show(context, disableMode: !enable);
                if (ok == true) {
                  onStatus(enable ? 'PIN Active' : 'PIN Disabled');
                }
              },
            ),
          ],
        ),
        if (pinState.isPinEnabled) ...[
          if (pinState.isBiometricSupported) ...[
            Divider(color: pal.border, height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr.biometricTitle,
                          style: TextStyle(
                              color: pal.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700)),
                      Text(tr.biometricSub,
                          style: TextStyle(
                              color: pal.textSecondary, fontSize: 11)),
                    ],
                  ),
                ),
                Switch(
                  activeThumbColor: pal.primary,
                  value: pinState.isBiometricEnabled,
                  onChanged: (v) async {
                    final ok = await ref
                        .read(pinLockProvider.notifier)
                        .toggleBiometric(v);
                    if (!ok) {
                      onStatus('Biometric failed', isError: true);
                    }
                  },
                ),
              ],
            ),
          ],
          Divider(color: pal.border, height: 18),
          SettingsActionTile(
            icon: LucideIcons.keyRound,
            accentColor: pal.primary,
            title: tr.changePinTitle,
            subtitle: tr.changePinSub,
            onTap: () async {
              final ok = await PinSetupSheet.show(context);
              if (ok == true) onStatus('PIN Updated');
            },
          ),
          Divider(color: pal.border, height: 14),
          SettingsActionTile(
            icon: LucideIcons.lock,
            accentColor: pal.warning,
            title: tr.lockNowTitle,
            subtitle: tr.lockNowSub,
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