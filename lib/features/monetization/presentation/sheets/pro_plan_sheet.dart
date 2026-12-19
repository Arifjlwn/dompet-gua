import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/providers/user_prefs_provider.dart';
import '../../../../core/widgets/smooth_motion.dart';
import '../../../auth/models/system_status_model.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../models/pro_license_model.dart';
import '../../providers/pro_license_provider.dart';

class ProPlanSheet extends ConsumerStatefulWidget {
  const ProPlanSheet({super.key});

  static Future<void> show(BuildContext context) {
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
      builder: (_) => const ProPlanSheet(),
    );
  }

  @override
  ConsumerState<ProPlanSheet> createState() => _ProPlanSheetState();
}

class _ProPlanSheetState extends ConsumerState<ProPlanSheet> {
  final _codeCtrl = TextEditingController();
  String? _feedbackMsg;
  bool _isFeedbackError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || SystemStatusModel.isPlayStoreBuild) return;
      if (ref.read(proLicenseProvider).license.hasCode) {
        ref.read(proLicenseProvider.notifier).verifyCurrent();
      }
    });
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  String _revokedMessage(String reason, bool isEn) {
    switch (reason) {
      case 'REVOKED':
        return isEn
            ? 'Your previous license code was revoked by admin.'
            : 'Kode lisensi sebelumnya telah dinonaktifkan oleh admin.';
      case 'UNBOUND':
        return isEn
            ? 'Your previous license was detached from this device.'
            : 'Lisensi sebelumnya sudah dilepas dari perangkat ini.';
      case 'BOUND_OTHER_DEVICE':
        return isEn
            ? 'This license is currently active on another device.'
            : 'Lisensi ini sedang aktif di perangkat lain.';
      case 'EXPIRED':
        return isEn
            ? 'Your previous license period has expired.'
            : 'Masa aktif kode lisensi sebelumnya sudah berakhir.';
      default:
        return isEn
            ? 'Previous license is no longer valid on this device.'
            : 'Lisensi sebelumnya sudah tidak berlaku di perangkat ini.';
    }
  }

  Future<void> _pasteFromClipboard() async {
    HapticFeedback.selectionClick();
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    final text = (clip?.text ?? '').trim().toUpperCase();
    if (!mounted) return;
    if (text.isEmpty) {
      setState(() {
        _feedbackMsg = ref.read(appStringsProvider).isEn
            ? 'Clipboard is empty.'
            : 'Clipboard masih kosong.';
        _isFeedbackError = true;
      });
      return;
    }
    _codeCtrl.text = text;
    _codeCtrl.selection = TextSelection.fromPosition(
      TextPosition(offset: _codeCtrl.text.length),
    );
    setState(() {
      _feedbackMsg = null;
      _isFeedbackError = false;
    });
  }

  Future<void> _handleActivate() async {
    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();
    setState(() {
      _feedbackMsg = null;
      _isFeedbackError = false;
    });

    final res = await ref
        .read(proLicenseProvider.notifier)
        .activate(_codeCtrl.text);
    if (!mounted) return;

    setState(() {
      _feedbackMsg = res.message;
      _isFeedbackError = !res.success;
      if (res.success) {
        _codeCtrl.clear();
      }
    });
  }

  Future<void> _handleDeactivate() async {
    HapticFeedback.selectionClick();
    final pal = context.colors;
    final tr = ref.read(appStringsProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          tr.isEn ? 'Detach License?' : 'Copot Lisensi Perangkat Ini?',
          style: TextStyle(
            color: pal.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          tr.isEn
              ? 'This device will return to Free mode. Your code can then be activated on a new device (max 3x per 30 days, expiry time does not reset).'
              : 'Perangkat ini akan kembali ke mode Free. Kode kamu kemudian bisa dipakai di HP baru (batas pindah maks 3x per 30 hari, masa aktif tidak di-reset).',
          style: TextStyle(color: pal.textSecondary, fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: pal.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              tr.isEn ? 'Detach' : 'Copot',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final res = await ref.read(proLicenseProvider.notifier).deactivate();
    if (!mounted) return;

    String msg = res.message;
    if (res.success && res.remainingUnbinds30d != null) {
      final quota = tr.isEn
          ? 'Remaining transfers (30d): ${res.remainingUnbinds30d}x'
          : 'Sisa kuota pindah 30 hari: ${res.remainingUnbinds30d}x';
      msg = '$msg ($quota)';
    }

    setState(() {
      _feedbackMsg = msg;
      _isFeedbackError = !res.success;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final prefs = ref.watch(userPrefsProvider);
    final licState = ref.watch(proLicenseProvider);
    final sysStatus =
        ref.watch(systemStatusProvider).valueOrNull ??
        const SystemStatusModel();
    final license = licState.license;
    final isPro = prefs.isPro;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isAdminBadge = prefs.isAdmin && !prefs.simulateFreePreview;
    final isPlayBilling = sysStatus.isPlayBillingMode;
    final showLicenseSection =
        !SystemStatusModel.isPlayStoreBuild && !isPlayBilling;

    String badgeLabel;
    if (isAdminBadge) {
      badgeLabel = 'ADMIN';
    } else if (isPro && license.isActive && license.isLifetime) {
      badgeLabel = 'PRO • LIFETIME';
    } else if (isPro && license.isActive && license.remainingDays != null) {
      final d = license.remainingDays! <= 0 ? '<1' : '${license.remainingDays}';
      badgeLabel = tr.isEn ? 'PRO • ${d}D' : 'PRO • $d HARI';
    } else if (isPro) {
      badgeLabel = 'PRO';
    } else {
      badgeLabel = 'FREE';
    }

    final badgeColor = isAdminBadge
        ? pal.warning
        : (isPro ? pal.primary : pal.warning);

    final freeFeatures = tr.isEn
        ? const [
            '3 Wallets / Accounts',
            'Offline-First Daily Mutations',
            '2 Active Installment Contracts',
          ]
        : const [
            '3 Dompet / Akun',
            'Catat Mutasi Harian Offline-First',
            '2 Kontrak Cicilan Aktif',
          ];

    final proFeatures = tr.isEn
        ? [
            'Unlimited Wallets, NFC Cards & PayLater',
            'Unlimited Consolidated Installments',
            'Multi-Account Ojol Shift Tracker',
            isPlayBilling
                ? 'Managed via Google Play Account'
                : '1 Code = 1 Device (Transferable)',
          ]
        : [
            'Dompet, Kartu NFC & PayLater Tanpa Batas',
            'Konsolidasi Cicilan Tanpa Batas',
            'Tracker Shift Ojol Multi-Akun',
            isPlayBilling
                ? 'Dikelola melalui Akun Google Play'
                : '1 Kode = 1 Perangkat (Bisa Pindah HP)',
          ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 24 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetDragHandle(),
            Row(
              children: [
                Expanded(
                  child: Text(
                    tr.planSheetTitle,
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badgeLabel,
                    style: TextStyle(
                      color: badgeColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (prefs.isAdmin && !sysStatus.isSubscriptionVisible) ...[
              _buildNoticeBanner(
                pal: pal,
                color: pal.warning,
                icon: Icons.visibility_off_rounded,
                text: tr.isEn
                    ? 'Subscription menu is currently hidden from regular users (billing_mode = hidden). Only Admin can see this preview.'
                    : 'Menu Langganan sedang disembunyikan dari user biasa lewat Kontrol Admin (billing_mode = hidden).',
              ),
              const SizedBox(height: 12),
            ],

            if (showLicenseSection && licState.lastRevokedReason != null) ...[
              _buildNoticeBanner(
                pal: pal,
                color: pal.danger,
                icon: Icons.warning_amber_rounded,
                text: _revokedMessage(licState.lastRevokedReason!, tr.isEn),
              ),
              const SizedBox(height: 12),
            ],

            if (_feedbackMsg != null) ...[
              _buildNoticeBanner(
                pal: pal,
                color: _isFeedbackError ? pal.danger : pal.primary,
                icon: _isFeedbackError
                    ? LucideIcons.circleAlert
                    : Icons.check_circle_outline_rounded,
                text: _feedbackMsg!,
              ),
              const SizedBox(height: 12),
            ],

            if (isPlayBilling)
              _buildPlayBillingCard(pal, tr)
            else if (showLicenseSection && license.isActive)
              _buildActiveLicenseCard(pal, tr, license, licState.isBusy)
            else if (showLicenseSection)
              _buildRedeemCard(pal, tr, licState.isBusy),

            const SizedBox(height: 16),
            _planCard(
              pal: pal,
              title: 'DompetGua Free',
              pricePills: tr.isEn
                  ? const [(label: 'FREE', value: 'Rp 0')]
                  : const [(label: 'GRATIS', value: 'Rp 0')],
              active: !isPro,
              features: freeFeatures,
            ),
            const SizedBox(height: 12),
            _planCard(
              pal: pal,
              title: 'DompetGua PRO',
              pricePills: tr.isEn
                  ? const [
                      (label: 'MONTHLY', value: 'Rp 19.000'),
                      (label: 'LIFETIME', value: 'Rp 199.000'),
                    ]
                  : const [
                      (label: 'BULANAN', value: 'Rp 19.000'),
                      (label: 'LIFETIME', value: 'Rp 199.000'),
                    ],
              active: isPro,
              isHighlighted: true,
              features: proFeatures,
            ),

            if (prefs.isAdmin) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: prefs.simulateFreePreview
                        ? pal.warning.withValues(alpha: 0.6)
                        : pal.border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.eye,
                      size: 16,
                      color: prefs.simulateFreePreview
                          ? pal.warning
                          : pal.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr.isEn
                                ? 'Preview Free User Mode'
                                : 'Simulasi Mode User Free',
                            style: TextStyle(
                              color: pal.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            tr.isEn
                                ? 'Test Free display safely without modifying database.'
                                : 'Uji tampilan Free di HP ini tanpa mengubah database.',
                            style: TextStyle(
                              color: pal.textSecondary,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      activeThumbColor: pal.warning,
                      value: prefs.simulateFreePreview,
                      onChanged: (v) {
                        HapticFeedback.selectionClick();
                        ref
                            .read(userPrefsProvider.notifier)
                            .setSimulateFreePreview(v);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPlayBillingCard(AppPalette pal, AppStrings tr) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.secondary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: pal.secondary.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: pal.secondary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.storefront_rounded,
              size: 19,
              color: pal.secondary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Google Play Billing',
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  tr.isEn
                      ? 'Subscriptions on the Play Store version are processed securely via Google Play Billing. Integration will be active upon Play Store release.'
                      : 'Pembayaran pada versi Play Store diproses resmi melalui Google Play Billing. Integrasi checkout akan diaktifkan saat rilis di Play Store.',
                  style: TextStyle(
                    color: pal.textSecondary,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveLicenseCard(
    AppPalette pal,
    AppStrings tr,
    ProLicenseState license,
    bool isBusy,
  ) {
    final unit = tr.isEn ? 'd' : ' hari';
    final remLabel = license.remainingDays != null
        ? ' (${license.remainingDays! <= 0 ? '<1' : license.remainingDays}$unit)'
        : '';
    final expLabel = license.isLifetime
        ? (tr.isEn ? 'Lifetime' : 'Seumur Hidup (Lifetime)')
        : (license.expiresAt != null
              ? '${DateFormat('dd MMM yyyy').format(license.expiresAt!.toLocal())}$remLabel'
              : '-');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: pal.primary.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_rounded, size: 18, color: pal.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr.isEn ? 'Active Device License' : 'Lisensi Perangkat Aktif',
                  style: TextStyle(
                    color: pal.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _kvRow(pal, tr.isEn ? 'Code' : 'Kode', license.maskedCode),
          const SizedBox(height: 5),
          _kvRow(
            pal,
            tr.isEn ? 'Device' : 'Perangkat',
            license.boundDeviceName ?? '-',
          ),
          const SizedBox(height: 5),
          _kvRow(pal, tr.isEn ? 'Valid Until' : 'Berlaku s/d', expLabel),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: isBusy ? null : _handleDeactivate,
              icon: isBusy
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: pal.danger,
                      ),
                    )
                  : Icon(Icons.link_off_rounded, size: 16, color: pal.danger),
              label: Text(
                tr.isEn ? 'Detach This Device' : 'Copot Perangkat Ini',
                style: TextStyle(
                  color: pal.danger,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: pal.danger.withValues(alpha: 0.45)),
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRedeemCard(AppPalette pal, AppStrings tr, bool isBusy) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.crown, size: 15, color: pal.primary),
              const SizedBox(width: 7),
              Text(
                tr.isEn ? 'Activate License Code' : 'Aktivasi Kode Lisensi PRO',
                style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            tr.isEn
                ? '1 code applies to 1 device. Detach first before moving to a new phone.'
                : '1 kode berlaku untuk 1 perangkat. Copot dulu sebelum pindah ke HP baru.',
            style: TextStyle(
              color: pal.textSecondary,
              fontSize: 11,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _codeCtrl,
            enabled: !isBusy,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            inputFormatters: [
              TextInputFormatter.withFunction(
                (_, next) => next.copyWith(text: next.text.toUpperCase()),
              ),
            ],
            style: TextStyle(
              color: pal.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: pal.surface,
              hintText: 'DGPRO-XXXX-XXXX-XXXX',
              hintStyle: TextStyle(
                color: pal.textSecondary.withValues(alpha: 0.55),
                fontSize: 12,
                letterSpacing: 0.5,
              ),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: pal.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: pal.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: pal.primary, width: 1.3),
              ),
              suffixIcon: IconButton(
                tooltip: tr.isEn ? 'Paste' : 'Tempel',
                onPressed: isBusy ? null : _pasteFromClipboard,
                icon: Icon(
                  Icons.content_paste_rounded,
                  size: 18,
                  color: pal.primary,
                ),
              ),
            ),
            onSubmitted: (_) => isBusy ? null : _handleActivate(),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isBusy ? null : _handleActivate,
              style: ElevatedButton.styleFrom(
                backgroundColor: pal.primary,
                foregroundColor: const Color(0xFF090D16),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: isBusy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF090D16),
                      ),
                    )
                  : Text(
                      tr.isEn ? 'Activate PRO' : 'Aktifkan PRO',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoticeBanner({
    required AppPalette pal,
    required Color color,
    required IconData icon,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: pal.textPrimary,
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kvRow(AppPalette pal, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: pal.textSecondary, fontSize: 11.5)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: pal.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _planCard({
    required AppPalette pal,
    required String title,
    required List<({String label, String value})> pricePills,
    required bool active,
    required List<String> features,
    bool isHighlighted = false,
  }) {
    final accent = isHighlighted ? pal.primary : pal.textSecondary;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isHighlighted
            ? pal.primary.withValues(alpha: 0.08)
            : pal.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: active
              ? pal.primary
              : (isHighlighted
                    ? pal.primary.withValues(alpha: 0.35)
                    : pal.border),
          width: active ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: pal.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: pricePills.map((p) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: pal.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isHighlighted
                        ? pal.primary.withValues(alpha: 0.35)
                        : pal.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      p.label,
                      style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      p.value,
                      style: TextStyle(
                        color: accent,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          ...features.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                children: [
                  Icon(Icons.check_circle_rounded, size: 15, color: accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      f,
                      style: TextStyle(fontSize: 12, color: pal.textPrimary),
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
