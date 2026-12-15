import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auto_capture/providers/auto_capture_provider.dart';
import '../../auto_capture/services/bank_notification_parser.dart';
import '../repositories/admin_repository.dart';
import 'widgets/user_world_map_card.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  final _titleCtrl = TextEditingController();
  final _msgCtrl = TextEditingController();
  final _simTitleCtrl = TextEditingController(text: 'Transaksi QRIS Berhasil');
  final _simBodyCtrl = TextEditingController(
    text: 'Pembayaran QRIS sebesar Rp 28.000 di KOPI KENANGAN SUDIRMAN berhasil diproses.',
  );
  String _simPackage = 'com.bca.mybca.omni.android';
  bool _isMaintenance = false;
  bool _initialized = false;
  bool _savingStatus = false;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(autoCaptureProvider.notifier).refreshPermission();
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _msgCtrl.dispose();
    _simTitleCtrl.dispose();
    _simBodyCtrl.dispose();
    super.dispose();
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
      await ref.read(adminRepositoryProvider).updateSystemStatus(
            isMaintenance: _isMaintenance,
            bannerTitle: _titleCtrl.text,
            bannerMessage: _msgCtrl.text,
          );
      ref.invalidate(systemStatusProvider);
      if (mounted) {
        setState(() {
          _savingStatus = false;
          _feedback =
              clearAll ? tr.bannerClearedMsg : tr.broadcastAppliedMsg;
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

  void _triggerSimulatedNotif() {
    HapticFeedback.mediumImpact();
    ref.read(autoCaptureProvider.notifier).simulateBankNotification(
          packageName: _simPackage,
          title: _simTitleCtrl.text.trim(),
          body: _simBodyCtrl.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final usersAsync = ref.watch(adminUsersProvider);
    final sysStatus = ref.watch(systemStatusProvider).valueOrNull;
    final captureState = ref.watch(autoCaptureProvider);
    final fmt = DateFormat('dd MMM, HH:mm');

    if (!_initialized && sysStatus != null) {
      _isMaintenance = sysStatus.isMaintenance;
      _titleCtrl.text = sysStatus.bannerTitle;
      _msgCtrl.text = sysStatus.bannerMessage;
      _initialized = true;
    }

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Text(tr.adminCenterTitle,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            onPressed: () {
              ref.invalidate(adminUsersProvider);
              ref.invalidate(systemStatusProvider);
              ref.read(autoCaptureProvider.notifier).refreshPermission();
            },
            icon: Icon(Icons.refresh_rounded, color: pal.primary),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: usersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (users) {
              final ojolUsers = users.where((u) => u.isOjol).length;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                children: [
                  Row(
                    children: [
                      _statBox(
                          pal, tr.totalUsersHeader, '${users.length}', pal.primary),
                      const SizedBox(width: 10),
                      _statBox(pal, tr.ojolPartnersHeader, '$ojolUsers',
                          pal.secondary),
                    ],
                  ),
                  const SizedBox(height: 14),
                  UserWorldMapCard(users: users),
                  const SizedBox(height: 14),

                  // --- PANEL DEBUG & SIMULATOR NOTIFIKASI BANK (KHUSUS ADMIN) ---
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: pal.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: pal.primary.withValues(alpha: 0.45),
                      ),
                      boxShadow: pal.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              LucideIcons.flaskConical,
                              size: 16,
                              color: pal.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'DEBUG & SIMULATOR NOTIFIKASI BANK (ADMIN)',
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
                          'Uji parser auto-catat tanpa perlu transaksi uang asli. Hasil simulasi langsung muncul sebagai kartu konfirmasi di Beranda.',
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 11,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: pal.surfaceLight,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: pal.border),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                captureState.hasAndroidPermission
                                    ? LucideIcons.checkCircle2
                                    : LucideIcons.shieldAlert,
                                size: 16,
                                color: captureState.hasAndroidPermission
                                    ? pal.primary
                                    : pal.warning,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  captureState.hasAndroidPermission
                                      ? 'Izin Listener Notifikasi Android: AKTIF'
                                      : 'Izin Listener Notifikasi Android: BELUM AKTIF',
                                  style: TextStyle(
                                    color: pal.textPrimary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => ref
                                    .read(autoCaptureProvider.notifier)
                                    .openAndroidPermissionSettings(),
                                child: Text(
                                  'Buka Izin',
                                  style: TextStyle(
                                    color: pal.primary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'PRESET NOTIFIKASI 1-TAP',
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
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
                            labelText: 'Judul Notifikasi Bank / E-Wallet',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _simBodyCtrl,
                          maxLines: 2,
                          style: TextStyle(color: pal.textPrimary, fontSize: 13),
                          decoration: const InputDecoration(
                            labelText: 'Isi Teks Notifikasi',
                          ),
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
                              'Simulasikan Notifikasi Masuk',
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
                  const SizedBox(height: 14),

                  // --- MAINTENANCE & BROADCAST ---
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: pal.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: _isMaintenance ? pal.danger : pal.border,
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
                                  Text(
                                    tr.globalMaintenanceHeader,
                                    style: TextStyle(
                                      color: pal.warning,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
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
                              onChanged: (v) =>
                                  setState(() => _isMaintenance = v),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _titleCtrl,
                          style: TextStyle(color: pal.textPrimary),
                          decoration:
                              InputDecoration(labelText: tr.announcementTitleLabel),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _msgCtrl,
                          maxLines: 2,
                          style: TextStyle(color: pal.textPrimary),
                          decoration:
                              InputDecoration(labelText: tr.announcementBodyLabel),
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
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _savingStatus
                                ? null
                                : () => _saveBroadcast(tr),
                            child: Text(
                              _savingStatus
                                  ? tr.savingText
                                  : tr.applyBroadcastBtn,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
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
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _savingStatus
                                ? null
                                : () => _saveBroadcast(tr, clearAll: true),
                            child: Text(
                              tr.clearBannerBtn,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700),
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
                  Text(
                    '${tr.registeredUsersHeader} (${users.length})',
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...users.map((u) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: pal.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: pal.border),
                          boxShadow: pal.cardShadow,
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor:
                                  pal.primary.withValues(alpha: 0.16),
                              child: Text(
                                u.fullName.isNotEmpty
                                    ? u.fullName[0].toUpperCase()
                                    : 'U',
                                style: TextStyle(
                                  color: pal.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${u.fullName}${u.isAdmin ? ' (ADMIN)' : ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: pal.textPrimary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13),
                                  ),
                                  Text(
                                    '${u.email} • ${u.city}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: pal.textSecondary,
                                        fontSize: 11),
                                  ),
                                  Text(
                                    '${fmt.format(u.lastActiveAt.toLocal())} • ${u.isOjol ? tr.ojolModeTag : tr.generalModeTag}',
                                    style: TextStyle(
                                        color: pal.textSecondary,
                                        fontSize: 10),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _statBox(AppPalette pal, String label, String val, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: pal.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: pal.border),
          boxShadow: pal.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(val,
                style: TextStyle(
                    color: color, fontSize: 22, fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }
}