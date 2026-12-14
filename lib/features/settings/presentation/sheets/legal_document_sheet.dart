import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_colors.dart';
import '../../models/legal_document_data.dart';

enum LegalDocType { privacyPolicy, termsOfService }

class LegalDocumentSheet extends StatefulWidget {
  final LegalDocType type;
  final bool isEn;

  const LegalDocumentSheet({
    super.key,
    required this.type,
    required this.isEn,
  });

  static Future<void> show(
    BuildContext context, {
    required LegalDocType type,
    required bool isEn,
  }) {
    final pal = context.colors;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: pal.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => LegalDocumentSheet(type: type, isEn: isEn),
    );
  }

  @override
  State<LegalDocumentSheet> createState() => _LegalDocumentSheetState();
}

class _LegalDocumentSheetState extends State<LegalDocumentSheet> {
  bool _copied = false;
  Timer? _copyTimer;

  @override
  void dispose() {
    _copyTimer?.cancel();
    super.dispose();
  }

  bool get _isPrivacy => widget.type == LegalDocType.privacyPolicy;

  String get _title {
    if (_isPrivacy) {
      return widget.isEn ? 'Privacy Policy' : 'Kebijakan Privasi';
    }
    return widget.isEn ? 'Terms of Service' : 'Ketentuan Layanan';
  }

  String get _updatedLabel => widget.isEn
      ? 'Last updated: December 14, 2026'
      : 'Terakhir diperbarui: 14 Desember 2026';

  String get _highlightBannerText {
    if (_isPrivacy) {
      return widget.isEn
          ? 'Compliant with Indonesia Personal Data Protection Law (UU PDP No. 27/2022) & Google Play Data Safety Standards.'
          : 'Disusun sesuai UU Pelindungan Data Pribadi (UU PDP No. 27/2022) & Standar Keamanan Data Google Play.';
    }
    return widget.isEn
        ? 'DompetGua is a personal finance utility tool — not a bank, P2P lender, or payment gateway.'
        : 'DompetGua adalah aplikasi utilitas pencatat keuangan pribadi — bukan bank, pinjaman online (P2P), maupun payment gateway.';
  }

  List<LegalSectionData> get _sections {
    if (_isPrivacy) {
      return widget.isEn
          ? LegalDocumentContent.privacyEn
          : LegalDocumentContent.privacyId;
    }
    return widget.isEn
        ? LegalDocumentContent.termsEn
        : LegalDocumentContent.termsId;
  }

  String _buildPlainTextExport() {
    final buf = StringBuffer();
    buf.writeln('$_title — DompetGua');
    buf.writeln(_updatedLabel);
    buf.writeln();
    buf.writeln(_highlightBannerText);
    buf.writeln();
    for (final sec in _sections) {
      buf.writeln(sec.heading);
      for (final p in sec.paragraphs) {
        buf.writeln(p);
      }
      for (final b in sec.bullets) {
        buf.writeln('• $b');
      }
      buf.writeln();
    }
    return buf.toString().trim();
  }

  Future<void> _copyFullDocument() async {
    HapticFeedback.lightImpact();
    await Clipboard.setData(ClipboardData(text: _buildPlainTextExport()));
    _copyTimer?.cancel();
    if (!mounted) return;
    setState(() => _copied = true);
    _copyTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final accent = _isPrivacy ? pal.primary : pal.secondary;
    final sections = _sections;

    return FractionallySizedBox(
      heightFactor: 0.88,
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: pal.border,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 14, 12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _isPrivacy
                        ? Icons.privacy_tip_rounded
                        : Icons.gavel_rounded,
                    color: accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _title,
                        style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _updatedLabel,
                        style: TextStyle(
                          color: pal.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: _copyFullDocument,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _copied
                          ? pal.primary.withValues(alpha: 0.16)
                          : pal.surfaceLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _copied ? pal.primary : pal.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _copied
                              ? Icons.check_rounded
                              : Icons.copy_all_rounded,
                          size: 14,
                          color: _copied ? pal.primary : pal.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _copied
                              ? (widget.isEn ? 'Copied' : 'Tersalin')
                              : (widget.isEn ? 'Copy' : 'Salin'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _copied ? pal.primary : pal.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(
                    Icons.close_rounded,
                    color: pal.textSecondary,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
          Divider(color: pal.border, height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: accent.withValues(alpha: 0.38)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.verified_user_rounded,
                        size: 18,
                        color: accent,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _highlightBannerText,
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                ...sections.map((sec) => _buildSection(pal, accent, sec)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(
    AppPalette pal,
    Color accent,
    LegalSectionData section,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section.heading,
            style: TextStyle(
              color: pal.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          ...section.paragraphs.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                p,
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 12,
                  height: 1.55,
                ),
              ),
            ),
          ),
          ...section.bullets.map(
            (b) => Padding(
              padding: const EdgeInsets.only(bottom: 6, left: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 5,
                    height: 5,
                    margin: const EdgeInsets.only(top: 6, right: 9),
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      b,
                      style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}