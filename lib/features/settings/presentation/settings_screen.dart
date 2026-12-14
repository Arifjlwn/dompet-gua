import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/providers/offline_sync_provider.dart';
import '../../../core/providers/user_prefs_provider.dart';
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
    HapticFeedback.mediumImpact();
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
      _setStatus('Error: $e', isError: true);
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
              fontWeight: FontWeight.w800),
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
            child: Text(tr.delete,
                style: const TextStyle(fontWeight: FontWeight.w800)),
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
                    _setStatus('Error: $e', isError: true);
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
                      accentColor: pal.warning,
                      title: tr.adminCenterTitle,
                      subtitle: tr.adminCenterSub,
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
                    accentColor: prefs.isPro ? pal.primary : pal.warning,
                    title: prefs.isPro ? tr.planProActive : tr.planFreeActive,
                    subtitle: tr.planSub,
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
                monthlyInstallment: cycleInstallment,
                saving: _saving,
                onChanged: () => setState(() {}),
                onDividerChanged: (v) => setState(() => _divider = v),
                onSave: () => _handleSave(s),
              ),
              if (_statusMsg != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: (_isError ? pal.danger : pal.primary)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border:
                        Border.all(color: _isError ? pal.danger : pal.primary),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _isError
                            ? Icons.error_outline_rounded
                            : Icons.check_circle_rounded,
                        size: 18,
                        color: _isError ? pal.danger : pal.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _statusMsg!,
                          style: TextStyle(
                            color: _isError ? pal.danger : pal.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SettingsDataLegalCards(
                onExportCsv: () async {
                  final res = await _ctrl.exportCsvToClipboard();
                  if (res == null) {
                    _setStatus('Empty', isError: true);
                  } else {
                    _setStatus(res);
                  }
                },
                onResetTransactions: () async {
                  await _ctrl.resetTransactions();
                  _setStatus('Cleared');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}