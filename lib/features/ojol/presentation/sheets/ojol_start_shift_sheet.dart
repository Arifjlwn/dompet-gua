import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../../../core/widgets/smooth_motion.dart';
import '../../../transactions/presentation/widgets/tx_datetime_selector.dart';
import '../../models/ojol_shift_model.dart';
import '../widgets/ojol_capital_input_card.dart';

String _formatPlainThousands(int value) {
  if (value <= 0) return '0';
  final digits = value.toString();
  final buf = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
    buf.write(digits[i]);
  }
  return buf.toString();
}

Future<StartShiftResult?> showStartShiftSheet(
  BuildContext context, {
  List<String> customPlatforms = const [],
  Future<void> Function(String name)? onAddCustomPlatform,
}) async {
  final prefs = await SharedPreferences.getInstance();
  if (!context.mounted) return null;

  final savedTunai = prefs.getInt('dg_last_ojol_modal_tunai_v1') ?? 100000;
  final savedApp = prefs.getInt('dg_last_ojol_modal_app_v1') ?? 100000;
  final pal = context.colors;

  return showModalBottomSheet<StartShiftResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: pal.surface,
    constraints: const BoxConstraints(maxWidth: 430),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _StartShiftSheet(
      initialTunai: savedTunai,
      initialApp: savedApp,
      customPlatforms: customPlatforms,
      onAddCustomPlatform: onAddCustomPlatform,
    ),
  );
}

class _StartShiftSheet extends ConsumerStatefulWidget {
  final int initialTunai;
  final int initialApp;
  final List<String> customPlatforms;
  final Future<void> Function(String name)? onAddCustomPlatform;

  const _StartShiftSheet({
    required this.initialTunai,
    required this.initialApp,
    required this.customPlatforms,
    this.onAddCustomPlatform,
  });

  @override
  ConsumerState<_StartShiftSheet> createState() => _StartShiftSheetState();
}

class _StartShiftSheetState extends ConsumerState<_StartShiftSheet> {
  late final TextEditingController _modalTunaiCtrl;
  late final TextEditingController _modalAppCtrl;
  final _newAccountCtrl = TextEditingController();

  late List<String> _allPlatforms;
  late Set<String> _selectedPlatforms;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  bool _addingAccount = false;

  @override
  void initState() {
    super.initState();
    _modalTunaiCtrl = TextEditingController(
      text: _formatPlainThousands(widget.initialTunai),
    );
    _modalAppCtrl = TextEditingController(
      text: _formatPlainThousands(widget.initialApp),
    );
    _allPlatforms = {...kOjolPlatforms, ...widget.customPlatforms}.toList();
    _selectedPlatforms = {_allPlatforms.first};
  }

