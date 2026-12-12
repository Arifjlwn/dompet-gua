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
              child: DropdownButtonFormField<String>(
                initialValue: prefs.languageCode,
                isExpanded: true,
                dropdownColor: pal.surface,
                style: TextStyle(color: pal.textPrimary),
                decoration: InputDecoration(labelText: tr.languageLabel),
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
                dropdownColor: pal.surface,
                style: TextStyle(color: pal.textPrimary),
                decoration: InputDecoration(labelText: tr.currencyLabel),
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