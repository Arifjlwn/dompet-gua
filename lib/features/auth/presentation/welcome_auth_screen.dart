import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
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
        _errorMsg = 'Gagal membuka login Google: $e';
      });
    }
  }

  Future<void> _handleGuestMode() async {
    await ref.read(userPrefsProvider.notifier).enterGuestMode();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DompetGuaLogo(),
              const SizedBox(height: 10),
              const FintechHeroArt(),
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.4)),
                ),
                child: const Text(
                  'SMART PERSONAL FINTECH',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Kendalikan Arus Kas, Cicilan & Target Harian.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  height: 1.22,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Pantau saldo bank, e-wallet, limit PayLater, dan jadwal angsuran dalam satu layar—bisa dipakai dengan akun Google maupun tanpa login.',
                style: TextStyle(
                  color: AppColors.textSecondary,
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
                    color: AppColors.danger.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.danger),
                  ),
                  child: Text(
                    _errorMsg!,
                    style:
                        const TextStyle(color: AppColors.danger, fontSize: 11),
                  ),
                ),
              ],
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.background,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                  ),
                  onPressed: _loading ? null : _handleGoogleLogin,
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.2, color: AppColors.background),
                        )
                      : const Icon(Icons.g_mobiledata_rounded, size: 28),
                  label: Text(
                    _loading
                        ? 'Menghubungkan...'
                        : 'Masuk dengan Google (Cloud Sync)',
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
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                  ),
                  onPressed: _loading ? null : _handleGuestMode,
                  icon: const Icon(Icons.smartphone_rounded,
                      size: 18, color: AppColors.textSecondary),
                  label: const Text(
                    'Lanjut Tanpa Login (Simpan di HP Saja)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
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