  @override
  void dispose() {
    _modalTunaiCtrl.dispose();
    _modalAppCtrl.dispose();
    _newAccountCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitNewAccount() async {
    final added = _newAccountCtrl.text.trim();
    if (added.isEmpty) {
      setState(() => _addingAccount = false);
      return;
    }
    if (widget.onAddCustomPlatform != null) {
      await widget.onAddCustomPlatform!(added);
    }
    if (!mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      if (!_allPlatforms.contains(added)) {
        _allPlatforms.add(added);
      }
      _selectedPlatforms.add(added);
      _newAccountCtrl.clear();
      _addingAccount = false;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final base = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
    final picked = await TxDateTimeSelector.pickTime24h(context, base);
    if (picked != null && mounted) {
      setState(() => _selectedTime = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final dateFmt = DateFormat('dd MMM yyyy');
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final tunaiVal =
        ThousandsSeparatorFormatter.parseNumber(_modalTunaiCtrl.text);
    final appVal = ThousandsSeparatorFormatter.parseNumber(_modalAppCtrl.text);
    final totalModal = tunaiVal + appVal;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetDragHandle(),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: pal.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: pal.primary.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(
                      Icons.two_wheeler_rounded,
                      color: pal.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr.startShiftDialogTitle,
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr.isEn
                              ? 'Select active apps, start time & float'
                              : 'Pilih akun aktif, waktu mulai & modal narik',
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      Icons.close_rounded,
                      color: pal.textSecondary,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                tr.activePlatformsHeader,
                style: TextStyle(
                  color: pal.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ..._allPlatforms.map((platform) {
                    final active = _selectedPlatforms.contains(platform);
                    return InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          if (active) {
                            if (_selectedPlatforms.length > 1) {
                              _selectedPlatforms.remove(platform);
                            }
                          } else {
                            _selectedPlatforms.add(platform);
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? pal.primary.withValues(alpha: 0.16)
                              : pal.surfaceLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: active ? pal.primary : pal.border,
                            width: active ? 1.3 : 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: active
                                    ? pal.primary
                                    : pal.textSecondary.withValues(alpha: 0.35),
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              platform,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight:
                                    active ? FontWeight.w800 : FontWeight.w600,
                                color: active ? pal.primary : pal.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _addingAccount = !_addingAccount);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: pal.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: pal.primary.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _addingAccount
                                ? Icons.close_rounded
                                : Icons.add_rounded,
                            size: 14,
                            color: pal.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _addingAccount
                                ? tr.cancel
                                : (tr.isEn ? 'Account' : 'Akun'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: pal.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (_addingAccount) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newAccountCtrl,
                        autofocus: true,
                        textCapitalization: TextCapitalization.words,
                        style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: 'Lalamove, ShopeeFood...',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          filled: true,
                          fillColor: pal.surfaceLight,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: pal.border),
                          ),
                        ),
                        onSubmitted: (_) => _submitNewAccount(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 42,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: pal.primary,
                          foregroundColor: const Color(0xFF090D16),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _submitNewAccount,
                        child: Text(
                          tr.save,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: pal.surfaceLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: pal.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr.shiftStartTimeHeader,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: pal.textSecondary,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${dateFmt.format(_selectedDate)} • ${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: pal.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _compactTimeBtn(
                      pal: pal,
                      icon: Icons.calendar_today_rounded,
                      label: tr.isEn ? 'Date' : 'Tgl',
                      onTap: _pickDate,
                    ),
                    const SizedBox(width: 6),
                    _compactTimeBtn(
                      pal: pal,
                      icon: Icons.access_time_rounded,
                      label: tr.isEn ? 'Time' : 'Jam',
                      onTap: _pickTime,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    tr.isEn ? 'STARTING CAPITAL' : 'MODAL AWAL NARIK',
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: pal.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Total: ${CurrencyFormatter.format(totalModal)}',
                      style: TextStyle(
                        color: pal.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              OjolCapitalInputCard(
                icon: Icons.payments_rounded,
                accent: pal.primary,
                title: tr.isEn ? 'Cash in Hand' : 'Modal Tunai di Tangan',
                subtitle: tr.isEn
                    ? 'For change, cash parking, fuel & meals'
                    : 'Buat kembalian, parkir, bensin & makan tunai',
                controller: _modalTunaiCtrl,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(height: 10),
              OjolCapitalInputCard(
                icon: Icons.account_balance_wallet_rounded,
                accent: pal.secondary,
                title:
                    tr.isEn ? 'Driver App Credit' : 'Modal di Aplikasi (Saldo)',
                subtitle: tr.isEn
                    ? 'GoPartner / GrabDriver deposit to stay on-bid'
                    : 'Deposit GoPartner / GrabDriver biar gacor',
                controller: _modalAppCtrl,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: pal.primary,
                    foregroundColor: const Color(0xFF090D16),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () {
                    final startDt = DateTime(
                      _selectedDate.year,
                      _selectedDate.month,
                      _selectedDate.day,
                      _selectedTime.hour,
                      _selectedTime.minute,
                    );
                    Navigator.pop(
                      context,
                      StartShiftResult(
                        startTime: startDt,
                        modalTunai: ThousandsSeparatorFormatter.parseNumber(
                          _modalTunaiCtrl.text,
                        ),
                        modalAplikasi: ThousandsSeparatorFormatter.parseNumber(
                          _modalAppCtrl.text,
                        ),
                        activePlatforms: _selectedPlatforms.toList(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.play_arrow_rounded, size: 22),
                  label: Text(
                    tr.goDriveBtn,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _compactTimeBtn({
    required AppPalette pal,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: pal.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: pal.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: pal.primary),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: pal.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}