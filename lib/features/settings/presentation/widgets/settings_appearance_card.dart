import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/providers/user_prefs_provider.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import 'settings_section_card.dart';

class SettingsAppearanceCard extends ConsumerWidget {
  final TextEditingController nameController;
  final bool isOjolMode;
  final ValueChanged<bool> onOjolChanged;

  const SettingsAppearanceCard({
    super.key,
    required this.nameController,
    required this.isOjolMode,
    required this.onOjolChanged,
  });

  Widget _badge(AppPalette pal, String code) => Container(
        width: 32,
        height: 26,
        decoration: BoxDecoration(
          color: pal.primary.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: Text(
          code,
          style: TextStyle(
            color: pal.primary,
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final prefs = ref.watch(userPrefsProvider);
    final tr = ref.watch(appStringsProvider);

    return SettingsSectionCard(
      title: tr.secAppearance,
      icon: LucideIcons.palette,
      children: [
        TextField(
          controller: nameController,
          scrollPadding: const EdgeInsets.only(bottom: 140),
          textCapitalization: TextCapitalization.words,
          style: TextStyle(color: pal.textPrimary, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            labelText: tr.fullNameLabel,
            prefixIcon: Icon(
              LucideIcons.userCheck,
              size: 17,
              color: pal.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          tr.themeLabel,
          style: TextStyle(
            color: pal.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: pal.surfaceLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: pal.border),
          ),
          child: Row(
            children: [
              _themeOption(
                context,
                ref,
                'system',
                tr.themeSystem,
                LucideIcons.monitor,
                prefs.themeMode,
              ),
              _themeOption(
                context,
                ref,
                'dark',
                tr.themeDark,
                LucideIcons.moon,
                prefs.themeMode,
              ),
              _themeOption(
                context,
                ref,
                'light',
                tr.themeLight,
                LucideIcons.sun,
                prefs.themeMode,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppDropdownField<String>(
          label: tr.languageLabel,
          value: prefs.languageCode,
          options: [
            AppDropdownOption(
              value: 'id',
              label: 'Indonesia',
              subtitle: 'Bahasa Indonesia (ID)',
              leading: _badge(pal, 'ID'),
            ),
            AppDropdownOption(
              value: 'en',
              label: 'English',
              subtitle: 'English (EN)',
              leading: _badge(pal, 'EN'),
            ),
          ],
          onChanged: (v) {
            HapticFeedback.selectionClick();
            ref.read(userPrefsProvider.notifier).setLanguageImmediate(v);
          },
        ),
        const SizedBox(height: 10),
        AppDropdownField<String>(
          label: tr.currencyLabel,
          value: prefs.currencyCode,
          options: [
            AppDropdownOption(
              value: 'IDR',
              label: 'IDR (Rp)',
              subtitle: 'Rupiah Indonesia',
              leading: _badge(pal, 'Rp'),
            ),
            AppDropdownOption(
              value: 'USD',
              label: 'USD (\$)',
              subtitle: 'US Dollar',
              leading: _badge(pal, '\$'),
            ),
            AppDropdownOption(
              value: 'SGD',
              label: 'SGD (S\$)',
              subtitle: 'Singapore Dollar',
              leading: _badge(pal, 'S\$'),
            ),
            AppDropdownOption(
              value: 'MYR',
              label: 'MYR (RM)',
              subtitle: 'Malaysian Ringgit',
              leading: _badge(pal, 'RM'),
            ),
          ],
          onChanged: (v) {
            HapticFeedback.selectionClick();
            ref.read(userPrefsProvider.notifier).setCurrencyImmediate(v);
          },
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: pal.surfaceLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isOjolMode
                  ? pal.primary.withValues(alpha: 0.45)
                  : pal.border,
            ),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr.ojolToggleTitle,
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr.ojolToggleSub,
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    activeThumbColor: pal.primary,
                    value: isOjolMode,
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      onOjolChanged(v);
                    },
                  ),
                ],
              ),
              if (isOjolMode) ...[
                Divider(color: pal.border, height: 18),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    tr.isEn
                        ? 'INCOME & CYCLE PROFILE'
                        : 'PROFIL PENGHASILAN & SIKLUS',
                    style: TextStyle(
                      color: pal.primary,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _incomeModeChip(
                      pal: pal,
                      active: !prefs.isFullTimeOjol,
                      title: tr.isEn
                          ? 'Hybrid (Salary + Ojol)'
                          : 'Hybrid (Gaji + Ojol)',
                      subtitle: tr.isEn
                          ? 'Follows payday cycle'
                          : 'Ikut siklus tgl gajian',
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ref
                            .read(userPrefsProvider.notifier)
                            .setFullTimeOjol(false);
                      },
                    ),
                    const SizedBox(width: 8),
                    _incomeModeChip(
                      pal: pal,
                      active: prefs.isFullTimeOjol,
                      title: tr.isEn ? 'Full-Time Ojol' : 'Full Ojol Harian',
                      subtitle: tr.isEn
                          ? 'Calendar month (1–31)'
                          : 'Tanpa tgl gajian tetap',
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ref
                            .read(userPrefsProvider.notifier)
                            .setFullTimeOjol(true);
                      },
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _incomeModeChip({
    required AppPalette pal,
    required bool active,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: active
                ? pal.primary.withValues(alpha: 0.16)
                : pal.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? pal.primary : pal.border,
              width: active ? 1.3 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: active ? pal.primary : pal.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 9.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _themeOption(
    BuildContext context,
    WidgetRef ref,
    String value,
    String label,
    IconData icon,
    String current,
  ) {
    final pal = context.colors;
    final active = value == current;
    return Expanded(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          ref.read(userPrefsProvider.notifier).setThemeMode(value);
        },
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
          decoration: BoxDecoration(
            color: active ? pal.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 13,
                color: active ? const Color(0xFF090D16) : pal.textSecondary,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color:
                        active ? const Color(0xFF090D16) : pal.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}