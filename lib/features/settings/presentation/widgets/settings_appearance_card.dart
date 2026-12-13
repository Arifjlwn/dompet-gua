import 'package:flutter/material.dart';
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
      icon: Icons.palette_outlined,
      children: [
        TextField(
          controller: nameController,
          scrollPadding: const EdgeInsets.only(bottom: 140),
          textCapitalization: TextCapitalization.words,
          style: TextStyle(color: pal.textPrimary),
          decoration: InputDecoration(labelText: tr.fullNameLabel),
        ),
        const SizedBox(height: 12),
        Text(
          tr.themeLabel,
          style: TextStyle(
              color: pal.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: pal.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: pal.border),
          ),
          child: Row(
            children: [
              _themeOption(
                  context, ref, 'system', tr.themeSystem, prefs.themeMode),
              _themeOption(
                  context, ref, 'dark', tr.themeDark, prefs.themeMode),
              _themeOption(
                  context, ref, 'light', tr.themeLight, prefs.themeMode),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: AppDropdownField<String>(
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
                onChanged: (v) => ref
                    .read(userPrefsProvider.notifier)
                    .setLanguageImmediate(v),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppDropdownField<String>(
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
                onChanged: (v) => ref
                    .read(userPrefsProvider.notifier)
                    .setCurrencyImmediate(v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr.ojolToggleTitle,
                      style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                  Text(tr.ojolToggleSub,
                      style:
                          TextStyle(color: pal.textSecondary, fontSize: 11)),
                ],
              ),
            ),
            Switch(
              activeThumbColor: pal.primary,
              value: isOjolMode,
              onChanged: onOjolChanged,
            ),
          ],
        ),
      ],
    );
  }

  Widget _themeOption(
    BuildContext context,
    WidgetRef ref,
    String value,
    String label,
    String current,
  ) {
    final pal = context.colors;
    final active = value == current;
    return Expanded(
      child: InkWell(
        onTap: () => ref.read(userPrefsProvider.notifier).setThemeMode(value),
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? pal.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: active ? const Color(0xFF090D16) : pal.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}