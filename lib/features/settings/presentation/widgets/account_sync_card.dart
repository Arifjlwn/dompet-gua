import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_colors.dart';

class AccountSyncCard extends StatelessWidget {
  final String primaryEmail;
  final int pendingSyncCount;
  final bool isSyncing;
  final int walletCount;
  final int txCount;
  final int installmentCount;
  final VoidCallback onSyncTap;
  final VoidCallback onGoogleConnectTap;

  const AccountSyncCard({
    super.key,
    required this.primaryEmail,
    required this.pendingSyncCount,
    required this.isSyncing,
    required this.walletCount,
    required this.txCount,
    required this.installmentCount,
    required this.onSyncTap,
    required this.onGoogleConnectTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasPending = pendingSyncCount > 0;
    final displayEmail =
        primaryEmail.isNotEmpty ? primaryEmail : 'Mode Lokal (Belum Tertaut)';
    final initial =
        primaryEmail.isNotEmpty ? primaryEmail[0].toUpperCase() : 'D';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: hasPending
              ? [const Color(0xFF3B240C), const Color(0xFF1A1412)]
              : [const Color(0xFF0F292E), const Color(0xFF131D36)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: (hasPending ? AppColors.warning : AppColors.primary)
              .withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Flexible(
                          child: Text(
                            'DompetGua Cloud',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'PRO',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      displayEmail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: isSyncing ? null : onSyncTap,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (hasPending ? AppColors.warning : AppColors.primary)
                          .withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        hasPending
                            ? Icons.cloud_upload_rounded
                            : Icons.sync_rounded,
                        size: 14,
                        color:
                            hasPending ? AppColors.warning : AppColors.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isSyncing
                            ? 'Sync...'
                            : (hasPending ? 'Sync ($pendingSyncCount)' : 'Sync'),
                        style: TextStyle(
                          color: hasPending ? AppColors.warning : Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.white.withValues(alpha: 0.06),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: onGoogleConnectTap,
              icon: const Icon(Icons.g_mobiledata_rounded,
                  size: 22, color: AppColors.primary),
              label: const Text(
                'Tautkan Akun Google (Multi-Device Backup)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _statBadge('$walletCount Akun'),
              const SizedBox(width: 8),
              _statBadge('$txCount Mutasi'),
              const SizedBox(width: 8),
              _statBadge('$installmentCount Cicilan'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statBadge(String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}