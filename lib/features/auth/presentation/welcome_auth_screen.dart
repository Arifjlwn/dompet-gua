import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../../core/widgets/dompet_gua_logo.dart';
import '../providers/auth_provider.dart';
import 'widgets/fintech_hero_art.dart';

class WelcomeAuthScreen extends ConsumerStatefulWidget {
  const WelcomeAuthScreen({super.key});

  @override
  ConsumerState<WelcomeAuthScreen> createState() => _WelcomeAuthScreenState();
}

class _WelcomeAuthScreenState extends ConsumerState<WelcomeAuthScreen> {
  bool _loading = false;
  String? _errorMsg;

  Future<void> _handleGoogleLogin() async {
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    try {
      await ref.read(userPrefsProvider.notifier).exitGuestForLogin();
      await ref.read(authRepositoryProvider).signInWithGoogle();
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMsg = 'Error: $e';
      });
    }
  }

  Future<void> _handleGuestMode() async {
    await ref.read(userPrefsProvider.notifier).enterGuestMode();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final kickedDevice = ref.watch(
      userPrefsProvider.select((s) => s.kickedByDeviceName),
    );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const DompetGuaLogo(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: pal.surfaceLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: pal.border),
                    ),
                    child: Text(
                      tr.singleDeviceBadge,
                      style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              if (kickedDevice != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: pal.danger.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: pal.danger),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.phonelink_erase_rounded,
                          color: pal.danger, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr.kickedDeviceTitle,
                              style: TextStyle(
                                color: pal.danger,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              tr.kickedDeviceBody(kickedDevice),
                              style: TextStyle(
                                color: pal.textPrimary,
                                fontSize: 11,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () => ref
                            .read(userPrefsProvider.notifier)
                            .clearKickedNotice(),
                        child: Icon(Icons.close_rounded,
                            size: 16, color: pal.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              const FintechHeroArt(),
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: pal.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: pal.primary.withValues(alpha: 0.4)),
                ),
                child: Text(
                  tr.smartFintechBadge,
                  style: TextStyle(
                    color: pal.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                tr.welcomeHeadline,
                style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  height: 1.22,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                tr.welcomeSubheadline,
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
              const Spacer(),
              if (_errorMsg != null) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: pal.danger.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: pal.danger),
                  ),
                  child: Text(
                    _errorMsg!,
                    style: TextStyle(color: pal.danger, fontSize: 11),
                  ),
                ),
              ],
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: pal.primary,
                    foregroundColor: const Color(0xFF090D16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                  ),
                  onPressed: _loading ? null : _handleGoogleLogin,
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.2, color: Color(0xFF090D16)),
                        )
                      : const Icon(Icons.g_mobiledata_rounded, size: 28),
                  label: Text(
                    _loading ? tr.savingText : tr.loginGoogleCloudBtn,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: pal.textPrimary,
                    side: BorderSide(color: pal.border),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                  ),
                  onPressed: _loading ? null : _handleGuestMode,
                  icon: Icon(Icons.smartphone_rounded,
                      size: 18, color: pal.textSecondary),
                  label: Text(
                    tr.continueLocalBtn,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700),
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