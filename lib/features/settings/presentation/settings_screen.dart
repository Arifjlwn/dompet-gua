import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/offline_sync_provider.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/cycle_date_helper.dart';
import '../../admin/presentation/admin_dashboard_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../../installments/providers/installment_provider.dart';
import '../../monetization/presentation/pro_plan_sheet.dart';
import '../../security/presentation/pin_setup_sheet.dart';
import '../../security/providers/pin_lock_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/app_settings_model.dart';
import '../providers/settings_provider.dart';
import 'widgets/account_sync_card.dart';
import 'widgets/settings_section_card.dart';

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
  String _lang = 'id';
  String _curr = 'IDR';
  bool _initialized = false;
  bool _saving = false;
  String? _statusMsg;
  bool _isError = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _paydayCtrl.dispose();
    _ojolPctCtrl.dispose();
    _reminderCtrl.dispose();
    _emailsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save(AppSettingsModel current) async {
    final payday = (int.tryParse(_paydayCtrl.text.trim()) ?? current.paydayDate)
        .clamp(1, 31);
    final pct =
        (double.tryParse(_ojolPctCtrl.text.trim().replaceAll(',', '.')) ??
                current.sideIncomeTargetPct)
            .clamp(0.0, 500.0);
    final reminder =
        (int.tryParse(_reminderCtrl.text.trim()) ?? current.reminderDaysBefore)
            .clamp(1, 30);
    final emails = _emailsCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    setState(() {
      _saving = true;
      _statusMsg = null;
      _isError = false;
    });

    try {
      await ref.read(userPrefsProvider.notifier).updateProfile(
            fullName: _nameCtrl.text.trim().isEmpty
                ? 'Pengguna DompetGua'
                : _nameCtrl.text.trim(),
            isOjol: _isOjolMode,
            languageCode: _lang,
            currencyCode: _curr,
          );

      final updated = AppSettingsModel(
        id: current.id,
        paydayDate: payday,
        sideIncomeTargetPct: pct,
        weeklyDivider: _divider,
        reminderDaysBefore: reminder,
        reportEmails: emails,
      );

      await ref.read(settingsProvider.notifier).save(updated);

      if (!mounted) return;
      final isGuest = ref.read(userPrefsProvider).isGuestMode;
      final pending = ref.read(offlineSyncProvider).pendingCount;
      setState(() {
        _saving = false;
        _isError = false;
        _statusMsg = isGuest
            ? 'Pengaturan tersimpan di memori HP!'
            : (pending > 0
                ? 'Tersimpan offline! Akan otomatis disinkronkan saat internet aktif.'
                : 'Semua pengaturan berhasil disimpan ke Cloud!');
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _isError = true;
        _statusMsg = 'Gagal menyimpan pengaturan: $e';
      });
    }
  }

  Future<void> _connectGoogleFromGuest() async {
    try {
      await ref.read(userPrefsProvider.notifier).exitGuestForLogin();
      await ref.read(authRepositoryProvider).signInWithGoogle();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMsg = 'Gagal menghubungkan Google: $e';
      });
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
              : 'Cache lokal di perangkat ini akan dibersihkan. Data yang sudah tersinkron tetap aman di akun Google kamu.',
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

    await ref.read(authRepositoryProvider).signOut();
    await ref.read(userPrefsProvider.notifier).resetOnSignOut();
    ref.invalidate(walletsProvider);
    ref.invalidate(transactionsProvider);
    ref.invalidate(installmentsProvider);
    ref.invalidate(settingsProvider);

    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  void _showLegalDialog(String title, String body) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Text(
            body,
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 12, height: 1.5),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportCsvToClipboard() async {
    final txs = ref.read(transactionsProvider).valueOrNull ?? [];
    final wallets = ref.read(walletsProvider).valueOrNull ?? [];
    final walletMap = {for (final w in wallets) w.id: w.name};
    final fmt = DateFormat('yyyy-MM-dd HH:mm');

    if (txs.isEmpty) {
      setState(() {
        _isError = true;
        _statusMsg = 'Belum ada data transaksi untuk diekspor.';
      });
      return;
    }

    final buffer = StringBuffer();
    buffer.writeln('Tanggal,Dompet,Tipe,Nominal,Catatan');
    for (final t in txs) {
      final wName = (walletMap[t.walletId] ?? 'Dompet').replaceAll(',', ' ');
      final note = t.note.replaceAll(',', ' ').replaceAll('\n', ' ');
      buffer.writeln(
          '${fmt.format(t.createdAt.toLocal())},$wName,${t.type},${t.amount},$note');
    }

    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (!mounted) return;
    setState(() {
      _isError = false;
      _statusMsg =
          '${txs.length} transaksi disalin ke clipboard (format CSV)!';
    });
  }

  Future<void> _confirmResetTransactions() async {
    bool processing = false;
    String? dlgError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Hapus Semua Riwayat Transaksi?',
              style: TextStyle(fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Seluruh catatan mutasi transaksi akan dihapus permanen (saldo dompet saat ini tidak berubah).',
                style: TextStyle(fontSize: 13),
              ),
              if (dlgError != null) ...[
                const SizedBox(height: 12),
                Text(dlgError!,
                    style:
                        const TextStyle(color: AppColors.danger, fontSize: 11)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: processing ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: processing
                  ? null
                  : () async {
                      setDlgState(() {
                        processing = true;
                        dlgError = null;
                      });
                      try {
                        if (!ref.read(userPrefsProvider).isGuestMode) {
                          await Supabase.instance.client
                              .from('transactions')
                              .delete()
                              .neq(
                                  'id', '00000000-0000-0000-0000-000000000000');
                        }
                        ref.invalidate(transactionsProvider);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          setState(() {
                            _isError = false;
                            _statusMsg =
                                'Semua riwayat transaksi berhasil dibersihkan.';
                          });
                        }
                      } catch (e) {
                        setDlgState(() {
                          processing = false;
                          dlgError = 'Error reset transaksi: $e';
                        });
                      }
                    },
              child:
                  Text(processing ? 'Menghapus...' : 'Hapus Semua Transaksi'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncSettings = ref.watch(settingsProvider);
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final txs = ref.watch(transactionsProvider).valueOrNull ?? [];
    final installments = ref.watch(installmentsProvider).valueOrNull ?? [];
    final syncState = ref.watch(offlineSyncProvider);
    final prefs = ref.watch(userPrefsProvider);
    final pinState = ref.watch(pinLockProvider);

    final s = asyncSettings.valueOrNull ?? AppSettingsModel.fallback();

    if (!_initialized) {
      _nameCtrl.text = prefs.fullName;
      _isOjolMode = prefs.isOjolEnabled;
      _lang = prefs.languageCode;
      _curr = prefs.currencyCode;
      _paydayCtrl.text = '${s.paydayDate}';
      _ojolPctCtrl.text = s.sideIncomeTargetPct.toStringAsFixed(0);
      _reminderCtrl.text = '${s.reminderDaysBefore}';
      _emailsCtrl.text = s.reportEmails.join(', ');
      _divider = s.weeklyDivider;
      _initialized = true;
    }

    final previewPayday =
        (int.tryParse(_paydayCtrl.text.trim()) ?? s.paydayDate).clamp(1, 31);
    final previewPct =
        (double.tryParse(_ojolPctCtrl.text.trim().replaceAll(',', '.')) ??
                s.sideIncomeTargetPct)
            .clamp(0.0, 500.0);

    final cycle = CycleDateHelper.getCycle(payday: previewPayday);
    final daysLeft = CycleDateHelper.daysLeft(payday: previewPayday);
    final dateFmt = DateFormat('dd MMM');

    final limitDate = DateTime.now().add(const Duration(days: 30));
    final monthlyInstallment = installments
        .where((e) => e.status == 'unpaid' && e.dueDate.isBefore(limitDate))
        .fold<int>(0, (sum, e) => sum + e.amountDue);
    final estimatedOjolTarget =
        ((monthlyInstallment * previewPct) / 100).round();

    final authUser = ref.read(authRepositoryProvider).currentUser;
    final userEmail = authUser?.email ??
        (s.reportEmails.isNotEmpty ? s.reportEmails.first : '');
    final userName = prefs.fullName.isNotEmpty
        ? prefs.fullName
        : ((authUser?.userMetadata?['full_name'] as String?) ?? '');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text('Pengaturan',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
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
                onGoogleConnectTap: _connectGoogleFromGuest,
                onSignOutTap: _confirmSignOut,
              ),

              if (prefs.isAdmin) ...[
                const SizedBox(height: 16),
                SettingsSectionCard(
                  title: 'KONTROL PEMBUAT APLIKASI',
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

              // Paket Keanggotaan Free vs Pro (Siap Midtrans)
              SettingsSectionCard(
                title: 'PAKET KEANGGOTAAN',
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

              // Keamanan PIN 6-Digit & Biometrik
              SettingsSectionCard(
                title: 'KEAMANAN & BIOMETRIK',
                icon: Icons.fingerprint_rounded,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Kunci PIN 6-Digit',
                                style: TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w700)),
                            Text(
                                'Wajib verifikasi saat membuka DompetGua',
                                style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11)),
                          ],
                        ),
                      ),
                      Switch(
                        activeThumbColor: AppColors.primary,
                        value: pinState.isPinEnabled,
                        onChanged: (enable) async {
                          final ok = await PinSetupSheet.show(
                            context,
                            disableMode: !enable,
                          );
                          if (ok == true && mounted) {
                            setState(() {
                              _isError = false;
                              _statusMsg = enable
                                  ? 'Kunci PIN 6-Digit berhasil diaktifkan!'
                                  : 'Kunci PIN 6-Digit dinonaktifkan.';
                            });
                          }
                        },
                      ),
                    ],
                  ),
                  if (pinState.isPinEnabled) ...[
                    if (pinState.isBiometricSupported) ...[
                      const Divider(color: AppColors.border, height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Sidik Jari / Pengenalan Wajah',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700)),
                                Text('Buka kunci cepat menggunakan biometrik HP',
                                    style: TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 11)),
                              ],
                            ),
                          ),
                          Switch(
                            activeThumbColor: AppColors.primary,
                            value: pinState.isBiometricEnabled,
                            onChanged: (v) async {
                              final ok = await ref
                                  .read(pinLockProvider.notifier)
                                  .toggleBiometric(v);
                              if (!ok && mounted) {
                                setState(() {
                                  _isError = true;
                                  _statusMsg =
                                      'Verifikasi biometrik gagal atau dibatalkan.';
                                });
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                    const Divider(color: AppColors.border, height: 18),
                    SettingsActionTile(
                      icon: Icons.password_rounded,
                      accentColor: AppColors.primary,
                      title: 'Ubah PIN 6-Digit',
                      subtitle: 'Ganti kombinasi PIN keamanan perangkat',
                      onTap: () async {
                        final ok = await PinSetupSheet.show(context);
                        if (ok == true && mounted) {
                          setState(() {
                            _isError = false;
                            _statusMsg = 'PIN keamanan berhasil diperbarui!';
                          });
                        }
                      },
                    ),
                    const Divider(color: AppColors.border, height: 14),
                    SettingsActionTile(
                      icon: Icons.phonelink_lock_rounded,
                      accentColor: AppColors.warning,
                      title: 'Kunci Aplikasi Sekarang',
                      subtitle: 'Tutup layar saldo dan minta PIN / Biometrik',
                      onTap: () {
                        ref.read(pinLockProvider.notifier).lockNow();
                        Navigator.of(context)
                            .popUntil((route) => route.isFirst);
                      },
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),

              // Profil, Bahasa, Mata Uang & Mode Ojol
              SettingsSectionCard(
                title: 'PROFIL, BAHASA & MATA UANG',
                icon: Icons.person_outline_rounded,
                children: [
                  TextField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: _dec('Nama Lengkap'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _lang,
                          isExpanded: true,
                          dropdownColor: AppColors.surface,
                          decoration: _dec('Bahasa'),
                          items: const [
                            DropdownMenuItem(
                                value: 'id', child: Text('Indonesia (ID)')),
                            DropdownMenuItem(
                                value: 'en', child: Text('English (EN)')),
                          ],
                          onChanged: (v) => setState(() => _lang = v ?? 'id'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _curr,
                          isExpanded: true,
                          dropdownColor: AppColors.surface,
                          decoration: _dec('Mata Uang'),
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
                          onChanged: (v) => setState(() => _curr = v ?? 'IDR'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Aktifkan Menu Ojol & Shift Narik',
                                style: TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w700)),
                            Text(
                                'Tampilkan tab Ojol & kalkulator target setoran',
                                style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11)),
                          ],
                        ),
                      ),
                      Switch(
                        activeThumbColor: AppColors.primary,
                        value: _isOjolMode,
                        onChanged: (v) => setState(() => _isOjolMode = v),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              SettingsSectionCard(
                title: 'SIKLUS GAJIAN & ANGGARAN',
                icon: Icons.calendar_month_rounded,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Tanggal Gajian',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                      Row(
                        children: [1, 25, 28].map((d) {
                          return Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: _miniChip(
                              label: 'Tgl $d',
                              active: previewPayday == d,
                              onTap: () =>
                                  setState(() => _paydayCtrl.text = '$d'),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _paydayCtrl,
                    onChanged: (_) => setState(() {}),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(2),
                    ],
                    decoration: _dec('Tanggal Gajian Rutin (1 - 31)'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Siklus aktif: ${dateFmt.format(cycle.start)} – ${dateFmt.format(cycle.end)} ($daysLeft hari lagi gajian)',
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 16),
                  const Text('Pembagi Jatah Aman Mingguan',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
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
                        _segmentChoice(
                          label: '4 Minggu (Standar)',
                          active: _divider == 4,
                          onTap: () => setState(() => _divider = 4),
                        ),
                        _segmentChoice(
                          label: '5 Minggu (Ketat)',
                          active: _divider == 5,
                          onTap: () => setState(() => _divider = 5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              SettingsSectionCard(
                title: 'TARGET & PENGINGAT',
                icon: Icons.notifications_active_outlined,
                children: [
                  if (_isOjolMode) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Subsidi Cicilan dari Ojol',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700)),
                        Row(
                          children: [25, 50, 100].map((p) {
                            return Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: _miniChip(
                                label: '$p%',
                                active: _ojolPctCtrl.text.trim() == '$p',
                                onTap: () =>
                                    setState(() => _ojolPctCtrl.text = '$p'),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _ojolPctCtrl,
                      onChanged: (_) => setState(() {}),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        LengthLimitingTextInputFormatter(5),
                      ],
                      decoration: _dec('Target Subsidi Cicilan (%)'),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        monthlyInstallment > 0
                            ? 'Cicilan 30 hari: ${CurrencyFormatter.format(monthlyInstallment)} × ${previewPct.toStringAsFixed(0)}% = Target Ojol ${CurrencyFormatter.format(estimatedOjolTarget)}/bln'
                            : 'Target otomatis dihitung dari persentase tagihan cicilan 30 hari ke depan.',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Pengingat Jatuh Tempo',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                      Row(
                        children: [1, 3, 7].map((h) {
                          return Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: _miniChip(
                              label: 'H-$h',
                              active: _reminderCtrl.text.trim() == '$h',
                              onTap: () =>
                                  setState(() => _reminderCtrl.text = '$h'),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _reminderCtrl,
                    onChanged: (_) => setState(() {}),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(2),
                    ],
                    decoration: _dec('Pengingat Sebelum Tempo (Hari)'),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _emailsCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _dec(
                      'Email Laporan Bulanan',
                      hint: 'Pisahkan dengan koma jika > 1',
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.background,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _saving ? null : () => _save(s),
                      icon: const Icon(Icons.check_circle_rounded, size: 18),
                      label: Text(
                        _saving ? 'Menyimpan...' : 'Simpan Pengaturan',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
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

              SettingsSectionCard(
                title: 'DATA & BACKUP',
                icon: Icons.storage_rounded,
                children: [
                  SettingsActionTile(
                    icon: Icons.table_chart_rounded,
                    accentColor: AppColors.secondary,
                    title: 'Ekspor Mutasi ke CSV',
                    subtitle: 'Salin laporan untuk Excel / Google Sheets',
                    onTap: _exportCsvToClipboard,
                  ),
                  const Divider(color: AppColors.border, height: 16),
                  SettingsActionTile(
                    icon: Icons.delete_sweep_rounded,
                    accentColor: AppColors.danger,
                    title: 'Bersihkan Riwayat Transaksi',
                    subtitle: 'Hapus catatan mutasi uji coba (saldo tetap aman)',
                    onTap: _confirmResetTransactions,
                    isDanger: true,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              SettingsSectionCard(
                title: 'TENTANG & LEGAL',
                icon: Icons.shield_outlined,
                children: [
                  SettingsActionTile(
                    icon: Icons.privacy_tip_outlined,
                    accentColor: AppColors.primary,
                    title: 'Kebijakan Privasi',
                    subtitle: 'Perlindungan & enkripsi data keuangan pengguna',
                    onTap: () => _showLegalDialog(
                      'Kebijakan Privasi DompetGua',
                      'Seluruh data transaksi, saldo dompet, dan jadwal cicilan disimpan secara terenkripsi untuk keperluan pencatatan keuangan pribadi pengguna. DompetGua tidak pernah menjual data finansial kepada pihak ketiga maupun mengakses kredensial perbankan secara langsung.',
                    ),
                  ),
                  const Divider(color: AppColors.border, height: 16),
                  SettingsActionTile(
                    icon: Icons.description_outlined,
                    accentColor: AppColors.secondary,
                    title: 'Ketentuan Layanan',
                    subtitle: 'Aturan penggunaan aplikasi DompetGua',
                    onTap: () => _showLegalDialog(
                      'Ketentuan Layanan',
                      'DompetGua adalah alat bantu pencatatan dan perencanaan keuangan personal. Perhitungan sisa aman harian dan estimasi cicilan bersifat informatif sesuai data yang dicatat oleh pengguna.',
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Center(
                    child: Text(
                      'DompetGua v1.0.0 • Build Production',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniChip({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withValues(alpha: 0.2)
              : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _segmentChoice({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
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

  InputDecoration _dec(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: AppColors.surfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      );
}