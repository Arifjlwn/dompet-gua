import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';

class AccountSyncCard extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);

    final hasPending = !isGuestMode && pendingSyncCount > 0;
    final titleText = isGuestMode
        ? (displayName.isNotEmpty ? displayName : tr.localModeTitle)
        : (displayName.isNotEmpty ? displayName : tr.verifiedGoogleTitle);
    final subtitleText = isGuestMode
        ? tr.localModeSub
        : (primaryEmail.isNotEmpty ? primaryEmail : tr.badgeRls);
    final badgeText = isGuestMode ? tr.badgeLocal : tr.badgeRls;
    final badgeColor = isGuestMode ? pal.warning : pal.primary;
    final initial = displayName.isNotEmpty
        ? displayName[0].toUpperCase()
        : (primaryEmail.isNotEmpty ? primaryEmail[0].toUpperCase() : 'D');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: badgeColor.withValues(alpha: 0.45)),
        boxShadow: pal.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: badgeColor.withValues(alpha: 0.18),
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
                            style: TextStyle(
                              color: pal.textPrimary,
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
                            color: badgeColor.withValues(alpha: 0.16),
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
                      style: TextStyle(color: pal.textSecondary, fontSize: 12),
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
                      color: pal.surfaceLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: (hasPending ? pal.warning : pal.primary)
                            .withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          hasPending
                              ? LucideIcons.cloudUpload
                              : LucideIcons.refreshCw,
                          size: 14,
                          color: hasPending ? pal.warning : pal.primary,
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
                                hasPending ? pal.warning : pal.textPrimary,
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
              _statBadge(pal, '$walletCount ${tr.statAccounts}'),
              const SizedBox(width: 8),
              _statBadge(pal, '$txCount ${tr.statMutations}'),
              const SizedBox(width: 8),
              _statBadge(pal, '$installmentCount ${tr.statBills}'),
            ],
          ),
          const SizedBox(height: 12),
          if (isGuestMode) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: pal.primary,
                  foregroundColor: const Color(0xFF090D16),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: onGoogleConnectTap,
                icon: const Icon(LucideIcons.link, size: 17),
                label: Text(
                  tr.linkGoogleBtn,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: pal.danger,
                side: BorderSide(color: pal.danger.withValues(alpha: 0.45)),
                padding: const EdgeInsets.symmetric(vertical: 9),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: onSignOutTap,
              icon: const Icon(LucideIcons.logOut, size: 15),
              label: Text(
                isGuestMode ? tr.signOutGuestBtn : tr.signOutGoogleBtn,
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBadge(AppPalette pal, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: pal.surfaceLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: pal.border),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: pal.textPrimary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}