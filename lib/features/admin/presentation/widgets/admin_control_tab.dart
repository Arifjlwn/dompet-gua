import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../auth/models/system_status_model.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../nfc/providers/nfc_provider.dart';
import '../../models/admin_user_model.dart';
import '../../repositories/admin_repository.dart';

class AdminControlTab extends ConsumerStatefulWidget {
  const AdminControlTab({super.key});

  @override
  ConsumerState<AdminControlTab> createState() => _AdminControlTabState();
}

class _AdminControlTabState extends ConsumerState<AdminControlTab> {
  final _titleCtrl = TextEditingController();
  final _msgCtrl = TextEditingController();
  final _termSearchCtrl = TextEditingController();
  bool _isMaintenance = false;
  String _billingMode = 'license';
  bool _enforceProLimits = false;
  bool _initialized = false;
  bool _savingStatus = false;
  bool _savingBilling = false;
  String? _feedback;
  String? _billingFeedback;
  bool _billingFeedbackError = false;

  static const _categories = [
    'Jalan tol',
    'Parkir',
    'Transportasi',
    'Pembayaran',
    'Top Up Saldo',
  ];

  static const _broadcastPresets = [
    (
      label: 'Maintenance',
      maintenance: true,
      title: 'Pemeliharaan Server DompetGua',
      msg:
          'Kami sedang meningkatkan performa server. Aplikasi akan kembali normal dalam beberapa menit.',
    ),
    (
      label: 'Update Baru',
      maintenance: false,
      title: 'Versi Terbaru Sudah Tersedia!',
      msg:
          'Update aplikasi DompetGua sekarang untuk menikmati perbaikan NFC multi-kartu & performa lebih ngebut.',
    ),
    (
      label: 'Promo PRO',
      maintenance: false,
      title: 'Promo Early Bird DompetGua PRO',
      msg:
          'Buka dompet & kartu NFC tanpa batas. Hubungi Admin untuk aktivasi Trial PRO 7 hari gratis!',
    ),
  ];

