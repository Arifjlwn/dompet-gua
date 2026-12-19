import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/providers/user_prefs_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/admin_user_model.dart';
import '../repositories/admin_repository.dart';
import 'widgets/admin_control_tab.dart';
import 'widgets/admin_licenses_tab.dart';
import 'widgets/admin_sandbox_tab.dart';
import 'widgets/admin_users_tab.dart';
import 'widgets/user_world_map_card.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final usersAsync = ref.watch(adminUsersProvider);
    final sysStatus = ref.watch(systemStatusProvider).valueOrNull;
    final prefs = ref.watch(userPrefsProvider);

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          elevation: 0,
          title: Row(
            children: [
              Expanded(
                child: Text(
                  tr.adminCenterTitle,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (prefs.simulateFreePreview)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: pal.warning.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'FREE SIM',
                    style: TextStyle(
                      color: pal.warning,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
          actions: [
            IconButton(
              onPressed: () {
                ref.invalidate(adminUsersProvider);
                ref.invalidate(adminTerminalsProvider);
                ref.invalidate(adminLicensesProvider);
                ref.invalidate(systemStatusProvider);
              },
              icon: Icon(Icons.refresh_rounded, color: pal.primary),
            ),
          ],
          bottom: TabBar(
            isScrollable: false,
            indicatorColor: pal.primary,
            labelColor: pal.primary,
            unselectedLabelColor: pal.textSecondary,
            labelPadding: const EdgeInsets.symmetric(horizontal: 2),
            labelStyle: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
            tabs: const [
              Tab(
                icon: Icon(LucideIcons.layoutDashboard, size: 16),
                text: 'Overview',
              ),
              Tab(icon: Icon(LucideIcons.users, size: 16), text: 'Users'),
              Tab(
                icon: Icon(Icons.confirmation_number_outlined, size: 16),
                text: 'Voucher',
              ),
              Tab(icon: Icon(LucideIcons.radio, size: 16), text: 'Kontrol'),
              Tab(icon: Icon(LucideIcons.flaskConical, size: 16), text: 'QA'),
            ],
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Builder(
              builder: (context) {
                final users = usersAsync.valueOrNull;
                if (users == null) {
                  if (usersAsync.isLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (usersAsync.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'Error memuat data admin: ${usersAsync.error}',
                        ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                }

                return Column(
                  children: [
                    if (usersAsync.isRefreshing)
                      LinearProgressIndicator(
                        minHeight: 2,
                        backgroundColor: pal.surfaceLight,
                        valueColor: AlwaysStoppedAnimation<Color>(pal.primary),
                      ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _AdminOverviewTab(
                            users: users,
                            isMaintenance: sysStatus?.isMaintenance ?? false,
                            hasBanner:
                                sysStatus != null &&
                                (sysStatus.bannerTitle.trim().isNotEmpty ||
                                    sysStatus.bannerMessage.trim().isNotEmpty),
                          ),
                          AdminUsersTab(users: users),
                          const AdminLicensesTab(),
                          const AdminControlTab(),
                          const AdminSandboxTab(),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminOverviewTab extends ConsumerWidget {
  final List<AdminUserModel> users;
  final bool isMaintenance;
  final bool hasBanner;

  const _AdminOverviewTab({
    required this.users,
    required this.isMaintenance,
    required this.hasBanner,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);

    final totalUsers = users.length;
    final proUsers = users.where((u) => u.isEffectivePro).length;
    final active24h = users.where((u) => u.isActive24h).length;
    final ojolUsers = users.where((u) => u.isOjol).length;
    final proRate = totalUsers > 0
        ? ((proUsers / totalUsers) * 100).toStringAsFixed(0)
        : '0';

    final versionCounts = <String, int>{};
    for (final u in users) {
      versionCounts[u.appVersion] = (versionCounts[u.appVersion] ?? 0) + 1;
    }
    final sortedVersions = versionCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: (isMaintenance ? pal.danger : pal.primary).withValues(
              alpha: 0.12,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: (isMaintenance ? pal.danger : pal.primary).withValues(
                alpha: 0.45,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(
                isMaintenance
                    ? LucideIcons.shieldAlert
                    : LucideIcons.checkCircle2,
                size: 17,
                color: isMaintenance ? pal.danger : pal.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isMaintenance
                      ? 'Server dalam MODE MAINTENANCE (Non-Admin terkunci)'
                      : 'Server Online Normal${hasBanner ? ' • Banner Pengumuman Aktif' : ''}',
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _statBox(
              pal,
              tr.totalUsersHeader,
              '$totalUsers',
              'Semua akun terdaftar',
              pal.primary,
            ),
            const SizedBox(width: 10),
            _statBox(
              pal,
              'USER PRO AKTIF',
              '$proUsers',
              '$proRate% konversi PRO',
              const Color(0xFFFBBF24),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _statBox(
              pal,
              'AKTIF 24 JAM',
              '$active24h',
              'Pengguna harian (DAU)',
              pal.secondary,
            ),
            const SizedBox(width: 10),
            _statBox(
              pal,
              tr.ojolPartnersHeader,
              '$ojolUsers',
              'Mode Ojol menyala',
              pal.primary,
            ),
          ],
        ),
        const SizedBox(height: 14),
        UserWorldMapCard(users: users),
        const SizedBox(height: 14),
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
                  Icon(LucideIcons.smartphone, size: 15, color: pal.primary),
                  const SizedBox(width: 6),
                  Text(
                    'DISTRIBUSI VERSI APLIKASI',
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...sortedVersions.map((entry) {
                final ratio = totalUsers > 0
                    ? (entry.value / totalUsers).clamp(0.0, 1.0)
                    : 0.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'v${entry.key}',
                            style: TextStyle(
                              color: pal.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${entry.value} user (${(ratio * 100).toStringAsFixed(0)}%)',
                            style: TextStyle(
                              color: pal.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 4,
                          backgroundColor: pal.surfaceLight,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            pal.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statBox(
    AppPalette pal,
    String label,
    String val,
    String sub,
    Color color,
  ) {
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
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: pal.textSecondary,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              val,
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: pal.textSecondary, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}
