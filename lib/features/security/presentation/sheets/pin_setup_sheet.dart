import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/widgets/smooth_motion.dart';
import '../../providers/pin_lock_provider.dart';
import '../../services/pin_lock_service.dart';
import '../widgets/pin_keypad_widget.dart';

class PinSetupSheet extends ConsumerStatefulWidget {
  final bool disableMode;
  const PinSetupSheet({super.key, this.disableMode = false});

  static Future<bool?> show(BuildContext context, {bool disableMode = false}) {
    final pal = context.colors;
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: pal.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => PinSetupSheet(disableMode: disableMode),
    );
  }

  @override
  ConsumerState<PinSetupSheet> createState() => _PinSetupSheetState();
}

class _PinSetupSheetState extends ConsumerState<PinSetupSheet>
    with SingleTickerProviderStateMixin {
  String _currentInput = '';
  String? _firstPin;
  String? _errorMsg;
  bool _processing = false;
  late final AnimationController _shakeCtrl;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _triggerError(String message, {bool resetFirstPin = false}) {
    HapticFeedback.heavyImpact();
    _shakeCtrl.forward(from: 0);
    setState(() {
      if (resetFirstPin) _firstPin = null;
      _currentInput = '';
      _processing = false;
      _errorMsg = message;
    });
  }

  Future<void> _onDigit(String d, AppStrings tr) async {
    if (_currentInput.length >= 6 || _processing) return;
    HapticFeedback.lightImpact();

    setState(() {
      _currentInput += d;
      _errorMsg = null;
    });

    if (_currentInput.length < 6) return;

    if (widget.disableMode) {
      setState(() => _processing = true);
      final valid = await PinLockService.verifyPin(_currentInput);
      if (!mounted) return;
      if (!valid) {
        _triggerError(tr.wrongPinError);
        return;
      }
      HapticFeedback.mediumImpact();
      await ref.read(pinLockProvider.notifier).disablePin();
      if (mounted) Navigator.pop(context, true);
      return;
    }

    if (_firstPin == null) {
      final entered = _currentInput;
      setState(() => _processing = true);
      await Future<void>.delayed(const Duration(milliseconds: 140));
      if (!mounted) return;
      HapticFeedback.selectionClick();
      setState(() {
        _firstPin = entered;
        _currentInput = '';
        _processing = false;
      });
      return;
    }

    if (_firstPin != _currentInput) {
      _triggerError(tr.pinMismatchError, resetFirstPin: true);
      return;
    }

    setState(() => _processing = true);
    HapticFeedback.mediumImpact();
    await ref.read(pinLockProvider.notifier).enableOrUpdatePin(_currentInput);
    if (mounted) Navigator.pop(context, true);
  }

  void _onBackspace() {
    if (_currentInput.isEmpty || _processing) return;
    HapticFeedback.selectionClick();
    setState(() {
      _currentInput = _currentInput.substring(0, _currentInput.length - 1);
      _errorMsg = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);

    final isConfirmStep = !widget.disableMode && _firstPin != null;
    final hasError = _errorMsg != null;
    final accentColor = hasError
        ? pal.danger
        : (widget.disableMode
            ? pal.warning
            : (isConfirmStep ? pal.secondary : pal.primary));

    final stepBadgeText = widget.disableMode
        ? (tr.isEn ? 'VERIFY CURRENT PIN' : 'VERIFIKASI PIN SAAT INI')
        : (isConfirmStep
            ? (tr.isEn ? 'STEP 2 OF 2 • CONFIRM' : 'LANGKAH 2 / 2 • KONFIRMASI')
            : (tr.isEn ? 'STEP 1 OF 2 • CREATE' : 'LANGKAH 1 / 2 • BUAT PIN'));

    final title = widget.disableMode
        ? tr.disablePinTitle
        : (isConfirmStep ? tr.confirmPinTitle : tr.createPinTitle);
    final subtitle = widget.disableMode
        ? tr.disablePinSub
        : (isConfirmStep ? tr.confirmPinSub : tr.createPinSub);

    final emblemIcon = hasError
        ? Icons.gpp_bad_rounded
        : (widget.disableMode
            ? Icons.lock_open_rounded
            : (isConfirmStep
                ? Icons.verified_user_rounded
                : Icons.shield_rounded));

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetDragHandle(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.38),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: accentColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        stepBadgeText,
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed:
                      _processing ? null : () => Navigator.pop(context, false),
                  icon: Icon(
                    Icons.close_rounded,
                    color: pal.textSecondary,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              width: 62,
              height: 62,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    accentColor.withValues(alpha: 0.75),
                    pal.secondary.withValues(alpha: 0.25),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.22),
                    blurRadius: 20,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(emblemIcon, color: accentColor, size: 26),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: pal.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: pal.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 18),
            PinDotsCapsule(
              filledCount: _currentInput.length,
              accentColor: accentColor,
              hasError: hasError,
              shakeAnimation: _shakeCtrl,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 28,
              child: Center(
                child: hasError
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: pal.danger.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: pal.danger.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: 13,
                              color: pal.danger,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _errorMsg!,
                              style: TextStyle(
                                color: pal.danger,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 10),
            PinDialPad(
              buttonSize: 68,
              spacing: 20,
              disabled: _processing,
              backspaceDisabled: _currentInput.isEmpty,
              onDigitTap: (d) => _onDigit(d, tr),
              onBackspaceTap: _onBackspace,
            ),
          ],
        ),
      ),
    );
  }
}