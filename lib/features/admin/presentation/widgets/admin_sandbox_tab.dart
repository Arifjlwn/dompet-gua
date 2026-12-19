import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/providers/offline_sync_provider.dart';
import '../../../../core/providers/user_prefs_provider.dart';
import '../../../../core/services/app_update_service.dart';
import '../../../auto_capture/providers/auto_capture_provider.dart';
import '../../../auto_capture/services/bank_notification_parser.dart';
import '../../../monetization/presentation/sheets/pro_plan_sheet.dart';
import '../../../nfc/presentation/nfc_scanner_screen.dart';

class AdminSandboxTab extends ConsumerStatefulWidget {
  const AdminSandboxTab({super.key});

  @override
  ConsumerState<AdminSandboxTab> createState() => _AdminSandboxTabState();
}

class _AdminSandboxTabState extends ConsumerState<AdminSandboxTab> {
  final _simTitleCtrl = TextEditingController(text: 'Transaksi QRIS Berhasil');
  final _simBodyCtrl = TextEditingController(
    text:
        'Pembayaran QRIS sebesar Rp 28.000 di KOPI KENANGAN SUDIRMAN berhasil diproses.',
  );
  String _simPackage = 'com.bca.mybca.omni.android';

  @override
  void dispose() {
    _simTitleCtrl.dispose();
    _simBodyCtrl.dispose();
    super.dispose();
  }

  void _triggerSimulatedNotif() {
    HapticFeedback.mediumImpact();
    final candidate = ref
        .read(autoCaptureProvider.notifier)
        .simulateBankNotification(
          packageName: _simPackage,
          title: _simTitleCtrl.text.trim(),
          body: _simBodyCtrl.text.trim(),
        );
    if (!mounted) return;
    final pal = context.colors;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: candidate != null ? pal.primary : pal.danger,
        content: Text(
          candidate != null
              ? 'Simulasi berhasil! Kartu "${candidate.merchantOrTitle}" siap dicatat di Beranda.'
              : 'Gagal parse nominal pada teks simulasi.',
          style: TextStyle(
            color: candidate != null ? const Color(0xFF090D16) : Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final prefs = ref.watch(userPrefsProvider);
    final syncState = ref.watch(offlineSyncProvider);
    final captureState = ref.watch(autoCaptureProvider);
    final updateInfo = ref.watch(appUpdateProvider).valueOrNull;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      children: [
        // --- SIMULASI ROLE FREE VS PRO ---
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: pal.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: prefs.simulateFreePreview
                  ? pal.warning
                  : pal.primary.withValues(alpha: 0.45),
            ),
            boxShadow: pal.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              LucideIcons.eye,
                              size: 15,
                              color: prefs.simulateFreePreview
                                  ? pal.warning
                                  : pal.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'PREVIEW MODE USER FREE',
                              style: TextStyle(
                                color: prefs.simulateFreePreview
                                    ? pal.warning
                                    : pal.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Uji tampilan paywall & limit Free di HP sendiri tanpa mencabut akses Admin.',
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    activeThumbColor: pal.warning,
                    value: prefs.simulateFreePreview,
                    onChanged: (v) => ref
                        .read(userPrefsProvider.notifier)
                        .setSimulateFreePreview(v),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => ProPlanSheet.show(context),
                      icon: const Icon(LucideIcons.crown, size: 15),
                      label: const Text(
                        'Preview Paywall',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: pal.textPrimary,
                        side: BorderSide(color: pal.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NfcScannerScreen(),
                        ),
                      ),
                      icon: const Icon(LucideIcons.nfc, size: 15),
                      label: const Text(
                        'NFC Deep Dump',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: pal.primary,
                        side: BorderSide(
                          color: pal.primary.withValues(alpha: 0.45),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // --- DIAGNOSTIK SINKRONISASI & UPDATE ---
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: pal.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: pal.border),
            boxShadow: pal.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.activity, size: 15, color: pal.secondary),
                  const SizedBox(width: 6),
                  Text(
                    'DIAGNOSTIK ENGINE LOKAL',
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Antrean Offline Sync: ${syncState.pendingCount} item',
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: syncState.isSyncing
                        ? null
                        : () =>
                              ref.read(offlineSyncProvider.notifier).syncNow(),
                    child: Text(syncState.isSyncing ? 'Syncing...' : 'Sync'),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    updateInfo != null
                        ? 'Update tersedia: Build #${updateInfo.latestBuild}'
                        : 'Versi APK sudah paling baru',
                    style: TextStyle(color: pal.textSecondary, fontSize: 12),
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(appUpdateProvider),
                    child: const Text('Cek Update'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // --- SIMULATOR PARSER BANK ---
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: pal.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: pal.primary.withValues(alpha: 0.45)),
            boxShadow: pal.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.flaskConical, size: 16, color: pal.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'SIMULATOR PARSER BANK & QRIS',
                      style: TextStyle(
                        color: pal.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Uji parser mutasi & share sheet tanpa transaksi uang asli. Hasil muncul di bagian atas Beranda.',
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: BankNotificationParser.debugPresets.map((p) {
                  return InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _simPackage = p.packageName;
                        _simTitleCtrl.text = p.title;
                        _simBodyCtrl.text = p.body;
                      });
                      _triggerSimulatedNotif();
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: pal.surfaceLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: pal.border),
                      ),
                      child: Text(
                        p.label,
                        style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _simTitleCtrl,
                style: TextStyle(color: pal.textPrimary, fontSize: 13),
                decoration: const InputDecoration(
                  labelText: 'Judul Mutasi / Notifikasi',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _simBodyCtrl,
                maxLines: 2,
                style: TextStyle(color: pal.textPrimary, fontSize: 13),
                decoration: const InputDecoration(labelText: 'Isi Teks Mutasi'),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: pal.primary,
                    foregroundColor: const Color(0xFF090D16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _triggerSimulatedNotif,
                  icon: const Icon(LucideIcons.send, size: 16),
                  label: const Text(
                    'Simulasikan Mutasi Masuk',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              if (captureState.lastDebugSummary != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: pal.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: pal.border),
                  ),
                  child: Text(
                    captureState.lastDebugSummary!,
                    style: TextStyle(
                      color: pal.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