  static const _billingOptions = [
    (
      mode: 'license',
      label: 'Kode Lisensi (Pre-Play Store)',
      desc:
          'Tampilkan menu Langganan & input kode 1 perangkat. Cocok untuk APK GitHub Releases.',
      icon: Icons.vpn_key_rounded,
    ),
    (
      mode: 'hidden',
      label: 'Nonaktif / Sembunyikan',
      desc:
          'Sembunyikan menu Langganan dari Settings user biasa (Admin tetap bisa preview).',
      icon: Icons.visibility_off_rounded,
    ),
    (
      mode: 'play_billing',
      label: 'Google Play Billing',
      desc:
          'Sembunyikan input kode manual & siapkan tampilan jalur pembayaran Play Store.',
      icon: Icons.storefront_rounded,
    ),
  ];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _msgCtrl.dispose();
    _termSearchCtrl.dispose();
    super.dispose();
  }

  String? _extractPrefixRule(String rawId) {
    final clean = rawId.trim().toUpperCase();
    if (clean.endsWith('*')) return clean;
    final dashIdx = clean.indexOf('-');
    if (dashIdx >= 4) {
      return '${clean.substring(0, dashIdx)}-*';
    }
    return null;
  }

  void _toast(String msg, {bool isError = false}) {
    if (!mounted) return;
    final pal = context.colors;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? pal.danger : pal.primary,
        content: Text(
          msg,
          style: TextStyle(
            color: isError ? Colors.white : const Color(0xFF090D16),
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Future<void> _saveBroadcast(AppStrings tr, {bool clearAll = false}) async {
    setState(() {
      _savingStatus = true;
      _feedback = null;
      if (clearAll) {
        _isMaintenance = false;
        _titleCtrl.clear();
        _msgCtrl.clear();
      }
    });
    try {
      await ref
          .read(adminRepositoryProvider)
          .updateSystemStatus(
            isMaintenance: _isMaintenance,
            bannerTitle: _titleCtrl.text,
            bannerMessage: _msgCtrl.text,
          );
      ref.invalidate(systemStatusProvider);
      if (mounted) {
        setState(() {
          _savingStatus = false;
          _feedback = clearAll ? tr.bannerClearedMsg : tr.broadcastAppliedMsg;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _savingStatus = false;
          _feedback = 'Error: $e';
        });
      }
    }
  }

  Future<void> _saveBillingConfig() async {
    HapticFeedback.lightImpact();
    setState(() {
      _savingBilling = true;
      _billingFeedback = null;
      _billingFeedbackError = false;
    });
    try {
      await ref
          .read(adminRepositoryProvider)
          .updateBillingConfig(
            billingMode: _billingMode,
            enforceProLimits: _enforceProLimits,
          );
      ref.invalidate(systemStatusProvider);
      if (!mounted) return;
      final label = _billingMode == 'license'
          ? 'Kode Lisensi aktif'
          : (_billingMode == 'play_billing'
                ? 'Mode Google Play Billing aktif'
                : 'Menu Langganan disembunyikan dari user');
      setState(() {
        _savingBilling = false;
        _billingFeedback =
            '$label • Limit PRO: ${_enforceProLimits ? "ON" : "OFF"}';
        _billingFeedbackError = false;
      });
      _toast('Pengaturan langganan global berhasil disimpan!');
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        _savingBilling = false;
        _billingFeedback = msg;
        _billingFeedbackError = true;
      });
      _toast(msg, isError: true);
    }
  }

  Future<void> _addTerminalDialog() async {
    final pal = context.colors;
    String rawId = '';
    String rawLabel = '';
    String category = 'Top Up Saldo';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          backgroundColor: pal.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Tambah Aturan Terminal / Prefix',
            style: TextStyle(
              color: pal.textPrimary,
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  initialValue: rawId,
                  autofocus: true,
                  onChanged: (v) => rawId = v,
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontFamily: 'monospace',
                    fontSize: 13,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'ID Terminal / Prefix',
                    hintText: 'Contoh: 29010100-*',
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Akhiri dengan "-*" untuk mencocokkan semua ID yang berawalan sama.',
                  style: TextStyle(color: pal.textSecondary, fontSize: 10.5),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  initialValue: rawLabel,
                  onChanged: (v) => rawLabel = v,
                  style: TextStyle(color: pal.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Nama Lokasi / Merchant',
                    hintText: 'Contoh: GOPAY / Gerbang Tol',
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _categories.map((cat) {
                    return ChoiceChip(
                      label: Text(cat, style: const TextStyle(fontSize: 11)),
                      selected: category == cat,
                      onSelected: (_) => setDState(() => category = cat),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    final cleanId = rawId.trim().toUpperCase();
    final cleanLabel = rawLabel.trim();

    if (saved == true && cleanId.isNotEmpty && cleanLabel.isNotEmpty) {
      try {
        await ref
            .read(adminRepositoryProvider)
            .upsertNfcTerminal(
              terminalId: cleanId,
              label: cleanLabel,
              category: category,
            );
        ref.invalidate(adminTerminalsProvider);
        await ref.read(nfcProvider.notifier).refreshTerminalDirectory();
        _toast('Aturan "$cleanId" berhasil disimpan!');
      } catch (e) {
        _toast('Gagal menyimpan: $e', isError: true);
      }
    }
  }

  Future<void> _editTerminalDialog(
    AdminNfcTerminalModel item,
    List<AdminNfcTerminalModel> allItems,
  ) async {
    final pal = context.colors;
    String newLabel = item.label;
    String category = _categories.contains(item.category)
        ? item.category
        : 'Pembayaran';

    final isAlreadyPrefix = item.terminalId.trim().endsWith('*');
    final prefixRule = _extractPrefixRule(item.terminalId);
    bool convertToPrefix = isAlreadyPrefix;
    bool mergeDuplicates = true;

    final matchPrefix = prefixRule != null
        ? prefixRule.substring(0, prefixRule.length - 1)
        : '';
    final duplicates = (prefixRule != null && !isAlreadyPrefix)
        ? allItems
              .where(
                (x) =>
                    x.terminalId.trim().toUpperCase() != prefixRule &&
                    x.terminalId.trim().toUpperCase().startsWith(matchPrefix),
              )
              .toList()
        : <AdminNfcTerminalModel>[];

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          backgroundColor: pal.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            isAlreadyPrefix ? 'Edit Aturan Prefix NFC' : 'Edit Terminal NFC',
            style: TextStyle(
              color: pal.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ID: ${convertToPrefix && prefixRule != null ? prefixRule : item.terminalId}',
                  style: TextStyle(
                    color: convertToPrefix ? pal.primary : pal.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  initialValue: newLabel,
                  autofocus: true,
                  onChanged: (v) => newLabel = v,
                  style: TextStyle(color: pal.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Nama Lokasi / Merchant',
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _categories.map((cat) {
                    return ChoiceChip(
                      label: Text(cat, style: const TextStyle(fontSize: 11)),
                      selected: category == cat,
                      onSelected: (_) => setDState(() => category = cat),
                    );
                  }).toList(),
                ),
                if (!isAlreadyPrefix && prefixRule != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: pal.surfaceLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: convertToPrefix ? pal.primary : pal.border,
                      ),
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
                                  Text(
                                    'Jadikan Aturan Prefix ($prefixRule)',
                                    style: TextStyle(
                                      color: pal.textPrimary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Cocokkan semua transaksi dengan awalan yang sama.',
                                    style: TextStyle(
                                      color: pal.textSecondary,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              activeThumbColor: pal.primary,
                              value: convertToPrefix,
                              onChanged: (v) =>
                                  setDState(() => convertToPrefix = v),
                            ),
                          ],
                        ),
                        if (convertToPrefix && duplicates.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          InkWell(
                            onTap: () => setDState(
                              () => mergeDuplicates = !mergeDuplicates,
                            ),
                            child: Row(
                              children: [
                                Checkbox(
                                  value: mergeDuplicates,
                                  visualDensity: VisualDensity.compact,
                                  activeColor: pal.primary,
                                  onChanged: (v) => setDState(
                                    () => mergeDuplicates = v ?? true,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    'Lebur & hapus ${duplicates.length} entri lama berawalan $matchPrefix',
                                    style: TextStyle(
                                      color: pal.warning,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    final cleanLabel = newLabel.trim();

    if (saved == true && cleanLabel.isNotEmpty) {
      try {
        final repo = ref.read(adminRepositoryProvider);
        final targetId = (convertToPrefix && prefixRule != null)
            ? prefixRule
            : item.terminalId;

        await repo.upsertNfcTerminal(
          terminalId: targetId,
          label: cleanLabel,
          category: category,
        );

        int cleaned = 0;
        if (!isAlreadyPrefix && convertToPrefix && mergeDuplicates) {
          for (final dup in duplicates) {
            await repo.deleteNfcTerminal(dup.terminalId);
            cleaned++;
          }
        }

        ref.invalidate(adminTerminalsProvider);
        await ref.read(nfcProvider.notifier).refreshTerminalDirectory();

        if (cleaned > 0) {
          _toast(
            'Aturan $targetId aktif! $cleaned entri duplikat berhasil dilebur.',
          );
        } else {
          _toast('Terminal $targetId berhasil diperbarui!');
        }
      } catch (e) {
        _toast('Gagal update terminal: $e', isError: true);
      }
    }
  }

  Future<void> _deleteTerminal(AdminNfcTerminalModel item) async {
    try {
      await ref
          .read(adminRepositoryProvider)
          .deleteNfcTerminal(item.terminalId);
      ref.invalidate(adminTerminalsProvider);
      await ref.read(nfcProvider.notifier).refreshTerminalDirectory();
      _toast('Terminal "${item.label}" dihapus.');
    } catch (e) {
      _toast('Gagal menghapus: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final sysStatus = ref.watch(systemStatusProvider).valueOrNull;
    final terminalsAsync = ref.watch(adminTerminalsProvider);

    if (!_initialized && sysStatus != null) {
      _isMaintenance = sysStatus.isMaintenance;
      _titleCtrl.text = sysStatus.bannerTitle;
      _msgCtrl.text = sysStatus.bannerMessage;
      _billingMode = sysStatus.billingMode;
      _enforceProLimits = sysStatus.enforceProLimits;
      _initialized = true;
    }

    final billingBadgeColor = _billingMode == 'license'
        ? pal.primary
        : (_billingMode == 'play_billing' ? pal.secondary : pal.warning);
    final billingBadgeText = _billingMode == 'license'
        ? 'LICENSE'
        : (_billingMode == 'play_billing' ? 'PLAY BILLING' : 'HIDDEN');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      children: [
        // --- MAINTENANCE & BROADCAST ---
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: pal.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _isMaintenance ? pal.danger : pal.border),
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
                        Text(
                          tr.globalMaintenanceHeader,
                          style: TextStyle(
                            color: _isMaintenance ? pal.danger : pal.warning,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          tr.globalMaintenanceSub,
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    activeThumbColor: pal.danger,
                    value: _isMaintenance,
                    onChanged: (v) => setState(() => _isMaintenance = v),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'TEMPLATE CEPAT 1-TAP',
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _broadcastPresets.map((p) {
                  return InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _isMaintenance = p.maintenance;
                        _titleCtrl.text = p.title;
                        _msgCtrl.text = p.msg;
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: pal.surfaceLight,
                        borderRadius: BorderRadius.circular(8),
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
                controller: _titleCtrl,
                style: TextStyle(color: pal.textPrimary),
                decoration: InputDecoration(
                  labelText: tr.announcementTitleLabel,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _msgCtrl,
                maxLines: 2,
                style: TextStyle(color: pal.textPrimary),
                decoration: InputDecoration(
                  labelText: tr.announcementBodyLabel,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: pal.primary,
                    foregroundColor: const Color(0xFF090D16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _savingStatus ? null : () => _saveBroadcast(tr),
                  child: Text(
                    _savingStatus ? tr.savingText : tr.applyBroadcastBtn,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 40,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: pal.textSecondary,
                    side: BorderSide(color: pal.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _savingStatus
                      ? null
                      : () => _saveBroadcast(tr, clearAll: true),
                  child: Text(
                    tr.clearBannerBtn,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (_feedback != null) ...[
                const SizedBox(height: 8),
                Text(
                  _feedback!,
                  style: TextStyle(color: pal.primary, fontSize: 11),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // --- KONTROL LANGGANAN & MONETISASI GLOBAL ---
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: pal.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: billingBadgeColor.withValues(alpha: 0.45),
            ),
            boxShadow: pal.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.crown, size: 16, color: billingBadgeColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'KONTROL LANGGANAN & MONETISASI',
                      style: TextStyle(
                        color: pal.textPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: billingBadgeColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      billingBadgeText,
                      style: TextStyle(
                        color: billingBadgeColor,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                'Atur visibilitas menu Langganan di Settings user tanpa build ulang APK.',
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 11,
                  height: 1.35,
                ),
              ),
              if (SystemStatusModel.isPlayStoreBuild) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: pal.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: pal.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        LucideIcons.shieldAlert,
                        size: 15,
                        color: pal.warning,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Build ini dikompilasi dengan STORE_CHANNEL=play_store. Mode Kode Lisensi otomatis terkunci mati di perangkat ini.',
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 10.5,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              ..._billingOptions.map((opt) {
                final selected = _billingMode == opt.mode;
                final accent = opt.mode == 'license'
                    ? pal.primary
                    : (opt.mode == 'play_billing'
                          ? pal.secondary
                          : pal.warning);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: _savingBilling
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            setState(() => _billingMode = opt.mode);
                          },
                    borderRadius: BorderRadius.circular(14),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: selected
                            ? accent.withValues(alpha: 0.12)
                            : pal.surfaceLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected ? accent : pal.border,
                          width: selected ? 1.4 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(opt.icon, size: 17, color: accent),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  opt.label,
                                  style: TextStyle(
                                    color: pal.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  opt.desc,
                                  style: TextStyle(
                                    color: pal.textSecondary,
                                    fontSize: 10.5,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            selected
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            size: 19,
                            color: selected ? accent : pal.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _enforceProLimits
                        ? pal.primary.withValues(alpha: 0.45)
                        : pal.border,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kunci Batas Free vs PRO',
                            style: TextStyle(
                              color: pal.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Flag global (enforce_pro_limits) di Supabase untuk membatasi dompet/cicilan saat fitur gate sudah dipasang.',
                            style: TextStyle(
                              color: pal.textSecondary,
                              fontSize: 10,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      activeThumbColor: pal.primary,
                      value: _enforceProLimits,
                      onChanged: _savingBilling
                          ? null
                          : (v) {
                              HapticFeedback.selectionClick();
                              setState(() => _enforceProLimits = v);
                            },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: pal.primary,
                    foregroundColor: const Color(0xFF090D16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _savingBilling ? null : _saveBillingConfig,
                  child: Text(
                    _savingBilling
                        ? tr.savingText
                        : 'Simpan Pengaturan Langganan',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              if (_billingFeedback != null) ...[
                const SizedBox(height: 8),
                Text(
                  _billingFeedback!,
                  style: TextStyle(
                    color: _billingFeedbackError ? pal.danger : pal.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // --- MODERASI DIREKTORI TERMINAL NFC ---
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(LucideIcons.nfc, size: 16, color: pal.primary),
                      const SizedBox(width: 8),
                      Text(
                        'MODERASI TERMINAL NFC',
                        style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: _addTerminalDialog,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: pal.primary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.add_rounded,
                                size: 13,
                                color: pal.primary,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                'Aturan',
                                style: TextStyle(
                                  color: pal.primary,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => ref.invalidate(adminTerminalsProvider),
                        icon: Icon(
                          LucideIcons.refreshCw,
                          size: 15,
                          color: pal.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Text(
                'Ketuk edit pada terminal untuk mengubahnya jadi aturan Prefix (XXXXXXXX-*) agar ID acak di belakang otomatis tergabung.',
                style: TextStyle(color: pal.textSecondary, fontSize: 11),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _termSearchCtrl,
                onChanged: (_) => setState(() {}),
                style: TextStyle(color: pal.textPrimary, fontSize: 12.5),
                decoration: InputDecoration(
                  hintText: 'Cari ID terminal atau nama lokasi...',
                  prefixIcon: Icon(
                    LucideIcons.search,
                    size: 16,
                    color: pal.textSecondary,
                  ),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              terminalsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Text(
                  'Gagal memuat terminal: $e',
                  style: TextStyle(color: pal.danger, fontSize: 11),
                ),
                data: (items) {
                  final q = _termSearchCtrl.text.trim().toLowerCase();
                  final list =
                      items.where((t) {
                        if (q.isEmpty) return true;
                        return t.terminalId.toLowerCase().contains(q) ||
                            t.label.toLowerCase().contains(q) ||
                            t.category.toLowerCase().contains(q);
                      }).toList()..sort((a, b) {
                        final aWild = a.terminalId.endsWith('*') ? 0 : 1;
                        final bWild = b.terminalId.endsWith('*') ? 0 : 1;
                        return aWild.compareTo(bWild);
                      });

                  if (list.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Belum ada terminal NFC tersimpan.',
                        style: TextStyle(
                          color: pal.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: list.take(40).map((t) {
                      final isPrefix = t.terminalId.trim().endsWith('*');
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: pal.surfaceLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isPrefix
                                ? pal.primary.withValues(alpha: 0.45)
                                : pal.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          t.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: pal.textPrimary,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      if (isPrefix) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: pal.primary.withValues(
                                              alpha: 0.16,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              5,
                                            ),
                                          ),
                                          child: Text(
                                            'PREFIX',
                                            style: TextStyle(
                                              color: pal.primary,
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    '${t.terminalId} • ${t.category}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isPrefix
                                          ? pal.primary.withValues(alpha: 0.85)
                                          : pal.textSecondary,
                                      fontSize: 10,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _editTerminalDialog(t, items),
                              icon: Icon(
                                LucideIcons.pencil,
                                size: 15,
                                color: pal.primary,
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _deleteTerminal(t),
                              icon: Icon(
                                LucideIcons.trash2,
                                size: 15,
                                color: pal.danger,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
