import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/providers/offline_sync_provider.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../../core/services/bill_notification_service.dart';
import '../../../core/utils/cycle_date_helper.dart';
import '../../admin/presentation/admin_dashboard_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../../installments/providers/installment_provider.dart';
import '../../monetization/presentation/sheets/pro_plan_sheet.dart';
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
  bool _taskbarWidgetEnabled = true;
  bool _initialized = false;
  bool _saving = false;

  SettingsController get _ctrl => SettingsController(ref);

  @override
  void initState() {
    super.initState();
    BillNotificationService.isTaskbarWidgetEnabled().then((val) {
      if (mounted) {
        setState(() => _taskbarWidgetEnabled = val);
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _paydayCtrl.dispose();
    _ojolPctCtrl.dispose();
    _reminderCtrl.dispose();
    _emailsCtrl.dispose();
    super.dispose();
  }

  String _localizeNotice(String raw, bool isEn) {
    switch (raw) {
      case 'PIN Active':
        return isEn ? '6-Digit PIN Enabled' : 'Kunci PIN 6-Digit Aktif';
      case 'PIN Disabled':
        return isEn ? '6-Digit PIN Disabled' : 'Kunci PIN 6-Digit Dinonaktifkan';
      case 'PIN Updated':
        return isEn ? '6-Digit PIN Updated' : 'Kunci PIN Berhasil Diperbarui';
      case 'Biometric failed':
        return isEn
            ? 'Biometric authentication failed'
            : 'Verifikasi biometrik gagal';
      case 'Cleared':
        return isEn
            ? 'Transaction history cleared'
            : 'Riwayat mutasi berhasil dibersihkan';
      case 'Empty':
        return isEn ? 'No transactions to export' : 'Belum ada data mutasi';
      default:
        return raw;
    }
  }

  void _showFloatingNotice(String msg, {bool isError = false}) {
    if (!mounted) return;
    final pal = context.colors;
    final isEn = ref.read(appStringsProvider).isEn;
    final displayMsg = _localizeNotice(msg, isEn);

    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        duration: Duration(milliseconds: isError ? 3200 : 2200),
        backgroundColor: isError ? pal.danger : const Color(0xFF0F292E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isError
                ? Colors.white.withValues(alpha: 0.25)
                : pal.primary.withValues(alpha: 0.55),
          ),
        ),
        content: Row(
          children: [
            Icon(
              isError ? LucideIcons.circleAlert : Iconsax.tick_circle,
              size: 18,
              color: isError ? Colors.white : pal.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                displayMsg,
                style: TextStyle(
                  color: isError ? Colors.white : pal.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSave(AppSettingsModel current) async {
    HapticFeedback.mediumImpact();
    setState(() => _saving = true);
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
      _showFloatingNotice(msg);
    } catch (e) {
      if (mounted) setState(() => _saving = false);
      _showFloatingNotice('Error: $e', isError: true);
    }
  }

  Future<void> _confirmSignOut() async {
    final pal = context.colors;
    final tr = ref.read(appStringsProvider);
    final isGuest = ref.read(userPrefsProvider).isGuestMode;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isGuest ? tr.signOutGuestBtn : tr.signOutGoogleBtn,
          style: TextStyle(
            color: pal.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          isGuest ? tr.localModeSub : tr.verifiedGoogleTitle,
          style: TextStyle(color: pal.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: pal.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              tr.delete,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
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
    final pal = context.colors;
    final s =
        ref.watch(settingsProvider).valueOrNull ?? AppSettingsModel.fallback();
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final txs = ref.watch(transactionsProvider).valueOrNull ?? [];
    final installments = ref.watch(installmentsProvider).valueOrNull ?? [];
    final syncState = ref.watch(offlineSyncProvider);
    final prefs = ref.watch(userPrefsProvider);
    final tr = ref.watch(appStringsProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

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

    final previewPayday =
        (int.tryParse(_paydayCtrl.text.trim()) ?? s.paydayDate).clamp(1, 31);
    final isFullOjol = _isOjolMode && prefs.isFullTimeOjol;

    final cycleInstallment = installments
        .where((e) =>
            e.status == 'unpaid' &&
            CycleDateHelper.isInCycle(
              e.dueDate,
              payday: previewPayday,
              isCalendarMonth: isFullOjol,
            ))
        .fold<int>(0, (sum, e) => sum + e.amountDue);

    final authUser = ref.read(authRepositoryProvider).currentUser;
    final userEmail = authUser?.email ??
        (s.reportEmails.isNotEmpty ? s.reportEmails.first : '');
    final userName = prefs.fullName.isNotEmpty
        ? prefs.fullName
        : ((authUser?.userMetadata?['full_name'] as String?) ?? '');

    final planLabel = prefs.isPro ? tr.planProActive : tr.planFreeActive;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Text(
          tr.settingsTitle,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 6, 16, 44 + bottomInset),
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
                    _showFloatingNotice('Error: $e', isError: true);
                  }
                },
                onSignOutTap: _confirmSignOut,
              ),
              if (prefs.isAdmin) ...[
                const SizedBox(height: 16),
                SettingsSectionCard(
                  title: tr.secAdmin,
                  icon: Iconsax.shield_tick,
                  children: [
                    SettingsActionTile(
                      icon: LucideIcons.globe,
                      accentColor: pal.warning,
                      title: tr.adminCenterTitle,
                      subtitle: tr.adminCenterSub,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AdminDashboardScreen(),
                        ),
                      ),
                    ),
                    Divider(color: pal.border, height: 14),
                    SettingsActionTile(
                      icon: LucideIcons.crown,
                      accentColor: prefs.isPro ? pal.primary : pal.warning,
                      title: '$planLabel (Debug)',
                      subtitle: tr.planSub,
                      onTap: () => ProPlanSheet.show(context),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              SettingsSectionCard(
                title:
                    tr.isEn ? 'TASKBAR QUICK WIDGET' : 'WIDGET TASKBAR CEPAT',
                icon: LucideIcons.panelTop,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr.isEn
                                  ? 'Notification Bar Shortcuts'
                                  : 'Pintasan Bilah Notifikasi',
                              style: TextStyle(
                                color: pal.textPrimary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tr.isEn
                                  ? 'Pin Mutasi, Scan, Cicilan & +Catat icons in your notification bar'
                                  : 'Sematkan tombol cepat Mutasi, Scan, Cicilan & Catat di bilah notifikasi HP',
                              style: TextStyle(
                                color: pal.textSecondary,
                                fontSize: 11.5,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Switch(
                        activeThumbColor: pal.primary,
                        value: _taskbarWidgetEnabled,
                        onChanged: (val) async {
                          HapticFeedback.selectionClick();
                          setState(() => _taskbarWidgetEnabled = val);
                          await BillNotificationService.setTaskbarWidgetEnabled(
                              val);
                        },
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SettingsSecurityCard(onStatus: _showFloatingNotice),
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
                monthlyInstallment: cycleInstallment,
                saving: _saving,
                onChanged: () => setState(() {}),
                onDividerChanged: (v) => setState(() => _divider = v),
                onSave: () => _handleSave(s),
              ),
              const SizedBox(height: 16),
              SettingsDataLegalCards(
                onExportCsv: () async {
                  final res = await _ctrl.exportCsvToClipboard();
                  if (res == null) {
                    _showFloatingNotice('Empty', isError: true);
                  } else {
                    _showFloatingNotice(res);
                  }
                },
                onResetTransactions: () async {
                  await _ctrl.resetTransactions();
                  _showFloatingNotice('Cleared');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}