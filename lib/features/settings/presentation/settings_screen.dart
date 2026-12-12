import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/cycle_date_helper.dart';
import '../../installments/providers/installment_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/app_settings_model.dart';
import '../providers/settings_provider.dart';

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
    final pct = (double.tryParse(_ojolPctCtrl.text.trim().replaceAll(',', '.')) ??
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
      final stateAfter = ref.read(settingsProvider);
      if (stateAfter.hasError) {
        setState(() {
          _saving = false;
          _isError = true;
          _statusMsg = 'Error menyimpan pengaturan: ${stateAfter.error}';
        });
      } else {
        setState(() {
          _saving = false;
          _isError = false;
          _statusMsg = 'Pengaturan berhasil disimpan & disinkronkan ke Cloud!';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _isError = true;
        _statusMsg = 'Error menyimpan pengaturan: $e';
      });
    }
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
          '${txs.length} transaksi disalin dalam format CSV! Tinggal paste di Excel / Google Sheets.';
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
                'Seluruh catatan mutasi transaksi akan dihapus permanen dari database (saldo dompet saat ini tidak akan berubah). Cocok untuk membersihkan data testing.',
                style: TextStyle(fontSize: 13),
              ),
              if (dlgError != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.danger),
                  ),
                  child: Text(dlgError!,
                      style:
                          const TextStyle(color: AppColors.danger, fontSize: 11)),
                ),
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text('Pusat Kendali & Pengaturan',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      ),
      body: asyncSettings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error memuat pengaturan: $e')),
        data: (s) {
          if (!_initialized) {
            _paydayCtrl.text = '${s.paydayDate}';
            _ojolPctCtrl.text = s.sideIncomeTargetPct.toStringAsFixed(0);
            _reminderCtrl.text = '${s.reminderDaysBefore}';
            _emailsCtrl.text = s.reportEmails.join(', ');
            _divider = s.weeklyDivider;
            _initialized = true;
          }

          final cycle = CycleDateHelper.getCycle(payday: s.paydayDate);
          final daysLeft =
              cycle.end.difference(DateTime.now()).inDays.clamp(0, 31);
          final dateFmt = DateFormat('dd MMM');

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              // 1. Hero Card Status Sinkronisasi & Siklus Gajian
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F292E), Color(0xFF1E1B4B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border:
                      Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'SUPABASE CLOUD SYNC AKTIF',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'v1.0 Pro',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Periode Aktif: ${dateFmt.format(cycle.start)} – ${dateFmt.format(cycle.end)}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$daysLeft hari lagi menuju gajian tanggal ${s.paydayDate}',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _miniBadge('${wallets.length} Dompet'),
                        const SizedBox(width: 8),
                        _miniBadge('${txs.length} Transaksi'),
                        const SizedBox(width: 8),
                        _miniBadge('${installments.length} Jadwal Cicilan'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 2. Konfigurasi Siklus Keuangan & Target Ojol
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ATURAN ANGGARAN, TARGET & PENGINGAT',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _paydayCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(2),
                      ],
                      decoration: _dec('Tanggal Gajian Rutin (1 - 31)'),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<int>(
                      initialValue: _divider,
                      isExpanded: true,
                      dropdownColor: AppColors.surface,
                      decoration: _dec('Pembagi Jatah Aman Mingguan'),
                      items: const [
                        DropdownMenuItem(
                            value: 4, child: Text('4 Minggu (Standar Bulanan)')),
                        DropdownMenuItem(
                            value: 5,
                            child: Text('5 Minggu (Lebih Hemat / Ketat)')),
                      ],
                      onChanged: (v) => setState(() => _divider = v ?? 4),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _ojolPctCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        LengthLimitingTextInputFormatter(5),
                      ],
                      decoration:
                          _dec('Target Kontribusi Ojol (% dari Gaji Pokok)'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _presetPctBtn(25),
                        const SizedBox(width: 8),
                        _presetPctBtn(40),
                        const SizedBox(width: 8),
                        _presetPctBtn(60),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _reminderCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(2),
                      ],
                      decoration:
                          _dec('Pengingat Jatuh Tempo Cicilan (H- berapa hari)'),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _emailsCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _dec(
                          'Email Laporan Bulanan (pisahkan dengan koma)'),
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
                          _saving ? 'Menyimpan...' : 'Simpan Konfigurasi',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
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

              const SizedBox(height: 18),

              // 3. Data & Ekspor Laporan
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DATA & LAPORAN KEUANGAN',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.table_chart_rounded,
                            color: AppColors.secondary, size: 20),
                      ),
                      title: const Text('Salin Laporan Transaksi (CSV)',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14)),
                      subtitle: const Text(
                          'Salin semua mutasi untuk ditempel ke Excel / Sheets',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 11)),
                      trailing: const Icon(Icons.copy_rounded,
                          size: 18, color: AppColors.textSecondary),
                      onTap: _exportCsvToClipboard,
                    ),
                    const Divider(color: AppColors.border, height: 20),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.delete_sweep_rounded,
                            color: AppColors.danger, size: 20),
                      ),
                      title: const Text('Bersihkan Riwayat Transaksi',
                          style: TextStyle(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w700,
                              fontSize: 14)),
                      subtitle: const Text(
                          'Hapus seluruh catatan mutasi uji coba',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 11)),
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: AppColors.danger),
                      onTap: _confirmResetTransactions,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _miniBadge(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          text,
          style: const TextStyle(
              color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
        ),
      );

  Widget _presetPctBtn(int pct) => Expanded(
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.border),
            padding: const EdgeInsets.symmetric(vertical: 8),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: () => setState(() => _ojolPctCtrl.text = '$pct'),
          child: Text(
            '$pct%',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ),
      );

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