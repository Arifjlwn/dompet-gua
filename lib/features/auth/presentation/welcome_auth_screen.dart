import 'package:flutter/services.dart';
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
    HapticFeedback.lightImpact();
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
    HapticFeedback.selectionClick();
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
      backgroundColor: pal.background,
      body: Stack(
        children: [
          // Aurora Mesh Glow atas (Emerald)
          Positioned(
            top: -120,
            right: -80,
            child: IgnorePointer(
              child: Container(
                width: 340,
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      pal.primary.withValues(alpha: pal.isDark ? 0.22 : 0.14),
                      pal.primary.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Aurora Mesh Glow tengah-kiri (Royal Blue)
          Positioned(
            top: 150,
            left: -110,
            child: IgnorePointer(
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      pal.secondary.withValues(alpha: pal.isDark ? 0.16 : 0.10),
                      pal.secondary.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 16, 22, 22),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 38,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const DompetGuaLogo(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: pal.surface.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: pal.primary.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.verified_user_rounded,
                                      size: 12,
                                      color: pal.primary,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      tr.singleDeviceBadge,
                                      style: TextStyle(
                                        color: pal.textPrimary,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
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
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: pal.danger),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.phonelink_erase_rounded,
                                    color: pal.danger,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: pal.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          // Panggung Hero Cards dengan Pendaran Ambient
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              gradient: RadialGradient(
                                colors: [
                                  pal.primary.withValues(
                                    alpha: pal.isDark ? 0.12 : 0.08,
                                  ),
                                  Colors.transparent,
                                ],
                                radius: 0.85,
                              ),
                            ),
                            child: const FintechHeroArt(),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: pal.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: pal.primary.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: pal.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  tr.smartFintechBadge,
                                  style: TextStyle(
                                    color: pal.primary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.9,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            tr.welcomeHeadline,
                            style: TextStyle(
                              color: pal.textPrimary,
                              fontSize: 25,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
                              height: 1.18,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            tr.welcomeSubheadline,
                            style: TextStyle(
                              color: pal.textSecondary,
                              fontSize: 12.5,
                              height: 1.48,
                            ),
                          ),
                          const Spacer(),
                          const SizedBox(height: 18),
                          if (_errorMsg != null) ...[
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: pal.danger.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: pal.danger),
                              ),
                              child: Text(
                                _errorMsg!,
                                style: TextStyle(
                                  color: pal.danger,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                          Container(
                            width: double.infinity,
                            height: 52,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: pal.primary.withValues(alpha: 0.28),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: pal.primary,
                                foregroundColor: const Color(0xFF090D16),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed: _loading ? null : _handleGoogleLogin,
                              icon: _loading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Color(0xFF090D16),
                                      ),
                                    )
                                  : const Icon(
                                      Icons.g_mobiledata_rounded,
                                      size: 28,
                                    ),
                              label: Text(
                                _loading
                                    ? tr.savingText
                                    : tr.loginGoogleCloudBtn,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                backgroundColor:
                                    pal.surface.withValues(alpha: 0.65),
                                foregroundColor: pal.textPrimary,
                                side: BorderSide(color: pal.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed: _loading ? null : _handleGuestMode,
                              icon: Icon(
                                Icons.smartphone_rounded,
                                size: 18,
                                color: pal.textSecondary,
                              ),
                              label: Text(
                                tr.continueLocalBtn,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}