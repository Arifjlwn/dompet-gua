import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/providers/offline_sync_provider.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../admin/presentation/admin_dashboard_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../../installments/providers/installment_provider.dart';
import '../../monetization/presentation/pro_plan_sheet.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../controllers/settings_controller.dart';
import '../models/app_settings_model.dart';
import '../providers/settings_provider.dart';
import 'widgets/account_sync_card.dart';
import 'widgets/settings_appearance_card.dart';
import 'widgets/settings_budget_card.dart';
import 'widgets/settings_data_legal_cards.dart';
import 'widgets/settings_section_card.dart';
import 'widgets/settings_security_card.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _nameCtrl = TextEditingController();
  final _paydayCtrl = TextEditingController();
  final _ojolPctCtrl = TextEditingController();
  final _reminderCtrl = TextEditingController();
  final _emailsCtrl = TextEditingController();

  int _divider = 4;
  bool _isOjolMode = true;
  bool _initialized = false;
  bool _saving = false;
  String? _statusMsg;
  bool _isError = false;

  SettingsController get _ctrl => SettingsController(ref);

  @override
  void dispose() {
    _nameCtrl.dispose();
    _paydayCtrl.dispose();
    _ojolPctCtrl.dispose();
    _reminderCtrl.dispose();
    _emailsCtrl.dispose();
    super.dispose();
  }

  void _setStatus(String msg, {bool isError = false}) {
    if (!mounted) return;
    setState(() {
      _statusMsg = msg;
      _isError = isError;
    });
  }

  Future<void> _handleSave(AppSettingsModel current) async {
    setState(() {
      _saving = true;
      _statusMsg = null;
    });
    try {
      final msg = await _ctrl.saveAll(
        current: current,
        fullName: _nameCtrl.text,
        isOjol: _isOjolMode,
        paydayRaw: _paydayCtrl.text,
        ojolPctRaw: _ojolPctCtrl.text,
        reminderRaw: _reminderCtrl.text,
        emailsRaw: _emailsCtrl.text,
        weeklyDivider: _divider,
      );
      if (mounted) setState(() => _saving = false);
      _setStatus(msg);
    } catch (e) {
      if (mounted) setState(() => _saving = false);
      _setStatus('Gagal menyimpan pengaturan: $e', isError: true);
    }
  }

  Future<void> _confirmSignOut() async {
    final isGuest = ref.read(userPrefsProvider).isGuestMode;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isGuest ? 'Keluar ke Layar Awal?' : 'Keluar dari Akun Google?',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Text(
          isGuest
              ? 'Kamu akan kembali ke layar pilihan masuk dan pengaturan profil awal.'
              : 'Cache lokal di perangkat ini akan dibersihkan. Data tersinkron tetap aman di akun Google kamu.',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _ctrl.signOutAndClear();
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final s =
        ref.watch(settingsProvider).valueOrNull ?? AppSettingsModel.fallback();
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final txs = ref.watch(transactionsProvider).valueOrNull ?? [];
    final installments = ref.watch(installmentsProvider).valueOrNull ?? [];
    final syncState = ref.watch(offlineSyncProvider);
    final prefs = ref.watch(userPrefsProvider);
    final tr = ref.watch(appStringsProvider);

    if (!_initialized) {
      _nameCtrl.text = prefs.fullName;
      _isOjolMode = prefs.isOjolEnabled;
      _paydayCtrl.text = '${s.paydayDate}';
      _ojolPctCtrl.text = s.sideIncomeTargetPct.toStringAsFixed(0);
      _reminderCtrl.text = '${s.reminderDaysBefore}';
      _emailsCtrl.text = s.reportEmails.join(', ');
      _divider = s.weeklyDivider;
      _initialized = true;
    }

    final limitDate = DateTime.now().add(const Duration(days: 30));
    final monthlyInstallment = installments
        .where((e) => e.status == 'unpaid' && e.dueDate.isBefore(limitDate))
        .fold<int>(0, (sum, e) => sum + e.amountDue);

    final authUser = ref.read(authRepositoryProvider).currentUser;
    final userEmail = authUser?.email ??
        (s.reportEmails.isNotEmpty ? s.reportEmails.first : '');
    final userName = prefs.fullName.isNotEmpty
        ? prefs.fullName
        : ((authUser?.userMetadata?['full_name'] as String?) ?? '');

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Text(tr.settingsTitle,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
            children: [
              AccountSyncCard(
                isGuestMode: prefs.isGuestMode,
                primaryEmail: userEmail,
                displayName: userName,
                pendingSyncCount: syncState.pendingCount,
                isSyncing: syncState.isSyncing,
                walletCount: wallets.length,
                txCount: txs.length,
                installmentCount: installments.length,
                onSyncTap: () async {
                  await ref.read(offlineSyncProvider.notifier).syncNow();
                  ref.invalidate(settingsProvider);
                },
                onGoogleConnectTap: () async {
                  try {
                    await _ctrl.connectGoogleFromGuest();
                  } catch (e) {
                    _setStatus('Gagal menghubungkan Google: $e', isError: true);
                  }
                },
                onSignOutTap: _confirmSignOut,
              ),
              if (prefs.isAdmin) ...[
                const SizedBox(height: 16),
                SettingsSectionCard(
                  title: tr.secAdmin,
                  icon: Icons.admin_panel_settings_rounded,
                  children: [
                    SettingsActionTile(
                      icon: Icons.public_rounded,
                      accentColor: AppColors.warning,
                      title: 'Admin Command Center',
                      subtitle:
                          'Lihat pengguna terdaftar, peta sebaran & mode maintenance',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const AdminDashboardScreen()),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              SettingsSectionCard(
                title: tr.secPlan,
                icon: Icons.workspace_premium_rounded,
                children: [
                  SettingsActionTile(
                    icon: Icons.stars_rounded,
                    accentColor:
                        prefs.isPro ? AppColors.primary : AppColors.warning,
                    title: prefs.isPro
                        ? 'DompetGua PRO Aktif'
                        : 'DompetGua Free Tier',
                    subtitle: 'Lihat perbandingan fitur Free vs Pro & Midtrans',
                    onTap: () => ProPlanSheet.show(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SettingsSecurityCard(onStatus: _setStatus),
              const SizedBox(height: 16),
              SettingsAppearanceCard(
                nameController: _nameCtrl,
                isOjolMode: _isOjolMode,
                onOjolChanged: (v) => setState(() => _isOjolMode = v),
              ),
              const SizedBox(height: 16),
              SettingsBudgetCard(
                settings: s,
                paydayCtrl: _paydayCtrl,
                ojolPctCtrl: _ojolPctCtrl,
                reminderCtrl: _reminderCtrl,
                emailsCtrl: _emailsCtrl,
                weeklyDivider: _divider,
                isOjolMode: _isOjolMode,
                monthlyInstallment: monthlyInstallment,
                saving: _saving,
                onChanged: () => setState(() {}),
                onDividerChanged: (v) => setState(() => _divider = v),
                onSave: () => _handleSave(s),
              ),
              if (_statusMsg != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (_isError ? AppColors.danger : AppColors.primary)
                        .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: _isError ? AppColors.danger : AppColors.primary),
                  ),
                  child: Text(
                    _statusMsg!,
                    style: TextStyle(
                      color: _isError ? AppColors.danger : AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SettingsDataLegalCards(
                onExportCsv: () async {
                  final res = await _ctrl.exportCsvToClipboard();
                  if (res == null) {
                    _setStatus('Belum ada data transaksi untuk diekspor.',
                        isError: true);
                  } else {
                    _setStatus(res);
                  }
                },
                onResetTransactions: () async {
                  await _ctrl.resetTransactions();
                  _setStatus('Semua riwayat transaksi berhasil dibersihkan.');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}