import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../models/transaction_model.dart';
import '../sheets/edit_transaction_sheet.dart';

class MutationDayHeader extends ConsumerWidget {
  final DateTime date;
  final int dailyNet;
  final bool isFirst;

  const MutationDayHeader({
    super.key,
    required this.date,
    required this.dailyNet,
    required this.isFirst,
  });

  String _formatDateLabel(DateTime dt, AppStrings tr) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) {
      return '${tr.todayLabel} • ${DateFormat('dd MMM').format(dt)}';
    }
    if (diff == 1) {
      return '${tr.yesterdayLabel} • ${DateFormat('dd MMM').format(dt)}';
    }
    return DateFormat('EEEE, dd MMM yyyy').format(dt);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);

    return Padding(
      padding: EdgeInsets.only(
        top: isFirst ? 2 : 14,
        bottom: 8,
        left: 2,
        right: 2,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            _formatDateLabel(date, tr),
            style: TextStyle(
              color: pal.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            '${dailyNet >= 0 ? '+' : '-'}${CurrencyFormatter.format(dailyNet.abs())}',
            style: TextStyle(
              color: dailyNet >= 0 ? pal.secondary : pal.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class MutationTxListItem extends StatelessWidget {
  final TransactionModel transaction;
  final List<WalletModel> wallets;
  final Map<String, WalletModel> walletMap;

  const MutationTxListItem({
    super.key,
    required this.transaction,
    required this.wallets,
    required this.walletMap,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final local = transaction.createdAt.toLocal();
    final timeFmt = DateFormat('HH:mm');

    final isExpense = transaction.type == 'expense';
    final isOjol = transaction.type == 'side_income';
    final color = isExpense
        ? pal.danger
        : (isOjol ? pal.primary : pal.secondary);
    final sign = isExpense ? '-' : '+';
    final wallet = walletMap[transaction.walletId];

    return InkWell(
      onTap: wallets.isEmpty
          ? null
          : () => EditTransactionSheet.show(
                context,
                transaction: transaction,
                wallets: wallets,
                walletMap: walletMap,
              ),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: pal.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: pal.border),
          boxShadow: pal.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isExpense
                    ? Icons.north_east_rounded
                    : (isOjol
                        ? Icons.two_wheeler_rounded
                        : Icons.south_west_rounded),
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${wallet?.name ?? 'Wallet'} • ${timeFmt.format(local)}',
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$sign ${CurrencyFormatter.format(transaction.amount)}',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}