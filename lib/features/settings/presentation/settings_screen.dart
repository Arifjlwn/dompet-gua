import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/offline_sync_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/cycle_date_helper.dart';
import '../../installments/providers/installment_provider.dart';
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
  final _paydayCtrl = TextEditingController();
  final _ojolPctCtrl = TextEditingController();
  final _reminderCtrl = TextEditingController();
  final _emailsCtrl = TextEditingController();

  int _divider = 4;
  bool _initialized = false;
  bool _saving = false;
  String? _statusMsg;
  bool _isError = false;

  @override
  void dispose() {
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
      final pending = ref.read(offlineSyncProvider).pendingCount;
      setState(() {
        _saving = false;
        _isError = false;
        _statusMsg = pending > 0
            ? 'Tersimpan offline! Akan otomatis disinkronkan saat internet aktif.'
            : 'Semua pengaturan berhasil disimpan ke Cloud!';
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

  void _showGoogleAuthRoadmapSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.verified_user_rounded,
                      color: AppColors.primary, size: 22),
                  SizedBox(width: 8),
                  Text(
                    'Google Sign-In & Multi-User',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Arsitektur DompetGua sudah mendukung offline cache per perangkat. Saat siap rilis ke Google Play Store, modul ini akan mengaktifkan:',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 12),
              _bulletItem('Login 1-ketuk menggunakan akun Google (OAuth 2.0)'),
              _bulletItem('Isolasi data per pengguna (Row Level Security Supabase)'),
              _bulletItem('Pemulihan otomatis seluruh dompet & cicilan saat ganti HP'),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.background,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Mengerti',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
                        await Supabase.instance.client
                            .from('transactions')
                            .delete()
                            .neq('id', '00000000-0000-0000-0000-000000000000');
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

    final s = asyncSettings.valueOrNull ?? AppSettingsModel.fallback();

    if (!_initialized) {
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

    // Hitung total pemasukan utama ('income') pada siklus aktif untuk preview target Ojol
    final cycleMainIncome = txs.where((t) {
      if (t.type != 'income') return false;
      final local = t.createdAt.toLocal();
      return !local.isBefore(cycle.start) &&
          local.isBefore(cycle.end.add(const Duration(days: 1)));
    }).fold<int>(0, (sum, t) => sum + t.amount);

    final estimatedOjolTarget =
        (cycleMainIncome * (previewPct / 100)).round();

    final primaryEmail = s.reportEmails.isNotEmpty ? s.reportEmails.first : '';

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
              // 1. Kartu Profil, Google Account & Cloud Sync
              AccountSyncCard(
                primaryEmail: primaryEmail,
                pendingSyncCount: syncState.pendingCount,
                isSyncing: syncState.isSyncing,
                walletCount: wallets.length,
                txCount: txs.length,
                installmentCount: installments.length,
                onSyncTap: () async {
                  await ref.read(offlineSyncProvider.notifier).syncNow();
                  ref.invalidate(settingsProvider);
                },
                onGoogleConnectTap: _showGoogleAuthRoadmapSheet,
              ),
              const SizedBox(height: 16),

              // 2. Siklus Gajian & Jatah Mingguan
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

              // 3. Target Ojol & Pengingat
              SettingsSectionCard(
                title: 'TARGET OJOL & PENGINGAT',
                icon: Icons.two_wheeler_rounded,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Rasio Target Ojol',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                      Row(
                        children: [25, 40, 60].map((p) {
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
                    decoration: _dec('Persentase dari Pemasukan Utama (%)'),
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
                      cycleMainIncome > 0
                          ? 'Pemasukan utama siklus ini: ${CurrencyFormatter.format(cycleMainIncome)} → Target Ojol: ${CurrencyFormatter.format(estimatedOjolTarget)}'
                          : 'Dihitung otomatis dari total transaksi "Masuk" (Gaji) di periode aktif. Catat gaji untuk melihat target otomatis.',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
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
                    decoration: _dec('Ingatkan H- berapa hari sebelum tempo'),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _emailsCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration:
                        _dec('Email Laporan Bulanan (pisahkan dengan koma)'),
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

              // 4. Data, Backup & Keamanan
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

              // 5. Tentang Aplikasi & Kebijakan Privasi (Standar Google Play Store)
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

  Widget _bulletItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ',
              style: TextStyle(
                  color: AppColors.primary, fontWeight: FontWeight.w800)),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 12, color: Colors.white)),
          ),
        ],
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

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.surfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      );
}