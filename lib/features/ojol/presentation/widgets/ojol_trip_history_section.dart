import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/cycle_date_helper.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../../transactions/models/transaction_model.dart';
import '../../../transactions/presentation/sheets/edit_transaction_sheet.dart';
import '../../../transactions/providers/transaction_provider.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/providers/wallet_provider.dart';

class OjolTripHistorySection extends ConsumerStatefulWidget {
  final int remainingTarget;
  final int payday;
  final bool isFullOjol;

  const OjolTripHistorySection({
    super.key,
    required this.remainingTarget,
    required this.payday,
    required this.isFullOjol,
  });

  @override
  ConsumerState<OjolTripHistorySection> createState() =>
      _OjolTripHistorySectionState();
}

class _OjolTripHistorySectionState
    extends ConsumerState<OjolTripHistorySection> {
  final _avgOrderCtrl = TextEditingController(text: '15.000');
  bool _cycleHistoryOnly = true;

  @override
  void dispose() {
    _avgOrderCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final allTx = ref.watch(transactionsProvider).valueOrNull ?? [];
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final walletMap = {for (final w in wallets) w.id: w};

    final allOjolList = allTx.where((t) => t.type == 'side_income').toList();
    final cycleOjolList = allOjolList.where((t) {
      return CycleDateHelper.isInCycle(
        t.createdAt.toLocal(),
        payday: widget.payday,
        isCalendarMonth: widget.isFullOjol,
      );
    }).toList();

    final displayedList = _cycleHistoryOnly ? cycleOjolList : allOjolList;
    final avgPerOrder =
        ThousandsSeparatorFormatter.parseNumber(_avgOrderCtrl.text)
            .clamp(1000, 1000000);
    final estOrdersNeeded = (widget.remainingTarget / avgPerOrder).ceil();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: pal.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: pal.border),
            boxShadow: pal.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr.orderCalcHeader,
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _avgOrderCtrl,
                scrollPadding: const EdgeInsets.only(bottom: 180),
                keyboardType: TextInputType.number,
                style: TextStyle(color: pal.textPrimary),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  ThousandsSeparatorFormatter(),
                ],
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: tr.avgFareLabel,
                  prefixText: CurrencyFormatter.symbol,
                  prefixStyle: TextStyle(
                    color: pal.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: pal.border),
                ),
                child: Text(
                  widget.remainingTarget == 0
                      ? (tr.isEn
                          ? 'Cycle target 100% reached!'
                          : 'Target periode ini sudah tercapai 100%!')
                      : (tr.isEn
                          ? '${CurrencyFormatter.format(widget.remainingTarget)} left (~$estOrdersNeeded more orders)'
                          : 'Kurang ${CurrencyFormatter.format(widget.remainingTarget)} lagi (sekitar $estOrdersNeeded orderan)'),
                  style: TextStyle(
                    color: widget.remainingTarget == 0
                        ? pal.primary
                        : pal.warning,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                '${tr.tripHistoryHeader} (${displayedList.length}x)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Row(
              children: [
                _historyScopeChip(pal, tr.thisCycle, true),
                const SizedBox(width: 6),
                _historyScopeChip(pal, tr.filterAll, false),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (displayedList.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: pal.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: pal.border),
            ),
            child: Text(
              tr.emptyMutationsFilter,
              style: TextStyle(color: pal.textSecondary, fontSize: 12),
            ),
          )
        else
          ...displayedList.map(
            (t) => _TripHistoryCard(
              tx: t,
              wallets: wallets,
              walletMap: walletMap,
            ),
          ),
      ],
    );
  }

  Widget _historyScopeChip(AppPalette pal, String label, bool cycleOnly) {
    final active = _cycleHistoryOnly == cycleOnly;
    return InkWell(
      onTap: () => setState(() => _cycleHistoryOnly = cycleOnly),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active ? pal.primary.withValues(alpha: 0.18) : pal.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? pal.primary : pal.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: active ? pal.primary : pal.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _TripHistoryCard extends StatelessWidget {
  final TransactionModel tx;
  final List<WalletModel> wallets;
  final Map<String, WalletModel> walletMap;

  const _TripHistoryCard({
    required this.tx,
    required this.wallets,
    required this.walletMap,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final dateFmt = DateFormat('dd MMM, HH:mm');
    final walletName = walletMap[tx.walletId]?.name ?? 'Wallet';
    final parsed = _ParsedShiftNote.tryParse(tx.note);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: wallets.isEmpty
            ? null
            : () => EditTransactionSheet.show(
                  context,
                  transaction: tx,
                  wallets: wallets,
                  walletMap: walletMap,
                ),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: pal.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: pal.border),
            boxShadow: pal.cardShadow,
          ),
          child: parsed == null
              ? Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tx.note.isEmpty ? 'Ojol' : tx.note,
                            style: TextStyle(
                              color: pal.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$walletName • ${dateFmt.format(tx.createdAt.toLocal())}',
                            style: TextStyle(
                              color: pal.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '+ ${CurrencyFormatter.format(tx.amount)}',
                      style: TextStyle(
                        color: pal.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: pal.primary.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  parsed.platforms,
                                  style: TextStyle(
                                    color: pal.primary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (parsed.duration.isNotEmpty)
                                _metaBadge(pal, parsed.duration),
                              if (parsed.trips.isNotEmpty)
                                _metaBadge(pal, parsed.trips),
                              if (parsed.splitTag != null)
                                _metaBadge(pal, parsed.splitTag!),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '+ ${CurrencyFormatter.format(tx.amount)}',
                          style: TextStyle(
                            color: pal.primary,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: pal.surfaceLight,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: pal.border),
                      ),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          if (parsed.grossLabel.isNotEmpty)
                            _statPair(
                              pal,
                              'Kotor',
                              parsed.grossLabel,
                              pal.textPrimary,
                            ),
                          if (parsed.opsLabel.isNotEmpty)
                            _statPair(
                              pal,
                              'Ops',
                              '-${parsed.opsLabel}',
                              pal.danger,
                            ),
                          if (parsed.modalLabel.isNotEmpty)
                            _statPair(
                              pal,
                              'Modal',
                              parsed.modalLabel,
                              pal.secondary,
                            ),
                        ],
                      ),
                    ),
                    if (parsed.multiBreakdown != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        parsed.multiBreakdown!,
                        style: TextStyle(
                          color: pal.textSecondary,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          walletName,
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          parsed.timeRange.isNotEmpty
                              ? parsed.timeRange
                              : dateFmt.format(tx.createdAt.toLocal()),
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _metaBadge(AppPalette pal, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: pal.surfaceLight,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: pal.border),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: pal.textSecondary,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _statPair(
    AppPalette pal,
    String label,
    String value,
    Color valueColor,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: TextStyle(color: pal.textSecondary, fontSize: 10.5),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _ParsedShiftNote {
  final String platforms;
  final String timeRange;
  final String duration;
  final String trips;
  final String grossLabel;
  final String? multiBreakdown;
  final String modalLabel;
  final String opsLabel;
  final String? splitTag;

  const _ParsedShiftNote({
    required this.platforms,
    required this.timeRange,
    required this.duration,
    required this.trips,
    required this.grossLabel,
    this.multiBreakdown,
    required this.modalLabel,
    required this.opsLabel,
    this.splitTag,
  });

  static _ParsedShiftNote? tryParse(String raw) {
    final trimmed = raw.trim();
    if (!trimmed.startsWith('[')) return null;
    final closeIdx = trimmed.indexOf(']');
    if (closeIdx <= 1) return null;

    final header = trimmed.substring(1, closeIdx);
    var body = trimmed.substring(closeIdx + 1).trim();

    String? splitTag;
    if (body.endsWith('[Non-Tunai]')) {
      splitTag = 'Non-Tunai';
      body = body.substring(0, body.length - '[Non-Tunai]'.length).trim();
    } else if (body.endsWith('[Tunai]')) {
      splitTag = 'Tunai';
      body = body.substring(0, body.length - '[Tunai]'.length).trim();
    }

    final headerParts = header.split(' • ');
    final platforms = headerParts.first.replaceAll('+', ' + ');
    final timeRange = headerParts.length > 1 ? headerParts[1] : '';
    final duration = headerParts.length > 2 ? headerParts[2] : '';
    final trips = headerParts.length > 3 ? headerParts[3] : '';

    final segments = body.split(' | ');
    var grossLabel = '';
    String? multiBreakdown;
    var modalLabel = '';
    var opsLabel = '';

    if (segments.isNotEmpty) {
      final firstSeg = segments[0].trim();
      final parenOpen = firstSeg.indexOf('(');
      final parenClose = firstSeg.lastIndexOf(')');
      if (parenOpen > 0 && parenClose > parenOpen) {
        grossLabel = firstSeg.substring(0, parenOpen).trim();
        final inside = firstSeg.substring(parenOpen + 1, parenClose).trim();
        if (inside.contains(',')) {
          multiBreakdown = inside;
        }
      } else {
        grossLabel = firstSeg;
      }
    }

    for (int i = 1; i < segments.length; i++) {
      final seg = segments[i].trim();
      if (seg.startsWith('Ops:')) {
        opsLabel = seg.substring(4).trim();
      } else if (seg.startsWith('Modal')) {
        modalLabel = seg.replaceFirst('Modal ', '').trim();
      }
    }

    return _ParsedShiftNote(
      platforms: platforms,
      timeRange: timeRange,
      duration: duration,
      trips: trips,
      grossLabel: grossLabel,
      multiBreakdown: multiBreakdown,
      modalLabel: modalLabel,
      opsLabel: opsLabel,
      splitTag: splitTag,
    );
  }
}