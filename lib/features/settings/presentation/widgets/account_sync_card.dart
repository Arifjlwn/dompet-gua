import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_colors.dart';

class AccountSyncCard extends StatelessWidget {
  final bool isGuestMode;
  final String primaryEmail;
  final String displayName;
  final int pendingSyncCount;
  final bool isSyncing;
  final int walletCount;
  final int txCount;
  final int installmentCount;
  final VoidCallback onSyncTap;
  final VoidCallback onGoogleConnectTap;
  final VoidCallback onSignOutTap;

  const AccountSyncCard({
    super.key,
    required this.isGuestMode,
    required this.primaryEmail,
    this.displayName = '',
    required this.pendingSyncCount,
    required this.isSyncing,
    required this.walletCount,
    required this.txCount,
    required this.installmentCount,
    required this.onSyncTap,
    required this.onGoogleConnectTap,
    required this.onSignOutTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasPending = !isGuestMode && pendingSyncCount > 0;
    final titleText = isGuestMode
        ? (displayName.isNotEmpty ? displayName : 'Mode Lokal (HP Saja)')
        : (displayName.isNotEmpty ? displayName : 'Akun Google Terverifikasi');
    final subtitleText = isGuestMode
        ? 'Data tersimpan lokal di perangkat ini'
        : (primaryEmail.isNotEmpty ? primaryEmail : 'Terproteksi RLS');
    final badgeText = isGuestMode ? 'LOKAL HP' : 'RLS AKTIF';
    final badgeColor = isGuestMode ? AppColors.warning : AppColors.primary;
    final initial = displayName.isNotEmpty
        ? displayName[0].toUpperCase()
        : (primaryEmail.isNotEmpty ? primaryEmail[0].toUpperCase() : 'D');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isGuestMode
              ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
              : (hasPending
                  ? [const Color(0xFF3B240C), const Color(0xFF1A1412)]
                  : [const Color(0xFF0F292E), const Color(0xFF131D36)]),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: badgeColor.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: badgeColor.withValues(alpha: 0.2),
                child: Text(
                  initial,
                  style: TextStyle(
                    color: badgeColor,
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
                        Flexible(
                          child: Text(
                            titleText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badgeText,
                            style: TextStyle(
                              color: badgeColor,
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitleText,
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
              if (!isGuestMode)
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
                        color:
                            (hasPending ? AppColors.warning : AppColors.primary)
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
                          color: hasPending
                              ? AppColors.warning
                              : AppColors.primary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          isSyncing
                              ? 'Sync...'
                              : (hasPending
                                  ? 'Sync ($pendingSyncCount)'
                                  : 'Sync'),
                          style: TextStyle(
                            color:
                                hasPending ? AppColors.warning : Colors.white,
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
          const SizedBox(height: 12),
          if (isGuestMode) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.background,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: onGoogleConnectTap,
                icon: const Icon(Icons.g_mobiledata_rounded, size: 24),
                label: const Text(
                  'Masuk / Tautkan Akun Google',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side:
                    BorderSide(color: AppColors.danger.withValues(alpha: 0.45)),
                padding: const EdgeInsets.symmetric(vertical: 9),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: onSignOutTap,
              icon: const Icon(Icons.logout_rounded, size: 16),
              label: Text(
                isGuestMode
                    ? 'Keluar & Ulangi Setup Awal'
                    : 'Keluar dari Akun Google',
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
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