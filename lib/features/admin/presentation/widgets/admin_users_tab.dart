import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_colors.dart';
import '../../models/admin_user_model.dart';
import '../../repositories/admin_repository.dart';

class AdminUsersTab extends ConsumerStatefulWidget {
  final List<AdminUserModel> users;
  const AdminUsersTab({super.key, required this.users});

  @override
  ConsumerState<AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends ConsumerState<AdminUsersTab> {
  final _searchCtrl = TextEditingController();
  String _filter = 'all'; // all | pro | free | ojol | admin | active24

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

  Future<void> _openUserControlSheet(AdminUserModel user) async {
    HapticFeedback.selectionClick();
    final pal = context.colors;
    final myUid = Supabase.instance.client.auth.currentUser?.id;
    final isSelf = myUid == user.userId;
    String noteText = user.subscriptionNote ?? '';
    bool busy = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: pal.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> applySub(
            String tier,
            DateTime? expires,
            String label,
          ) async {
            setSheetState(() => busy = true);
            try {
              await ref
                  .read(adminRepositoryProvider)
                  .updateUserSubscription(
                    userId: user.userId,
                    planTier: tier,
                    proExpiresAt: expires,
                    note: noteText,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
              ref.invalidate(adminUsersProvider);
              _toast('${user.fullName} diubah ke $label');
            } catch (e) {
              if (ctx.mounted) setSheetState(() => busy = false);
              _toast('Gagal update langganan: $e', isError: true);
            }
          }

          Future<void> toggleFlag({bool? isOjol, bool? isAdmin}) async {
            setSheetState(() => busy = true);
            try {
              await ref
                  .read(adminRepositoryProvider)
                  .updateUserFlags(
                    userId: user.userId,
                    isOjol: isOjol,
                    isAdmin: isAdmin,
                  );
              ref.invalidate(adminUsersProvider);
              if (ctx.mounted) Navigator.pop(ctx);
              _toast('Hak akses ${user.fullName} diperbarui');
            } catch (e) {
              setSheetState(() => busy = false);
              _toast('Error: $e', isError: true);
            }
          }

          Future<void> resetDevice() async {
            setSheetState(() => busy = true);
            try {
              await ref
                  .read(adminRepositoryProvider)
                  .resetUserDeviceSession(user.userId);
              ref.invalidate(adminUsersProvider);
              if (ctx.mounted) Navigator.pop(ctx);
              _toast('Sesi perangkat ${user.fullName} berhasil direset');
            } catch (e) {
              setSheetState(() => busy = false);
              _toast('Gagal reset sesi: $e', isError: true);
            }
          }

          final nowUtc = DateTime.now().toUtc();
          final expFmt = DateFormat('dd MMM yyyy');

          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: pal.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: pal.primary.withValues(alpha: 0.16),
                        child: Text(
                          user.fullName.isNotEmpty
                              ? user.fullName[0].toUpperCase()
                              : 'U',
                          style: TextStyle(
                            color: pal.primary,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${user.fullName}${isSelf ? ' (Kamu)' : ''}',
                              style: TextStyle(
                                color: pal.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              user.email.isNotEmpty ? user.email : user.userId,
                              style: TextStyle(
                                color: pal.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Salin Email & UID',
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(
                              text: '${user.email}\nUID: ${user.userId}',
                            ),
                          );
                          _toast('Email & UID disalin!');
                        },
                        icon: Icon(
                          LucideIcons.copy,
                          size: 17,
                          color: pal.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: pal.surfaceLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: pal.border),
                    ),
                    child: Column(
                      children: [
                        _infoRow(
                          pal,
                          'Status Paket',
                          user.isEffectivePro
                              ? (user.isLifetimePro
                                    ? 'PRO • Lifetime'
                                    : user.proExpiresAt != null
                                    ? 'PRO s/d ${expFmt.format(user.proExpiresAt!.toLocal())} (${user.remainingProDays}h)'
                                    : 'PRO Aktif')
                              : 'FREE',
                          valueColor: user.isEffectivePro
                              ? pal.primary
                              : pal.warning,
                        ),
                        const SizedBox(height: 6),
                        _infoRow(
                          pal,
                          'Perangkat Aktif',
                          user.activeDeviceName.isNotEmpty
                              ? user.activeDeviceName
                              : 'Belum tercatat',
                        ),
                        const SizedBox(height: 6),
                        _infoRow(
                          pal,
                          'Lokasi & Versi',
                          '${user.city} • v${user.appVersion} • ${user.currency}',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'KONTROL LANGGANAN (PRO OVERRIDE)',
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    initialValue: noteText,
                    onChanged: (v) => noteText = v,
                    style: TextStyle(color: pal.textPrimary, fontSize: 12.5),
                    decoration: const InputDecoration(
                      labelText:
                          'Catatan Admin (opsional, misal: QRIS / Giveaway)',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _actionChip(
                        pal,
                        label: '+7 Hari Trial',
                        icon: LucideIcons.sparkles,
                        color: pal.secondary,
                        disabled: busy,
                        onTap: () => applySub(
                          'pro',
                          nowUtc.add(const Duration(days: 7)),
                          'PRO Trial 7 Hari',
                        ),
                      ),
                      _actionChip(
                        pal,
                        label: '+30 Hari PRO',
                        icon: LucideIcons.crown,
                        color: pal.primary,
                        disabled: busy,
                        onTap: () => applySub(
                          'pro',
                          nowUtc.add(const Duration(days: 30)),
                          'PRO 30 Hari',
                        ),
                      ),
                      _actionChip(
                        pal,
                        label: '+1 Tahun PRO',
                        icon: LucideIcons.award,
                        color: pal.primary,
                        disabled: busy,
                        onTap: () => applySub(
                          'pro',
                          nowUtc.add(const Duration(days: 365)),
                          'PRO 1 Tahun',
                        ),
                      ),
                      _actionChip(
                        pal,
                        label: 'PRO Lifetime',
                        icon: LucideIcons.infinity,
                        color: const Color(0xFFFBBF24),
                        disabled: busy,
                        onTap: () => applySub('pro', null, 'PRO Lifetime'),
                      ),
                      _actionChip(
                        pal,
                        label: 'Turunkan ke FREE',
                        icon: LucideIcons.arrowDownCircle,
                        color: pal.danger,
                        disabled: busy,
                        onTap: () => applySub('free', null, 'FREE'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'AKSES & SUPPORT PERANGKAT',
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: busy
                              ? null
                              : () => toggleFlag(isOjol: !user.isOjol),
                          icon: const Icon(LucideIcons.bike, size: 15),
                          label: Text(
                            user.isOjol ? 'Matikan Ojol' : 'Aktifkan Ojol',
                            style: const TextStyle(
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
                          onPressed: (busy || isSelf)
                              ? null
                              : () => toggleFlag(isAdmin: !user.isAdmin),
                          icon: const Icon(LucideIcons.shield, size: 15),
                          label: Text(
                            user.isAdmin ? 'Cabut Admin' : 'Jadikan Admin',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: user.isAdmin
                                ? pal.danger
                                : pal.warning,
                            side: BorderSide(
                              color: (user.isAdmin ? pal.danger : pal.warning)
                                  .withValues(alpha: 0.5),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: (busy || isSelf) ? null : resetDevice,
                      icon: const Icon(Icons.phonelink_erase_rounded, size: 15),
                      label: const Text(
                        'Reset Sesi Perangkat (Force Logout Device)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: pal.danger,
                        side: BorderSide(
                          color: pal.danger.withValues(alpha: 0.45),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final fmt = DateFormat('dd MMM, HH:mm');
    final q = _searchCtrl.text.trim().toLowerCase();

    final filtered = widget.users.where((u) {
      if (_filter == 'pro' && !u.isEffectivePro) return false;
      if (_filter == 'free' && u.isEffectivePro) return false;
      if (_filter == 'ojol' && !u.isOjol) return false;
      if (_filter == 'admin' && !u.isAdmin) return false;
      if (_filter == 'active24' && !u.isActive24h) return false;

      if (q.isEmpty) return true;
      return u.fullName.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          u.city.toLowerCase().contains(q) ||
          u.activeDeviceName.toLowerCase().contains(q);
    }).toList();

    final proCount = widget.users.where((u) => u.isEffectivePro).length;
    final freeCount = widget.users.length - proCount;
    final ojolCount = widget.users.where((u) => u.isOjol).length;
    final adminCount = widget.users.where((u) => u.isAdmin).length;
    final active24Count = widget.users.where((u) => u.isActive24h).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      children: [
        TextField(
          controller: _searchCtrl,
          onChanged: (_) => setState(() {}),
          style: TextStyle(color: pal.textPrimary, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Cari nama, email, kota, atau HP...',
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
              _filterChip(pal, 'all', 'Semua (${widget.users.length})'),
              _filterChip(pal, 'pro', 'PRO ($proCount)'),
              _filterChip(pal, 'free', 'Free ($freeCount)'),
              _filterChip(pal, 'active24', 'Aktif 24j ($active24Count)'),
              _filterChip(pal, 'ojol', 'Ojol ($ojolCount)'),
              _filterChip(pal, 'admin', 'Admin ($adminCount)'),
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
                'Tidak ada pengguna yang cocok dengan filter ini.',
                style: TextStyle(color: pal.textSecondary, fontSize: 12),
              ),
            ),
          )
        else
          ...filtered.map((u) {
            final rem = u.remainingProDays;
            return InkWell(
              onTap: () => _openUserControlSheet(u),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: pal.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: u.isAdmin
                        ? pal.warning.withValues(alpha: 0.45)
                        : (u.isEffectivePro
                              ? pal.primary.withValues(alpha: 0.35)
                              : pal.border),
                  ),
                  boxShadow: pal.cardShadow,
                ),
                child: Row(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 19,
                          backgroundColor: pal.primary.withValues(alpha: 0.16),
                          child: Text(
                            u.fullName.isNotEmpty
                                ? u.fullName[0].toUpperCase()
                                : 'U',
                            style: TextStyle(
                              color: pal.primary,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (u.isActive24h)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: pal.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: pal.surface,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  u.fullName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: pal.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              _badge(
                                u.isEffectivePro
                                    ? (rem != null ? 'PRO ${rem}h' : 'PRO')
                                    : 'FREE',
                                u.isEffectivePro
                                    ? pal.primary
                                    : pal.textSecondary,
                              ),
                              if (u.isAdmin) ...[
                                const SizedBox(width: 4),
                                _badge('ADMIN', pal.warning),
                              ],
                              if (u.isOjol) ...[
                                const SizedBox(width: 4),
                                _badge('OJOL', pal.secondary),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${u.email} • ${u.city}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: pal.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            '${fmt.format(u.lastActiveAt.toLocal())}${u.activeDeviceName.isNotEmpty ? ' • ${u.activeDeviceName}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: pal.textSecondary.withValues(alpha: 0.8),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      LucideIcons.slidersHorizontal,
                      size: 16,
                      color: pal.textSecondary,
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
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
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 8.5,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _actionChip(
    AppPalette pal, {
    required String label,
    required IconData icon,
    required Color color,
    required bool disabled,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: disabled ? null : onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(
    AppPalette pal,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: pal.textSecondary, fontSize: 11.5)),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: valueColor ?? pal.textPrimary,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
