import 'dart:ui' as ui;
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../models/nfc_card_models.dart';
import '../providers/nfc_provider.dart';
import 'widgets/nfc_receipt_card.dart';

class NfcTransactionDetailScreen extends ConsumerStatefulWidget {
  final String cardNumber;
  final String transactionId;

  const NfcTransactionDetailScreen({
    super.key,
    required this.cardNumber,
    required this.transactionId,
  });

  @override
  ConsumerState<NfcTransactionDetailScreen> createState() =>
      _NfcTransactionDetailScreenState();
}

class _NfcTransactionDetailScreenState
    extends ConsumerState<NfcTransactionDetailScreen> {
  final GlobalKey _receiptBoundaryKey = GlobalKey();
  late final TextEditingController _noteController;
  bool _noteInitialized = false;

  @override
  void dispose() {
    if (_noteInitialized) _noteController.dispose();
    super.dispose();
  }

  String _buildRecordCode(NfcCardInfo card, NfcTransactionItem tx) {
    final seed =
        '${card.cardNumber}-${tx.id}-${tx.amount}-${tx.balanceAfter}-${tx.timestamp.millisecondsSinceEpoch}';
    final h1 =
        seed.hashCode.abs().toRadixString(16).toUpperCase().padLeft(4, '0');
    final h2 = (seed.hashCode * 31)
        .abs()
        .toRadixString(16)
        .toUpperCase()
        .padLeft(4, '0');
    final h3 = (tx.balanceAfter ^ tx.amount.abs())
        .abs()
        .toRadixString(16)
        .toUpperCase()
        .padLeft(4, '0');
    return 'DG-${h1.substring(0, 4)}-${h2.substring(0, 4)}-${h3.substring(0, 4)}';
  }

  Future<void> _previewCapturedReceipt(AppStrings tr) async {
    final pal = context.colors;
    try {
      final boundary = _receiptBoundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null || !mounted) return;
      final pngBytes = byteData.buffer.asUint8List();

      showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: pal.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr.receiptPreviewTitle,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: pal.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(pngBytes, fit: BoxFit.contain),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(tr.close),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final nfcState = ref.watch(nfcProvider);
    final notifier = ref.read(nfcProvider.notifier);

    final card = nfcState.cards.firstWhere(
      (c) => c.cardNumber == widget.cardNumber,
      orElse: () => nfcState.cards.first,
    );

    final allTxs = [...card.chipTransactions, ...card.savedTransactions];
    final tx = allTxs.firstWhere(
      (t) => t.id == widget.transactionId,
      orElse: () => allTxs.first,
    );

    if (!_noteInitialized) {
      _noteController = TextEditingController(text: tx.note ?? '');
      _noteInitialized = true;
    }

    final rp = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final stampFmt = DateFormat('dd/MM/yyyy HH:mm:ss');
    final longDateFmt = DateFormat('EEEE, dd MMMM yyyy HH.mm');

    final locationDisplay =
        (tx.location != null && tx.location!.trim().isNotEmpty)
            ? tx.location!.trim()
            : tx.title;
    final recordCode = _buildRecordCode(card, tx);
    final absRp = rp.format(tx.amount.abs());

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Text(
          tr.txDetailTitle,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          NfcReceiptCard(
            boundaryKey: _receiptBoundaryKey,
            card: card,
            tx: tx,
            locationDisplay: locationDisplay,
            recordCode: recordCode,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _previewCapturedReceipt(tr),
                  icon: const Icon(LucideIcons.image, size: 17),
                  label: Text(tr.receiptImageBtn),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: pal.textPrimary,
                    side: BorderSide(color: pal.border),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    final summary =
                        'DOMPETGUA RECEIPT\n$locationDisplay\n${stampFmt.format(tx.timestamp)}\nTotal: $absRp\n${card.provider.displayName} (${card.formattedCardNumber})\n${tr.endingBalanceLabel}: ${rp.format(tx.balanceAfter)}\nID: $recordCode';
                    Clipboard.setData(ClipboardData(text: summary));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(tr.copiedToClipboard),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: const Icon(LucideIcons.copy, size: 17),
                  label: Text(tr.copyReceiptBtn),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: pal.textPrimary,
                    side: BorderSide(color: pal.border),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: pal.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: pal.border),
              boxShadow: pal.cardShadow,
            ),
            child: Column(
              children: [
                _metaRow(
                  pal,
                  tr.sourceLabel,
                  tx.fromChip ? tr.onCardChip : tr.autoSavedLabel,
                ),
                const SizedBox(height: 14),
                _metaRow(pal, tr.transactionLabel, tx.title),
                const SizedBox(height: 14),
                _metaRow(pal, tr.dateLabel, longDateFmt.format(tx.timestamp)),
                const SizedBox(height: 14),
                _metaRow(pal, tr.fareLabel, absRp),
                const SizedBox(height: 14),
                _metaRow(pal, tr.balanceLabel, rp.format(tx.balanceAfter)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: pal.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: pal.border),
              boxShadow: pal.cardShadow,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${tr.locationLabel}: $locationDisplay',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: pal.textPrimary,
                        ),
                      ),
                      if (tx.terminalId != null)
                        Text(
                          'ID: ${tx.terminalId}',
                          style: TextStyle(
                            fontSize: 11,
                            color: pal.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _editLocationDialog(
                    context,
                    card.cardNumber,
                    tx,
                    locationDisplay,
                    notifier,
                    tr,
                  ),
                  icon: Icon(Iconsax.edit_2_copy, color: pal.primary, size: 19),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            tr.activityHeader,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: pal.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteController,
            maxLines: 2,
            style: TextStyle(color: pal.textPrimary),
            onChanged: (val) {
              notifier.updateTransactionDetails(
                cardNumber: card.cardNumber,
                txId: tx.id,
                note: val,
              );
            },
            decoration: InputDecoration(labelText: tr.noteLabel),
          ),
        ],
      ),
    );
  }

  Widget _metaRow(AppPalette pal, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: pal.textSecondary)),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: pal.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _editLocationDialog(
    BuildContext context,
    String cardNumber,
    NfcTransactionItem tx,
    String currentLocation,
    NfcNotifier notifier,
    AppStrings tr,
  ) async {
    final pal = context.colors;
    final ctrl = TextEditingController(text: currentLocation);
    final quickOptions = tx.isTopUp
        ? ["Livin' by Mandiri", 'ATM Mandiri', 'Indomaret', 'Alfamart']
        : ['Gerbang Tol', 'Parkir', 'TransJakarta', 'KRL Commuter'];

    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text(
          tx.isTopUp ? tr.topUpSourceTitle : tr.merchantLocationTitle,
          style: TextStyle(
            color: pal.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: ctrl,
              autofocus: true,
              style: TextStyle(color: pal.textPrimary),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: quickOptions
                  .map(
                    (opt) => ActionChip(
                      label: Text(
                        opt,
                        style: TextStyle(fontSize: 11, color: pal.textPrimary),
                      ),
                      backgroundColor: pal.surfaceLight,
                      side: BorderSide(color: pal.border),
                      onPressed: () => ctrl.text = opt,
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: Text(tr.save),
          ),
        ],
      ),
    );
    if (res != null && res.trim().isNotEmpty) {
      notifier.updateTransactionDetails(
        cardNumber: cardNumber,
        txId: tx.id,
        location: res.trim(),
      );
    }
  }
}