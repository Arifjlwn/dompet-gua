import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../../core/widgets/dompet_gua_logo.dart';
import '../providers/auth_provider.dart';

class OnboardingSetupScreen extends ConsumerStatefulWidget {
  const OnboardingSetupScreen({super.key});

  @override
  ConsumerState<OnboardingSetupScreen> createState() =>
      _OnboardingSetupScreenState();
}

class _OnboardingSetupScreenState extends ConsumerState<OnboardingSetupScreen> {
  final _nameCtrl = TextEditingController();
  bool _isOjol = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authRepositoryProvider).currentUser;
    final googleName =
        (user?.userMetadata?['full_name'] as String?)?.trim() ?? '';
    if (googleName.isNotEmpty) {
      _nameCtrl.text = googleName;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _cancelSetup() async {
    if (_saving) return;
    HapticFeedback.lightImpact();
    setState(() => _saving = true);
    try {
      await ref.read(authRepositoryProvider).signOut();
    } catch (_) {}
    await ref.read(userPrefsProvider.notifier).resetOnSignOut();
  }

  Future<void> _finishSetup() async {
    final prefs = ref.read(userPrefsProvider);
    final name = _nameCtrl.text.trim().isEmpty
        ? 'Pengguna DompetGua'
        : _nameCtrl.text.trim();
    setState(() => _saving = true);
    await ref.read(userPrefsProvider.notifier).completeSetup(
          fullName: name,
          isOjol: _isOjol,
          languageCode: prefs.languageCode,
          currencyCode: prefs.currencyCode,
          themeMode: prefs.themeMode,
        );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final prefs = ref.watch(userPrefsProvider);
    final tr = ref.watch(appStringsProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _cancelSetup();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    InkWell(
                      onTap: _saving ? null : _cancelSetup,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: pal.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: pal.border),
                        ),
                        child: Icon(
                          Iconsax.arrow_left_2_copy,
                          size: 18,
                          color: pal.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const DompetGuaLogo(),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: pal.surfaceLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: pal.border),
                      ),
                      child: Text(
                        prefs.isGuestMode ? tr.badgeLocal : 'CLOUD SYNC',
                        style: TextStyle(
                          color: pal.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  tr.setupTitle,
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tr.setupSubtitle,
                  style: TextStyle(color: pal.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700),
                  decoration: InputDecoration(
                    labelText: tr.fullNameLabel,
                    hintText: 'Arif Juliawan',
                    prefixIcon: Icon(Icons.person_outline_rounded,
                        color: pal.primary),
                  ),
                ),
                const SizedBox(height: 14),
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
                          DropdownMenuItem(
                              value: 'id', child: Text('Indonesia (ID)')),
                          DropdownMenuItem(
                              value: 'en', child: Text('English (EN)')),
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
                          DropdownMenuItem(
                              value: 'IDR', child: Text('IDR (Rp)')),
                          DropdownMenuItem(
                              value: 'USD', child: Text('USD (\$)')),
                          DropdownMenuItem(
                              value: 'SGD', child: Text('SGD (S\$)')),
                          DropdownMenuItem(
                              value: 'MYR', child: Text('MYR (RM)')),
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
                const SizedBox(height: 14),
                Text(
                  tr.themeLabel.toUpperCase(),
                  style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                  ),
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
                      _themePill(pal, 'system', tr.themeSystem, prefs.themeMode),
                      _themePill(pal, 'dark', tr.themeDark, prefs.themeMode),
                      _themePill(pal, 'light', tr.themeLight, prefs.themeMode),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  tr.userProfileHeader,
                  style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 10),
                _roleOptionCard(
                  pal: pal,
                  selected: _isOjol,
                  icon: Icons.two_wheeler_rounded,
                  title: tr.ojolRoleTitle,
                  subtitle: tr.ojolRoleSub,
                  onTap: () => setState(() => _isOjol = true),
                ),
                const SizedBox(height: 10),
                _roleOptionCard(
                  pal: pal,
                  selected: !_isOjol,
                  icon: Icons.account_balance_wallet_rounded,
                  title: tr.generalRoleTitle,
                  subtitle: tr.generalRoleSub,
                  onTap: () => setState(() => _isOjol = false),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: pal.primary,
                      foregroundColor: const Color(0xFF090D16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15)),
                    ),
                    onPressed: _saving ? null : _finishSetup,
                    child: Text(
                      _saving ? tr.savingText : tr.startAppBtn,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _themePill(
      AppPalette pal, String value, String label, String current) {
    final active = value == current;
    return Expanded(
      child: InkWell(
        onTap: () => ref.read(userPrefsProvider.notifier).setThemeMode(value),
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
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

  Widget _roleOptionCard({
    required AppPalette pal,
    required bool selected,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? pal.primary.withValues(alpha: 0.14)
              : pal.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? pal.primary : pal.border,
            width: selected ? 1.5 : 1.0,
          ),
          boxShadow: pal.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: selected
                    ? pal.primary.withValues(alpha: 0.2)
                    : pal.surfaceLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon,
                  color: selected ? pal.primary : pal.textSecondary, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(color: pal.textSecondary, fontSize: 11),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? pal.primary : pal.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}