import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../providers/pin_lock_provider.dart';
import '../services/pin_lock_service.dart';
import 'widgets/pin_keypad_widget.dart';

class PinSetupSheet extends ConsumerStatefulWidget {
  final bool disableMode;
  const PinSetupSheet({super.key, this.disableMode = false});

  static Future<bool?> show(BuildContext context, {bool disableMode = false}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PinSetupSheet(disableMode: disableMode),
    );
  }

  @override
  ConsumerState<PinSetupSheet> createState() => _PinSetupSheetState();
}

class _PinSetupSheetState extends ConsumerState<PinSetupSheet> {
  String _currentInput = '';
  String? _firstPin;
  String? _errorMsg;

  Future<void> _onDigit(String d) async {
    if (_currentInput.length >= 6) return;
    setState(() {
      _currentInput += d;
      _errorMsg = null;
    });

    if (_currentInput.length < 6) return;

    if (widget.disableMode) {
      final valid = await PinLockService.verifyPin(_currentInput);
      if (!mounted) return;
      if (!valid) {
        setState(() {
          _currentInput = '';
          _errorMsg = 'PIN saat ini salah.';
        });
        return;
      }
      await ref.read(pinLockProvider.notifier).disablePin();
      if (mounted) Navigator.pop(context, true);
      return;
    }

    if (_firstPin == null) {
      setState(() {
        _firstPin = _currentInput;
        _currentInput = '';
      });
      return;
    }

    if (_firstPin != _currentInput) {
      setState(() {
        _firstPin = null;
        _currentInput = '';
        _errorMsg = 'Konfirmasi PIN tidak cocok. Ulangi dari awal.';
      });
      return;
    }

    await ref.read(pinLockProvider.notifier).enableOrUpdatePin(_currentInput);
    if (mounted) Navigator.pop(context, true);
  }

  void _onBackspace() {
    if (_currentInput.isEmpty) return;
    setState(() {
      _currentInput = _currentInput.substring(0, _currentInput.length - 1);
      _errorMsg = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.disableMode
        ? 'Nonaktifkan Kunci PIN'
        : (_firstPin == null ? 'Buat PIN 6-Digit Baru' : 'Konfirmasi PIN Baru');
    final subtitle = widget.disableMode
        ? 'Masukkan PIN saat ini untuk mematikan kunci layar'
        : (_firstPin == null
            ? 'PIN digunakan setiap kali membuka DompetGua'
            : 'Masukkan ulang 6 digit PIN yang sama');

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style:
                  const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 20),
            PinDotsIndicator(
              filledCount: _currentInput.length,
              hasError: _errorMsg != null,
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 18,
              child: Text(
                _errorMsg ?? '',
                style: const TextStyle(
                  color: AppColors.danger,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 10),
            PinKeypadWidget(
              onDigitTap: _onDigit,
              onBackspaceTap: _onBackspace,
            ),
          ],
        ),
      ),
    );
  }
}