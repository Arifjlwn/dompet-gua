import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../models/admin_license_model.dart';
import '../../repositories/admin_repository.dart';

class AdminLicensesTab extends ConsumerStatefulWidget {
  const AdminLicensesTab({super.key});

  @override
  ConsumerState<AdminLicensesTab> createState() => _AdminLicensesTabState();
}

class _AdminLicensesTabState extends ConsumerState<AdminLicensesTab> {
  final _searchCtrl = TextEditingController();
  String _filter = 'all'; // 'all' | 'active' | 'unused' | 'expired' | 'revoked'
  bool _isActionBusy = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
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

  Future<void> _copyText(String value, String label) async {
    HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: value));
    _toast('$label disalin ke clipboard.');
  }

  Future<void> _openGenerateDialog() async {
    HapticFeedback.selectionClick();
    final created = await showDialog<List<AdminProLicenseModel>>(
      context: context,
      builder: (_) => const _GenerateLicenseDialog(),
    );

    if (created != null && created.isNotEmpty) {
      ref.invalidate(adminLicensesProvider);
      final joinedCodes = created.map((e) => e.code).join('\n');
      await Clipboard.setData(ClipboardData(text: joinedCodes));
      if (!mounted) return;
      _toast('${created.length} kode dibuat & langsung disalin ke clipboard!');
    }
  }

  Future<void> _forceUnbind(AdminProLicenseModel item) async {
    HapticFeedback.selectionClick();
    final pal = context.colors;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Force Unbind Perangkat?',
          style: TextStyle(
            color: pal.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          'Lepas ikatan ${item.code} dari ${item.boundDeviceName ?? 'perangkat aktif'}? Kuota pindah 30 hari kode ini juga akan di-reset.',
          style: TextStyle(color: pal.textSecondary, fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: pal.warning,
              foregroundColor: const Color(0xFF090D16),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Lepas Paksa',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _isActionBusy = true);
    try {
      final msg = await ref
          .read(adminRepositoryProvider)
          .forceUnbindLicense(item.code);
      ref.invalidate(adminLicensesProvider);
      _toast(msg);
    } catch (e) {
      _toast('$e', isError: true);
    } finally {
      if (mounted) setState(() => _isActionBusy = false);
    }
  }

  Future<void> _toggleRevoke(AdminProLicenseModel item) async {
    HapticFeedback.selectionClick();
    final pal = context.colors;
    final targetRevoke = !item.isRevoked;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          targetRevoke ? 'Revoke Kode Lisensi?' : 'Aktifkan Kembali Kode?',
          style: TextStyle(
            color: pal.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          targetRevoke
              ? 'Kode ${item.code} akan dinonaktifkan dan perangkat yang memakainya otomatis turun ke Free saat sinkronisasi berikutnya.'
              : 'Kode ${item.code} akan kembali bisa digunakan.',
          style: TextStyle(color: pal.textSecondary, fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: targetRevoke ? pal.danger : pal.primary,
              foregroundColor: targetRevoke
                  ? Colors.white
                  : const Color(0xFF090D16),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              targetRevoke ? 'Revoke' : 'Aktifkan',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _isActionBusy = true);
    try {
      final msg = await ref
          .read(adminRepositoryProvider)
          .setLicenseRevoked(code: item.code, revoked: targetRevoke);
      ref.invalidate(adminLicensesProvider);
      _toast(msg);
    } catch (e) {
      _toast('$e', isError: true);
    } finally {
      if (mounted) setState(() => _isActionBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final asyncLicenses = ref.watch(adminLicensesProvider);
    final licenses = asyncLicenses.valueOrNull;

    if (licenses == null) {
      if (asyncLicenses.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Gagal memuat lisensi: ${asyncLicenses.error}\n\nPastikan SQL RPC admin_list_pro_licenses sudah dijalankan di Supabase.',
                textAlign: TextAlign.center,
                style: TextStyle(color: pal.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => ref.invalidate(adminLicensesProvider),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final activeCount = licenses
        .where((e) => e.status == 'active' && !e.isExpired)
        .length;
    final unusedCount = licenses.where((e) => e.status == 'unused').length;
    final expiredCount = licenses
        .where((e) => !e.isRevoked && e.isExpired)
        .length;
    final revokedCount = licenses.where((e) => e.isRevoked).length;

    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = licenses.where((item) {
      if (_filter == 'active' && (item.status != 'active' || item.isExpired)) {
        return false;
      }
      if (_filter == 'unused' && item.status != 'unused') return false;
      if (_filter == 'expired' && (item.isRevoked || !item.isExpired)) {
        return false;
      }
      if (_filter == 'revoked' && !item.isRevoked) return false;

      if (q.isEmpty) return true;
      return item.code.toLowerCase().contains(q) ||
          (item.boundDeviceName ?? '').toLowerCase().contains(q) ||
          (item.note ?? '').toLowerCase().contains(q);
    }).toList();

    final dateFmt = DateFormat('dd MMM yyyy');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      children: [
        if (asyncLicenses.isRefreshing || _isActionBusy)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: LinearProgressIndicator(
              minHeight: 2,
              backgroundColor: pal.surfaceLight,
              valueColor: AlwaysStoppedAnimation<Color>(pal.primary),
            ),
          ),

        Row(
          children: [
            _miniStat(pal, 'TOTAL', '${licenses.length}', pal.textPrimary),
            const SizedBox(width: 8),
            _miniStat(pal, 'AKTIF', '$activeCount', pal.primary),
            const SizedBox(width: 8),
            _miniStat(pal, 'BELUM', '$unusedCount', pal.secondary),
            const SizedBox(width: 8),
            _miniStat(pal, 'REVOKED', '$revokedCount', pal.danger),
          ],
        ),
        const SizedBox(height: 12),

        SizedBox(
          width: double.infinity,
          height: 44,
          child: ElevatedButton.icon(
            onPressed: _isActionBusy ? null : _openGenerateDialog,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text(
              'Buat Kode Lisensi Baru',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: pal.primary,
              foregroundColor: const Color(0xFF090D16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        TextField(
          controller: _searchCtrl,
          onChanged: (_) => setState(() {}),
          style: TextStyle(color: pal.textPrimary, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Cari kode, nama HP, atau catatan...',
            prefixIcon: Icon(LucideIcons.search, size: 17, color: pal.primary),
            suffixIcon: q.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() {});
                    },
                    icon: const Icon(LucideIcons.x, size: 16),
                  )
                : null,
            isDense: true,
          ),
        ),
        const SizedBox(height: 10),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _filterChip(pal, 'all', 'Semua (${licenses.length})'),
              _filterChip(pal, 'active', 'Aktif ($activeCount)'),
              _filterChip(pal, 'unused', 'Belum Dipakai ($unusedCount)'),
              _filterChip(pal, 'expired', 'Expired ($expiredCount)'),
              _filterChip(pal, 'revoked', 'Revoked ($revokedCount)'),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: pal.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: pal.border),
            ),
            child: Center(
              child: Text(
                'Belum ada kode lisensi yang cocok dengan filter ini.',
                style: TextStyle(color: pal.textSecondary, fontSize: 12),
              ),
            ),
          )
        else
          ...filtered.map((item) {
            final statusColor = item.isRevoked
                ? pal.danger
                : item.isExpired
                ? pal.warning
                : item.status == 'active'
                ? pal.primary
                : pal.secondary;
            final statusLabel = item.isRevoked
                ? 'REVOKED'
                : item.isExpired
                ? 'EXPIRED'
                : item.status == 'active'
                ? 'AKTIF'
                : 'BELUM DIPAKAI';

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: pal.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: item.isRevoked
                      ? pal.danger.withValues(alpha: 0.35)
                      : (item.status == 'active' && !item.isExpired
                            ? pal.primary.withValues(alpha: 0.35)
                            : pal.border),
                ),
                boxShadow: pal.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.code,
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Salin kode',
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(6),
                        onPressed: () => _copyText(item.code, 'Kode'),
                        icon: Icon(
                          LucideIcons.copy,
                          size: 16,
                          color: pal.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _badge(statusLabel, statusColor),
                      _badge(item.durationLabel, pal.textSecondary),
                      if (item.unbindCount > 0)
                        _badge('Pindah: ${item.unbindCount}x', pal.warning),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (item.isBound)
                    Text(
                      'Perangkat: ${item.boundDeviceName ?? item.boundDeviceId}',
                      style: TextStyle(
                        color: pal.textPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (item.expiresAt != null)
                    Text(
                      item.isExpired
                          ? 'Kedaluwarsa: ${dateFmt.format(item.expiresAt!.toLocal())}'
                          : 'Berlaku s/d: ${dateFmt.format(item.expiresAt!.toLocal())} (${item.remainingDays != null && item.remainingDays! <= 0 ? '<1' : item.remainingDays} hari)',
                      style: TextStyle(
                        color: item.isExpired ? pal.warning : pal.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  if (item.note != null && item.note!.trim().isNotEmpty)
                    Text(
                      'Catatan: ${item.note}',
                      style: TextStyle(color: pal.textSecondary, fontSize: 11),
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (item.isBound) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isActionBusy
                                ? null
                                : () => _forceUnbind(item),
                            icon: const Icon(Icons.link_off_rounded, size: 15),
                            label: const Text(
                              'Force Unbind',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: pal.warning,
                              side: BorderSide(
                                color: pal.warning.withValues(alpha: 0.45),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isActionBusy
                              ? null
                              : () => _toggleRevoke(item),
                          icon: Icon(
                            item.isRevoked
                                ? Icons.check_circle_outline_rounded
                                : Icons.block_rounded,
                            size: 15,
                          ),
                          label: Text(
                            item.isRevoked ? 'Aktifkan' : 'Revoke',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: item.isRevoked
                                ? pal.primary
                                : pal.danger,
                            side: BorderSide(
                              color: (item.isRevoked ? pal.primary : pal.danger)
                                  .withValues(alpha: 0.45),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 9),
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
            );
          }),
      ],
    );
  }

  Widget _miniStat(AppPalette pal, String label, String val, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: pal.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: pal.border),
          boxShadow: pal.cardShadow,
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: pal.textSecondary,
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              val,
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(AppPalette pal, String key, String label) {
    final active = _filter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _filter = key);
        },
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: active ? pal.primary.withValues(alpha: 0.16) : pal.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: active ? pal.primary : pal.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? pal.primary : pal.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _GenerateLicenseDialog extends ConsumerStatefulWidget {
  const _GenerateLicenseDialog();

  @override
  ConsumerState<_GenerateLicenseDialog> createState() =>
      _GenerateLicenseDialogState();
}

class _GenerateLicenseDialogState
    extends ConsumerState<_GenerateLicenseDialog> {
  final _noteCtrl = TextEditingController();
  int? _selectedDuration = 30;
  int _selectedCount = 1;
  bool _submitting = false;
  String? _errorMsg;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    HapticFeedback.lightImpact();
    setState(() {
      _submitting = true;
      _errorMsg = null;
    });
    try {
      final list = await ref
          .read(adminRepositoryProvider)
          .createProLicenses(
            count: _selectedCount,
            durationDays: _selectedDuration,
            note: _noteCtrl.text,
          );
      if (!mounted) return;
      Navigator.pop(context, list);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMsg = 'Gagal membuat kode: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final durations = <({String label, int? days})>[
      (label: '7h Trial', days: 7),
      (label: '30h Bulanan', days: 30),
      (label: '365h Tahunan', days: 365),
      (label: 'Lifetime', days: null),
    ];

    return AlertDialog(
      backgroundColor: pal.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Buat Kode Lisensi PRO',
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
              'Durasi Paket',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: pal.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: durations.map((d) {
                return _dialogChip(
                  pal: pal,
                  label: d.label,
                  active: _selectedDuration == d.days,
                  disabled: _submitting,
                  onTap: () => setState(() => _selectedDuration = d.days),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Text(
              'Jumlah Kode',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: pal.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [1, 3, 5, 10].map((qty) {
                return _dialogChip(
                  pal: pal,
                  label: '$qty',
                  active: _selectedCount == qty,
                  disabled: _submitting,
                  onTap: () => setState(() => _selectedCount = qty),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _noteCtrl,
              enabled: !_submitting,
              style: TextStyle(color: pal.textPrimary, fontSize: 13),
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                hintText: 'Mis. Order WA @budi / Early Bird',
                isDense: true,
              ),
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMsg!,
                style: TextStyle(color: pal.danger, fontSize: 11.5),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: pal.primary,
            foregroundColor: const Color(0xFF090D16),
          ),
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF090D16),
                  ),
                )
              : const Text(
                  'Generate',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
        ),
      ],
    );
  }

  Widget _dialogChip({
    required AppPalette pal,
    required String label,
    required bool active,
    required bool disabled,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: disabled
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap();
            },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: active
              ? pal.primary.withValues(alpha: 0.16)
              : pal.surfaceLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? pal.primary : pal.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? pal.primary : pal.textSecondary,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
