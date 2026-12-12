import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/providers/auth_provider.dart';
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
  bool _isMaintenance = false;
  bool _initialized = false;
  bool _savingStatus = false;
  String? _feedback;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveBroadcast({bool clearAll = false}) async {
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
          _feedback = clearAll
              ? 'Maintenance dimatikan & seluruh banner pengumuman dibersihkan!'
              : 'Status sistem & pengumuman berhasil diperbarui live!';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _savingStatus = false;
          _feedback = 'Gagal update status: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(adminUsersProvider);
    final sysStatus = ref.watch(systemStatusProvider).valueOrNull;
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
        title: const Text('Admin Command Center',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            onPressed: () {
              ref.invalidate(adminUsersProvider);
              ref.invalidate(systemStatusProvider);
            },
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: usersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) =>
                Center(child: Text('Gagal memuat data admin: $e')),
            data: (users) {
              final ojolUsers = users.where((u) => u.isOjol).length;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                children: [
                  Row(
                    children: [
                      _statBox('TOTAL PENGGUNA', '${users.length}',
                          AppColors.primary),
                      const SizedBox(width: 10),
                      _statBox('MITRA OJOL', '$ojolUsers', AppColors.secondary),
                    ],
                  ),
                  const SizedBox(height: 14),
                  UserWorldMapCard(users: users),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: _isMaintenance
                            ? AppColors.danger
                            : AppColors.border,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'MODE MAINTENANCE GLOBAL',
                                    style: TextStyle(
                                      color: AppColors.warning,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Kunci sementara akses user non-admin',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              activeThumbColor: AppColors.danger,
                              value: _isMaintenance,
                              onChanged: (v) =>
                                  setState(() => _isMaintenance = v),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _titleCtrl,
                          decoration: _dec('Judul Pengumuman'),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _msgCtrl,
                          maxLines: 2,
                          decoration: _dec('Isi Pesan Banner'),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.background,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed:
                                _savingStatus ? null : () => _saveBroadcast(),
                            child: Text(
                              _savingStatus
                                  ? 'Menerapkan...'
                                  : 'Terapkan ke Semua Pengguna',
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
                              foregroundColor: AppColors.textSecondary,
                              side: const BorderSide(color: AppColors.border),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _savingStatus
                                ? null
                                : () => _saveBroadcast(clearAll: true),
                            child: const Text(
                              'Normalisasi Server & Hapus Banner',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        if (_feedback != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _feedback!,
                            style: const TextStyle(
                                color: AppColors.primary, fontSize: 11),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'DAFTAR PENGGUNA (${users.length})',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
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
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor:
                                  AppColors.primary.withValues(alpha: 0.18),
                              child: Text(
                                u.fullName.isNotEmpty
                                    ? u.fullName[0].toUpperCase()
                                    : 'U',
                                style: const TextStyle(
                                  color: AppColors.primary,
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
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13),
                                  ),
                                  Text(
                                    '${u.email} • ${u.city}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 11),
                                  ),
                                  Text(
                                    'Aktif: ${fmt.format(u.lastActiveAt.toLocal())} • ${u.isOjol ? 'Mode Ojol' : 'Umum'}',
                                    style: const TextStyle(
                                        color: AppColors.textSecondary,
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

  Widget _statBox(String label, String val, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    color: AppColors.textSecondary,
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