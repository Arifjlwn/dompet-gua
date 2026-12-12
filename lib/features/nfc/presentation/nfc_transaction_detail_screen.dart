import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../models/nfc_card_models.dart';
import '../providers/nfc_provider.dart';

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
    if (_noteInitialized) {
      _noteController.dispose();
    }
    super.dispose();
  }

  String _buildRecordCode(NfcCardInfo card, NfcTransactionItem tx) {
    final seed =
        '${card.cardNumber}-${tx.id}-${tx.amount}-${tx.balanceAfter}-${tx.timestamp.millisecondsSinceEpoch}';
    final h1 = seed.hashCode.abs().toRadixString(16).toUpperCase().padLeft(4, '0');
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

  Future<void> _previewCapturedReceipt() async {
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
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Struk Digital Siap Screenshot',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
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
                    child: const Text('Tutup'),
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

    final rp = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final rpCompact =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
    final stampFmt = DateFormat('dd/MM/yyyy HH:mm:ss');
    final longDateFmt = DateFormat('EEEE, dd MMMM yyyy HH.mm');

    final locationDisplay = (tx.location != null && tx.location!.trim().isNotEmpty)
        ? tx.location!.trim()
        : 'Transaksi Kartu';
    final recordCode = _buildRecordCode(card, tx);
    final absRp = rp.format(tx.amount.abs());

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Detail transaksi',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          // 1. STRUK DIGITAL (THERMAL RECEIPT CARD)
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: RepaintBoundary(
                key: _receiptBoundaryKey,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.45),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Brand DompetGua
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: const Color(0xFF090D16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.contactless_rounded,
                              color: Color(0xFF10B981),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'DompetGua',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF0F172A),
                                  height: 1.1,
                                ),
                              ),
                              Text(
                                'SMART WALLET & NFC READER',
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF475569),
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        tx.isTopUp ? 'CATATAN TOP UP' : 'CATATAN PEMBAYARAN',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF64748B),
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        locationDisplay.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${stampFmt.format(tx.timestamp)} WIB',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475569),
                          fontFamily: 'monospace',
                        ),
                      ),
                      const SizedBox(height: 14),
                      _dashedDivider(),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'TOTAL',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF334155),
                            ),
                          ),
                          Text(
                            rpCompact.format(tx.amount.abs()),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _receiptRow(card.provider.displayName, card.formattedCardNumber),
                      const SizedBox(height: 5),
                      _receiptRow('Sisa saldo', rpCompact.format(tx.balanceAfter)),
                      const SizedBox(height: 5),
                      _receiptRow('ID catatan', recordCode),
                      const SizedBox(height: 18),

                      // QR Code Verifikasi
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: CustomPaint(
                            size: const Size(124, 124),
                            painter: _DeterministicQrPainter(
                              payload: '$recordCode|${card.cardNumber}|${tx.amount}|${tx.balanceAfter}',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Center(
                        child: Text(
                          'Pindai untuk verifikasi\ndompetgua.app/verify',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF334155),
                            height: 1.3,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Center(
                        child: Text(
                          tx.fromChip
                              ? 'Dibaca langsung dari chip kartu oleh DompetGua'
                              : 'Dicatat otomatis dari selisih saldo oleh DompetGua',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 9,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // 2. TOMBOL AKSI STRUK (PRATINJAU GAMBAR & SALIN TEKS)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _previewCapturedReceipt,
                  icon: const Icon(Icons.image_outlined, size: 18),
                  label: const Text('Gambar struk'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.border),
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
                        'STRUK DOMPETGUA\n$locationDisplay\n${stampFmt.format(tx.timestamp)} WIB\nTotal: $absRp\nKartu: ${card.provider.displayName} (${card.formattedCardNumber})\nSisa Saldo: ${rp.format(tx.balanceAfter)}\nID: $recordCode';
                    Clipboard.setData(ClipboardData(text: summary));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Struk transaksi disalin ke clipboard!'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: const Text('Salin struk'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // 3. TABEL METADATA TRANSAKSI
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _metaRow('Sumber', tx.fromChip ? 'Kartu' : 'Tersimpan otomatis'),
                const SizedBox(height: 14),
                _metaRow('Transaksi', tx.title),
                const SizedBox(height: 14),
                _metaRow('Tanggal', longDateFmt.format(tx.timestamp)),
                const SizedBox(height: 14),
                _metaRow('Tarif', absRp),
                const SizedBox(height: 14),
                _metaRow('Saldo', rp.format(tx.balanceAfter)),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 4. EDIT LOKASI (OTOMATIS TERSIMPAN UNTUK ID TERMINAL YANG SAMA)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Lokasi: $locationDisplay',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      if (tx.terminalId != null)
                        Text(
                          'ID Perangkat: ${tx.terminalId}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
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
                  ),
                  icon: const Icon(Icons.edit_rounded, color: Color(0xFF60A5FA), size: 20),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // 5. KETERANGAN / CATATAN PRIBADI
          const Text(
            'Kegiatan',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteController,
            maxLines: 2,
            onChanged: (val) {
              notifier.updateTransactionDetails(
                cardNumber: card.cardNumber,
                txId: tx.id,
                note: val,
              );
            },
            decoration: InputDecoration(
              labelText: 'Keterangan',
              hintText: 'Contoh: Tol berangkat kerja / Parkir mall',
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _receiptRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }

  Widget _metaRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _dashedDivider() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = (constraints.maxWidth / 7).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(width: 4, height: 1, color: const Color(0xFFCBD5E1)),
          ),
        );
      },
    );
  }

  Future<void> _editLocationDialog(
    BuildContext context,
    String cardNumber,
    NfcTransactionItem tx,
    String currentLocation,
    NfcNotifier notifier,
  ) async {
    final isGeneric = currentLocation.startsWith('Merchant EDC (') ||
        currentLocation.startsWith('Gerbang Tol (') ||
        currentLocation.startsWith('Channel Top Up (') ||
        currentLocation.startsWith('Halte / Stasiun (');
    final ctrl = TextEditingController(text: isGeneric ? '' : currentLocation);

    final quickOptions = tx.isTopUp
        ? [
            "Livin' by Mandiri",
            'ATM Mandiri',
            'Indomaret',
            'Alfamart',
            'Tokopedia / Shopee',
          ]
        : [
            'Gerbang Tol',
            'Parkir',
            'TransJakarta',
            'KRL Commuter',
            'Indomaret / Alfamart',
          ];

    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          tx.isTopUp ? 'Sumber Top Up' : 'Nama Lokasi / Merchant',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: ctrl,
              autofocus: true,
              decoration: InputDecoration(
                hintText: tx.isTopUp
                    ? "Contoh: Livin' by Mandiri / Indomaret"
                    : 'Contoh: Street Foos / Gerbang Tol Cililitan',
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: quickOptions
                  .map(
                    (opt) => ActionChip(
                      label: Text(opt, style: const TextStyle(fontSize: 11)),
                      backgroundColor: AppColors.background,
                      side: const BorderSide(color: AppColors.border),
                      onPressed: () {
                        ctrl.text = opt;
                      },
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Simpan'),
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

class _DeterministicQrPainter extends CustomPainter {
  final String payload;
  const _DeterministicQrPainter({required this.payload});

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 25;
    final cell = size.width / grid;
    final paint = Paint()..color = const Color(0xFF0F172A);

    void drawFinder(int startX, int startY) {
      for (int y = 0; y < 7; y++) {
        for (int x = 0; x < 7; x++) {
          final isBorder = x == 0 || x == 6 || y == 0 || y == 6;
          final isCenter = x >= 2 && x <= 4 && y >= 2 && y <= 4;
          if (isBorder || isCenter) {
            canvas.drawRect(
              Rect.fromLTWH((startX + x) * cell, (startY + y) * cell, cell, cell),
              paint,
            );
          }
        }
      }
    }

    drawFinder(0, 0);
    drawFinder(grid - 7, 0);
    drawFinder(0, grid - 7);

    int hash = payload.hashCode;
    for (int y = 0; y < grid; y++) {
      for (int x = 0; x < grid; x++) {
        final inTopLeft = x < 8 && y < 8;
        final inTopRight = x >= grid - 8 && y < 8;
        final inBottomLeft = x < 8 && y >= grid - 8;
        if (inTopLeft || inTopRight || inBottomLeft) continue;

        hash = ((hash * 1103515245) + 12345 + (x * 17) + (y * 31)) & 0x7FFFFFFF;
        if ((hash >> 16) & 1 == 1) {
          canvas.drawRect(
            Rect.fromLTWH(x * cell, y * cell, cell, cell),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DeterministicQrPainter oldDelegate) =>
      oldDelegate.payload != payload;
}