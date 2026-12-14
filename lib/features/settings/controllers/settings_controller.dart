import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/providers/offline_sync_provider.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../installments/providers/installment_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/app_settings_model.dart';
import '../providers/settings_provider.dart';

String _buildCsvInIsolate(List<List<String>> rows) {
  final buffer = StringBuffer();
  buffer.writeln('Tanggal,Dompet,Tipe,Nominal,Catatan');
  for (final r in rows) {
    final dateStr = r[0];
    final wName = r[1].replaceAll(',', ' ');
    final type = r[2];
    final amount = r[3];
    final note = r[4].replaceAll(',', ' ').replaceAll('\n', ' ');
    buffer.writeln('$dateStr,$wName,$type,$amount,$note');
  }
  return buffer.toString();
}

class SettingsController {
  final WidgetRef ref;
  const SettingsController(this.ref);

  Future<String> saveAll({
    required AppSettingsModel current,
    required String fullName,
    required bool isOjol,
    required String paydayRaw,
    required String ojolPctRaw,
    required String reminderRaw,
    required String emailsRaw,
    required int weeklyDivider,
  }) async {
    final prefs = ref.read(userPrefsProvider);
    final payday =
        (int.tryParse(paydayRaw.trim()) ?? current.paydayDate).clamp(1, 31);
    final pct = (double.tryParse(ojolPctRaw.trim().replaceAll(',', '.')) ??
            current.sideIncomeTargetPct)
        .clamp(0.0, 500.0);
    final reminder =
        (int.tryParse(reminderRaw.trim()) ?? current.reminderDaysBefore)
            .clamp(1, 30);
    final emails = emailsRaw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    await ref.read(userPrefsProvider.notifier).updateProfile(
          fullName: fullName.trim().isEmpty
              ? 'Pengguna DompetGua'
              : fullName.trim(),
          isOjol: isOjol,
          languageCode: prefs.languageCode,
          currencyCode: prefs.currencyCode,
          themeMode: prefs.themeMode,
        );

    final updated = AppSettingsModel(
      id: current.id,
      paydayDate: payday,
      sideIncomeTargetPct: pct,
      weeklyDivider: weeklyDivider,
      reminderDaysBefore: reminder,
      reportEmails: emails,
    );

    await ref.read(settingsProvider.notifier).save(updated);

    final isGuest = ref.read(userPrefsProvider).isGuestMode;
    final pending = ref.read(offlineSyncProvider).pendingCount;
    if (isGuest) return 'Pengaturan tersimpan di memori HP!';
    if (pending > 0) {
      return 'Tersimpan offline! Akan otomatis disinkronkan saat internet aktif.';
    }
    return 'Semua pengaturan berhasil disimpan ke Cloud!';
  }

  Future<String> sendMonthlyReportNow() async {
    if (ref.read(userPrefsProvider).isGuestMode) {
      throw Exception(
        'Masuk dengan Google terlebih dahulu untuk mengirim laporan email.',
      );
    }
    final res = await Supabase.instance.client.functions.invoke(
      'send-monthly-report',
    );
    final data = res.data;
    if (data is Map && data['error'] != null) {
      throw Exception(data['error'].toString());
    }
    final sentTo = (data is Map && data['sent_to'] is List)
        ? (data['sent_to'] as List).join(', ')
        : 'email terdaftar';
    return 'Laporan berhasil dikirim ke $sentTo!';
  }

  Future<void> connectGoogleFromGuest() async {
    await ref.read(userPrefsProvider.notifier).exitGuestForLogin();
    await ref.read(authRepositoryProvider).signInWithGoogle();
  }

  Future<void> signOutAndClear() async {
    await ref.read(authRepositoryProvider).signOut();
    await ref.read(userPrefsProvider.notifier).resetOnSignOut();
    ref.invalidate(walletsProvider);
    ref.invalidate(transactionsProvider);
    ref.invalidate(installmentsProvider);
    ref.invalidate(settingsProvider);
  }

  Future<String?> exportCsvToClipboard() async {
    final txs = ref.read(transactionsProvider).valueOrNull ?? [];
    if (txs.isEmpty) return null;

    final wallets = ref.read(walletsProvider).valueOrNull ?? [];
    final walletMap = {for (final w in wallets) w.id: w.name};
    final fmt = DateFormat('yyyy-MM-dd HH:mm');

    final serializedRows = [
      for (final t in txs)
        [
          fmt.format(t.createdAt.toLocal()),
          walletMap[t.walletId] ?? 'Dompet',
          t.type,
          '${t.amount}',
          t.note,
        ],
    ];

    final csvString = await compute(_buildCsvInIsolate, serializedRows);
    await Clipboard.setData(ClipboardData(text: csvString));
    return '${txs.length} transaksi disalin ke clipboard (format CSV)!';
  }

  Future<void> resetTransactions() async {
    if (!ref.read(userPrefsProvider).isGuestMode) {
      await Supabase.instance.client
          .from('transactions')
          .delete()
          .neq('id', '00000000-0000-0000-0000-000000000000');
    }
    ref.invalidate(transactionsProvider);
  }
}