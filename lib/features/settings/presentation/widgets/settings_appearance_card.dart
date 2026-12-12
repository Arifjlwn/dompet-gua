import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/providers/user_prefs_provider.dart';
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

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.surfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(userPrefsProvider);
    final tr = ref.watch(appStringsProvider);

    return SettingsSectionCard(
      title: tr.secAppearance,
      icon: Icons.palette_outlined,
      children: [
        TextField(
          controller: nameController,
          textCapitalization: TextCapitalization.words,
          style: const TextStyle(color: Colors.white),
          decoration: _dec(tr.fullNameLabel),
        ),
        const SizedBox(height: 12),
        Text(
          tr.themeLabel,
          style: const TextStyle(
              color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              _themeOption(ref, 'system', tr.themeSystem, prefs.themeMode),
              _themeOption(ref, 'dark', tr.themeDark, prefs.themeMode),
              _themeOption(ref, 'light', tr.themeLight, prefs.themeMode),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: prefs.languageCode,
                isExpanded: true,
                dropdownColor: AppColors.surface,
                style: const TextStyle(color: Colors.white),
                decoration: _dec(tr.languageLabel),
                items: const [
                  DropdownMenuItem(value: 'id', child: Text('Indonesia (ID)')),
                  DropdownMenuItem(value: 'en', child: Text('English (EN)')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    ref
                        .read(userPrefsProvider.notifier)
                        .setLanguageImmediate(v);
                  }
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: prefs.currencyCode,
                isExpanded: true,
                dropdownColor: AppColors.surface,
                style: const TextStyle(color: Colors.white),
                decoration: _dec(tr.currencyLabel),
                items: const [
                  DropdownMenuItem(value: 'IDR', child: Text('IDR (Rp)')),
                  DropdownMenuItem(value: 'USD', child: Text('USD (\$)')),
                  DropdownMenuItem(value: 'SGD', child: Text('SGD (S\$)')),
                  DropdownMenuItem(value: 'MYR', child: Text('MYR (RM)')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    ref
                        .read(userPrefsProvider.notifier)
                        .setCurrencyImmediate(v);
                  }
                },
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
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                  Text(tr.ojolToggleSub,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 11)),
                ],
              ),
            ),
            Switch(
              activeThumbColor: AppColors.primary,
              value: isOjolMode,
              onChanged: onOjolChanged,
            ),
          ],
        ),
      ],
    );
  }

  Widget _themeOption(
    WidgetRef ref,
    String value,
    String label,
    String current,
  ) {
    final active = value == current;
    return Expanded(
      child: InkWell(
        onTap: () => ref.read(userPrefsProvider.notifier).setThemeMode(value),
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: active ? AppColors.background : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}