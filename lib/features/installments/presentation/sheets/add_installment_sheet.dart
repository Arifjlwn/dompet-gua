import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/card_brand_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_formatter.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/smooth_motion.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../providers/installment_provider.dart';
import '../widgets/installment_scheme_section.dart';
import '../widgets/loan_disbursement_fields.dart';
import '../widgets/ongoing_installment_fields.dart';

class AddInstallmentSheet extends ConsumerStatefulWidget {
  const AddInstallmentSheet({super.key});

  @override
  ConsumerState<AddInstallmentSheet> createState() =>
      _AddInstallmentSheetState();
}

class _AddInstallmentSheetState extends ConsumerState<AddInstallmentSheet> {
  final _titleCtrl = TextEditingController();
  final _subNoteCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _purchaseAmountCtrl = TextEditingController();
  final _disbursedCtrl = TextEditingController();
  final _netReceivedCtrl = TextEditingController();
  final _tenorCtrl = TextEditingController(text: '3');
  final _dueDayCtrl = TextEditingController(text: '29');
  final _startNoCtrl = TextEditingController(text: '2');
  final _contractTotalTenorCtrl = TextEditingController(text: '6');

  String _entryMode = 'installment';
  bool _isOngoing = false;
  bool _variableMonthly = false;
  bool _startNextMonth = false;
  int _variableMonths = 3;
  final List<TextEditingController> _monthCtrls = [];

  String? _targetWalletId;
  bool _deductCreditLimit = true;
  bool _userToggledDeductLimit = false;
  String? _creditWalletId;

  bool _saving = false;
  String? _errorMsg;

  bool get _isNewDisbursement => _entryMode == 'loan' && !_isOngoing;
  bool get _isNewPaylater => _entryMode == 'installment' && !_isOngoing;

  @override
  void initState() {
    super.initState();
    _amountCtrl.addListener(_onInputChanged);
    _purchaseAmountCtrl.addListener(_onInputChanged);
    _disbursedCtrl.addListener(_onInputChanged);
    _netReceivedCtrl.addListener(_onInputChanged);
    _tenorCtrl.addListener(_onInputChanged);
    _dueDayCtrl.addListener(_onInputChanged);
    _startNoCtrl.addListener(_onOngoingChanged);
    _contractTotalTenorCtrl.addListener(_onOngoingChanged);
    _syncMonthControllers(3);
  }

  void _syncMonthControllers(int count) {
    while (_monthCtrls.length < count) {
      final c = TextEditingController();
      c.addListener(_onInputChanged);
      _monthCtrls.add(c);
    }
    while (_monthCtrls.length > count) {
      final removed = _monthCtrls.removeLast();
      removed.removeListener(_onInputChanged);
      removed.dispose();
    }
  }

  void _fillAllVariableFromFirst() {
    if (_monthCtrls.length <= 1) return;
    final template = _monthCtrls.first.text.trim();
    if (template.isEmpty) return;
    for (int i = 1; i < _monthCtrls.length; i++) {
      _monthCtrls[i].text = template;
    }
    setState(() {});
  }

  void _fillZeroInterest() {
    final price = ThousandsSeparatorFormatter.parseNumber(
      _purchaseAmountCtrl.text,
    );
    if (price <= 0) return;
    final tenor = (int.tryParse(_tenorCtrl.text.trim()) ?? 1).clamp(1, 240);
    final perMonth = (price / tenor).round();
    final formatted = ThousandsSeparatorFormatter.formatNumber(perMonth);
    HapticFeedback.selectionClick();
    _amountCtrl.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    setState(() {});
  }

  void _onInputChanged() {
    if (mounted) setState(() {});
  }

  void _onOngoingChanged() {
    if (!mounted) return;
    if (_isOngoing && _variableMonthly) {
      _variableMonths = _ongoingRemainingCount.clamp(1, 240);
      _syncMonthControllers(_variableMonths);
    }
    setState(() {});
  }

  @override
  void dispose() {
    _amountCtrl.removeListener(_onInputChanged);
    _purchaseAmountCtrl.removeListener(_onInputChanged);
    _disbursedCtrl.removeListener(_onInputChanged);
    _netReceivedCtrl.removeListener(_onInputChanged);
    _tenorCtrl.removeListener(_onInputChanged);
    _dueDayCtrl.removeListener(_onInputChanged);
    _startNoCtrl.removeListener(_onOngoingChanged);
    _contractTotalTenorCtrl.removeListener(_onOngoingChanged);
    _titleCtrl.dispose();
    _subNoteCtrl.dispose();
    _amountCtrl.dispose();
    _purchaseAmountCtrl.dispose();
    _disbursedCtrl.dispose();
    _netReceivedCtrl.dispose();
    _tenorCtrl.dispose();
    _dueDayCtrl.dispose();
    _startNoCtrl.dispose();
    _contractTotalTenorCtrl.dispose();
    for (final c in _monthCtrls) {
      c.removeListener(_onInputChanged);
      c.dispose();
    }
    super.dispose();
  }

  bool _isLoanProviderName(String name) {
    final lower = name.toLowerCase();
    return lower.contains('pinjam') ||
        lower.contains('loan') ||
        lower.contains('kta') ||
        lower.contains('tunai');
  }

  List<WalletModel> _scopedCreditWallets(List<WalletModel> creditWallets) {
    final filtered = creditWallets.where((w) {
      final isLoanWallet = _isLoanProviderName(w.name);
      return _entryMode == 'loan' ? isLoanWallet : !isLoanWallet;
    }).toList();
    return filtered.isNotEmpty ? filtered : creditWallets;
  }

  WalletModel? _findMatchingCreditWallet(
    String rawTitle,
    List<WalletModel> candidates,
  ) {
    final t = rawTitle.trim().toLowerCase();
    if (t.isEmpty) return null;
    for (final w in candidates) {
      if (w.name.trim().toLowerCase() == t) return w;
    }
    if (t.length < 2) return null;
    for (final w in candidates) {
      final wl = w.name.trim().toLowerCase();
      if (t.startsWith(wl) || t.contains(wl)) return w;
    }
    if (t.length >= 3) {
      for (final w in candidates) {
        final wl = w.name.trim().toLowerCase();
        if (wl.contains(t)) return w;
      }
    }
    return null;
  }

  void _syncMatchedCreditFromTitle() {
    final creditWallets = (ref.read(walletsProvider).valueOrNull ?? [])
        .where((w) => w.isCredit)
        .toList();
    final scoped = _scopedCreditWallets(creditWallets);
    final matched = _findMatchingCreditWallet(_titleCtrl.text, scoped);

    if (matched != null) {
      _creditWalletId = matched.id;
      if (!_isOngoing && !_userToggledDeductLimit) {
        _deductCreditLimit = true;
      }
    } else if (!_userToggledDeductLimit) {
      _creditWalletId = null;
    }
  }

  int get _ongoingRemainingCount {
    final startNo = (int.tryParse(_startNoCtrl.text.trim()) ?? 1).clamp(1, 240);
    final total = (int.tryParse(_contractTotalTenorCtrl.text.trim()) ?? startNo)
        .clamp(startNo, 240);
    return (total - startNo + 1).clamp(1, 240);
  }

  void _selectCreditProvider(WalletModel w) {
    HapticFeedback.selectionClick();
    setState(() {
      _titleCtrl.text = w.name;
      _dueDayCtrl.text = '${w.dueDay}';
      _creditWalletId = w.id;
      _userToggledDeductLimit = false;
      if (!_isOngoing) {
        _deductCreditLimit = true;
      }
    });
  }

  List<int> _resolveMonthlyAmounts() {
    if (_variableMonthly) {
      return _monthCtrls
          .map((c) => ThousandsSeparatorFormatter.parseNumber(c.text))
          .toList();
    }
    final monthly = ThousandsSeparatorFormatter.parseNumber(_amountCtrl.text);
    final count = _isOngoing
        ? _ongoingRemainingCount
        : (int.tryParse(_tenorCtrl.text.trim()) ?? 0).clamp(1, 240);
    return List<int>.filled(count, monthly);
  }

  int get _resolvedPrincipal =>
      ThousandsSeparatorFormatter.parseNumber(_disbursedCtrl.text);

  int get _resolvedNetReceived {
    final principal = _resolvedPrincipal;
    final rawNet = ThousandsSeparatorFormatter.parseNumber(
      _netReceivedCtrl.text,
    );
    if (_netReceivedCtrl.text.trim().isEmpty || rawNet <= 0) {
      return principal;
    }
    return rawNet;
  }

  String _helperCaption(AppStrings tr) {
    if (_entryMode == 'loan') {
      if (_isOngoing) {
        return tr.isEn
            ? 'For loans disbursed earlier. Does not add cash to your bank.'
            : 'Untuk pinjaman lama yang sudah cair dulu. Tidak menambah saldo bank.';
      }
      return tr.isEn
          ? 'For newly disbursed loans today. Adds cash to bank & deducts limit.'
          : 'Untuk pencairan baru hari ini. Menambah saldo bank & memotong limit.';
    }
    if (_isOngoing) {
      return tr.isEn
          ? 'For ongoing installments (e.g. #3 of 6). Does not create a new expense.'
          : 'Untuk cicilan lama yang sedang jalan (mis. ke-3 dari 6). Tidak bikin mutasi baru.';
    }
    return tr.isEn
        ? 'Enter purchase price to deduct limit accurately; interest won\'t shrink your limit.'
        : 'Isi harga belanja biar limit terpotong persis pokok (bunga tidak makan limit).';
  }

  Future<void> _submit() async {
    final tr = ref.read(appStringsProvider);
    final providerTitle = _titleCtrl.text.trim();
    final subNote = _subNoteCtrl.text.trim();
    final needsLoanTag =
        _entryMode == 'loan' && !_isLoanProviderName(providerTitle);
    final taggedProvider = needsLoanTag
        ? '[Pinjaman] $providerTitle'
        : providerTitle;
    final fullTitle = subNote.isEmpty
        ? taggedProvider
        : '$taggedProvider - $subNote';

    final dueDay = (int.tryParse(_dueDayCtrl.text.trim()) ?? 0).clamp(1, 31);
    final amounts = _resolveMonthlyAmounts();

    if (providerTitle.isEmpty ||
        amounts.isEmpty ||
        amounts.any((a) => a <= 0)) {
      setState(
        () => _errorMsg = tr.isEn
            ? 'Please enter provider name and installment amount.'
            : 'Isi nama penyedia dan nominal tagihan per bulan dulu.',
      );
      return;
    }

    final allWallets = ref.read(walletsProvider).valueOrNull ?? [];
    final cashWallets = allWallets.where((w) => !w.isCredit).toList();
    final creditWallets = allWallets.where((w) => w.isCredit).toList();
    final scopedCredits = _scopedCreditWallets(creditWallets);

    final principal = _resolvedPrincipal;
    final netReceived = _resolvedNetReceived;
    if (_isNewDisbursement &&
        (cashWallets.isEmpty || principal <= 0 || netReceived <= 0)) {
      setState(
        () => _errorMsg = tr.isEn
            ? 'Please select target wallet and enter loan principal.'
            : 'Pilih dompet tujuan dan isi nominal pinjaman dulu.',
      );
      return;
    }

    final startNo = _isOngoing
        ? (int.tryParse(_startNoCtrl.text.trim()) ?? 1).clamp(1, 240)
        : 1;
    final totalOverride = _isOngoing
        ? (int.tryParse(_contractTotalTenorCtrl.text.trim()) ?? startNo).clamp(
            startNo,
            240,
          )
        : null;

    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      if (_isNewDisbursement) {
        final targetId = _targetWalletId ?? cashWallets.first.id;
        final targetWallet = cashWallets.firstWhere((w) => w.id == targetId);
        final creditWallet = (_deductCreditLimit && creditWallets.isNotEmpty)
            ? creditWallets.firstWhere(
                (w) => w.id == (_creditWalletId ?? scopedCredits.first.id),
                orElse: () => scopedCredits.first,
              )
            : null;

        await ref
            .read(installmentsProvider.notifier)
            .disburseLoan(
              title: fullTitle,
              disbursedAmount: netReceived,
              targetWallet: targetWallet,
              monthlyAmounts: amounts,
              dueDay: dueDay,
              startNextMonth: _startNextMonth,
              creditLimitWallet: creditWallet,
              limitUsedAmount: principal,
            );
      } else {
        final selectedCredit = _creditWalletId != null
            ? creditWallets.where((w) => w.id == _creditWalletId).firstOrNull
            : _findMatchingCreditWallet(providerTitle, scopedCredits);
        final creditWallet = (_deductCreditLimit && selectedCredit != null)
            ? selectedCredit
            : null;
        final rawPurchase = ThousandsSeparatorFormatter.parseNumber(
          _purchaseAmountCtrl.text,
        );
        final totalCommit = amounts.fold<int>(0, (s, a) => s + a);
        final limitUsed = rawPurchase > 0 ? rawPurchase : totalCommit;

        if (_isNewPaylater) {
          await ref
              .read(installmentsProvider.notifier)
              .addPaylaterInstallment(
                title: fullTitle,
                monthlyAmounts: amounts,
                dueDay: dueDay,
                startNextMonth: _startNextMonth,
                creditLimitWallet: creditWallet,
                limitUsedAmount: limitUsed,
              );
        } else {
          await ref
              .read(installmentsProvider.notifier)
              .addCustomInstallment(
                title: fullTitle,
                monthlyAmounts: amounts,
                dueDay: dueDay,
                startNextMonth: _startNextMonth,
                startInstallmentNo: startNo,
                totalTenorOverride: totalOverride,
                creditLimitWallet: creditWallet,
                limitUsedAmount: limitUsed,
              );
        }
      }
      if (context.mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMsg = 'Error: $e';
      });
    }
  }

  Widget _buildPaylaterPurchaseCard({
    required AppPalette pal,
    required AppStrings tr,
    required List<WalletModel> creditWallets,
    required List<WalletModel> providerChips,
    required WalletModel? activeCredit,
  }) {
    final rawPurchase = ThousandsSeparatorFormatter.parseNumber(
      _purchaseAmountCtrl.text,
    );
    final isEmpty = rawPurchase <= 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _deductCreditLimit
              ? pal.primary.withValues(alpha: 0.45)
              : pal.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr.isEn ? 'PURCHASE & LIMIT' : 'DETAIL BELANJA & LIMIT',
            style: TextStyle(
              color: pal.primary,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _purchaseAmountCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              ThousandsSeparatorFormatter(),
            ],
            style: TextStyle(
              color: pal.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
            decoration: InputDecoration(
              labelText: tr.isEn
                  ? 'Purchase Price / Transaction'
                  : 'Harga Belanja / Transaksi',
              hintText: tr.isEn
                  ? 'e.g. 500k item split 3x 185k → type 500k'
                  : 'Mis. beli 500rb dicicil 3x 185rb → isi 500rb',
              hintStyle: TextStyle(
                color: pal.textSecondary.withValues(alpha: 0.55),
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
              prefixText: CurrencyFormatter.symbol,
              prefixStyle: TextStyle(
                color: pal.primary,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
              suffixIcon: isEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: pal.primary.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              tr.isEn ? 'LIMIT' : 'POKOK',
                              style: TextStyle(
                                color: pal.primary,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.isEn
                          ? 'Deduct Limit & Record Transaction'
                          : 'Potong Sisa Limit & Catat Mutasi',
                      style: TextStyle(
                        color: pal.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _deductCreditLimit
                          ? (activeCredit == null
                                ? (tr.isEn
                                      ? 'Tap an account chip above so its limit is deducted.'
                                      : 'Pilih akun di atas agar limit otomatis terpotong.')
                                : (tr.isEn
                                      ? 'Deducts principal only & logs [PayLater] expense.'
                                      : 'Potong pokok saja & catat mutasi [PayLater].'))
                          : (tr.isEn
                                ? 'Only adds bill schedule without changing limit.'
                                : 'Hanya catat jadwal tanpa mengubah limit dompet.'),
                      style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 10,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                activeThumbColor: pal.primary,
                value: _deductCreditLimit,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _userToggledDeductLimit = true;
                    _deductCreditLimit = v;
                    if (v && _creditWalletId == null) {
                      final fallback =
                          activeCredit ??
                          (providerChips.isNotEmpty
                              ? providerChips.first
                              : creditWallets.first);
                      _creditWalletId = fallback.id;
                    }
                  });
                },
              ),
            ],
          ),
          if (_deductCreditLimit && activeCredit != null) ...[
            const SizedBox(height: 8),
            AppDropdownField<String>(
              label: tr.creditAccountLabel,
              value: activeCredit.id,
              options: creditWallets
                  .map(
                    (w) => AppDropdownOption<String>(
                      value: w.id,
                      label: w.name,
                      subtitle: CurrencyFormatter.format(w.balance),
                      leading: BrandLogoBadge(
                        config: CardBrandConfig.resolve(w.name, w.walletType),
                        height: 22,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() {
                _creditWalletId = v;
                _userToggledDeductLimit = true;
              }),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOngoingLimitCard({
    required AppPalette pal,
    required AppStrings tr,
    required List<WalletModel> creditWallets,
    required List<WalletModel> providerChips,
    required WalletModel? activeCredit,
    required int totalCommitment,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _deductCreditLimit && activeCredit != null
              ? pal.primary.withValues(alpha: 0.45)
              : pal.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.isEn
                          ? 'Deduct Remaining Limit Only?'
                          : 'Potong Sisa Limit Saja?',
                      style: TextStyle(
                        color: pal.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _deductCreditLimit
                          ? (tr.isEn
                                ? 'Deducts wallet limit only without creating a new transaction.'
                                : 'Hanya kurangi limit dompet tanpa membuat mutasi baru.')
                          : (tr.isEn
                                ? 'Enable only if your wallet still shows full limit.'
                                : 'Aktifkan jika sisa limit dompet masih diisi limit penuh.'),
                      style: TextStyle(
                        color: pal.textSecondary,
                        fontSize: 10,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                activeThumbColor: pal.primary,
                value: _deductCreditLimit,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _userToggledDeductLimit = true;
                    _deductCreditLimit = v;
                    if (v && _creditWalletId == null) {
                      final fallback =
                          activeCredit ??
                          (providerChips.isNotEmpty
                              ? providerChips.first
                              : creditWallets.first);
                      _creditWalletId = fallback.id;
                    }
                  });
                },
              ),
            ],
          ),
          if (_deductCreditLimit && activeCredit != null) ...[
            const SizedBox(height: 10),
            AppDropdownField<String>(
              label: tr.creditAccountLabel,
              value: activeCredit.id,
              options: creditWallets
                  .map(
                    (w) => AppDropdownOption<String>(
                      value: w.id,
                      label: w.name,
                      subtitle: CurrencyFormatter.format(w.balance),
                      leading: BrandLogoBadge(
                        config: CardBrandConfig.resolve(w.name, w.walletType),
                        height: 22,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() {
                _creditWalletId = v;
                _userToggledDeductLimit = true;
              }),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _purchaseAmountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                ThousandsSeparatorFormatter(),
              ],
              style: TextStyle(
                color: pal.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                labelText: tr.isEn
                    ? 'Remaining Principal / Original Price (Optional)'
                    : 'Sisa Pokok / Harga Asli (Opsional)',
                hintText: totalCommitment > 0
                    ? (tr.isEn
                          ? 'Auto ${CurrencyFormatter.format(totalCommitment)}'
                          : 'Otomatis ${CurrencyFormatter.format(totalCommitment)} (isi jika pokok beda)')
                    : (tr.isEn
                          ? 'Leave blank to match total bill'
                          : 'Kosongkan jika sama dgn total tagihan'),
                hintStyle: TextStyle(
                  color: pal.textSecondary.withValues(alpha: 0.55),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
                prefixText: CurrencyFormatter.symbol,
                prefixStyle: TextStyle(
                  color: pal.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final allWallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final cashWallets = allWallets.where((w) => !w.isCredit).toList();
    final creditWallets = allWallets.where((w) => w.isCredit).toList();
    final providerChips = _scopedCreditWallets(creditWallets);

    final activeTargetId =
        _targetWalletId ??
        (cashWallets.isNotEmpty ? cashWallets.first.id : null);
    final activeLoanCreditId =
        _creditWalletId ??
        (providerChips.isNotEmpty
            ? providerChips.first.id
            : (creditWallets.isNotEmpty ? creditWallets.first.id : null));

    WalletModel? activeCredit;
    if (_creditWalletId != null) {
      activeCredit = creditWallets
          .where((w) => w.id == _creditWalletId)
          .firstOrNull;
    }
    activeCredit ??= _findMatchingCreditWallet(_titleCtrl.text, providerChips);

    final amounts = _resolveMonthlyAmounts();
    final totalCommitment = amounts.fold<int>(0, (s, a) => s + a);
    final dueDay = (int.tryParse(_dueDayCtrl.text.trim()) ?? 29).clamp(1, 31);

    final startNo = _isOngoing
        ? (int.tryParse(_startNoCtrl.text.trim()) ?? 1).clamp(1, 240)
        : 1;
    final totalTenorOverride = _isOngoing
        ? (int.tryParse(_contractTotalTenorCtrl.text.trim()) ?? startNo).clamp(
            startNo,
            240,
          )
        : null;

    final now = DateTime.now();
    final offset = _startNextMonth ? 1 : 0;
    final firstMonth = DateTime(now.year, now.month + offset, 1);
    final maxDay = DateTime(firstMonth.year, firstMonth.month + 1, 0).day;
    final firstDueDate = DateTime(
      firstMonth.year,
      firstMonth.month,
      dueDay > maxDay ? maxDay : dueDay,
    );

    final rawPurchase = ThousandsSeparatorFormatter.parseNumber(
      _purchaseAmountCtrl.text,
    );
    final limitUsed = rawPurchase > 0 ? rawPurchase : totalCommitment;
    String? limitPreviewText;
    bool limitPreviewIsError = false;
    if (!_isNewDisbursement &&
        _deductCreditLimit &&
        activeCredit != null &&
        limitUsed > 0) {
      if (limitUsed > activeCredit.balance) {
        limitPreviewIsError = true;
        limitPreviewText = tr.isEn
            ? 'Amount exceeds ${activeCredit.name} limit (${CurrencyFormatter.format(activeCredit.balance)})'
            : 'Nominal melebihi sisa limit ${activeCredit.name} (${CurrencyFormatter.format(activeCredit.balance)})';
      } else {
        final nextLimit = (activeCredit.balance - limitUsed).clamp(
          0,
          90000000000000,
        );
        final modeNote = _isOngoing
            ? (tr.isEn ? 'no transaction' : 'tanpa mutasi')
            : (tr.isEn ? '+ [PayLater] tx' : '+ mutasi [PayLater]');
        limitPreviewText =
            '${tr.isEn ? 'Limit' : 'Sisa limit'} ${activeCredit.name}: ${CurrencyFormatter.format(activeCredit.balance)} → ${CurrencyFormatter.format(nextLimit)} ($modeNote)';
      }
    }

    final newTabLabel = _entryMode == 'loan'
        ? tr.newLoanTab
        : (tr.isEn ? 'New Purchase' : 'Transaksi Baru');

    final summaryPrincipal = _isNewDisbursement
        ? _resolvedPrincipal
        : (_isNewPaylater ? rawPurchase : 0);

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetDragHandle(),
            Text(
              _entryMode == 'loan'
                  ? tr.addLoanSheetTitle
                  : tr.addBillSheetTitle,
              style: TextStyle(
                color: pal.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _primaryModePill(
                  pal: pal,
                  label: tr.kindPaylater,
                  accent: pal.primary,
                  active: _entryMode == 'installment',
                  onTap: () {
                    if (_entryMode == 'installment') return;
                    HapticFeedback.selectionClick();
                    setState(() {
                      _entryMode = 'installment';
                      _startNextMonth = false;
                      _userToggledDeductLimit = false;
                      if (_isOngoing) {
                        _deductCreditLimit = false;
                        _creditWalletId = null;
                      } else {
                        _deductCreditLimit = true;
                        _syncMatchedCreditFromTitle();
                      }
                    });
                  },
                ),
                const SizedBox(width: 8),
                _primaryModePill(
                  pal: pal,
                  label: tr.kindLoan,
                  accent: pal.secondary,
                  active: _entryMode == 'loan',
                  onTap: () {
                    if (_entryMode == 'loan') return;
                    HapticFeedback.selectionClick();
                    setState(() {
                      _entryMode = 'loan';
                      _startNextMonth = !_isOngoing;
                      _userToggledDeductLimit = false;
                      if (_isOngoing) {
                        _deductCreditLimit = false;
                        _creditWalletId = null;
                      } else {
                        _deductCreditLimit = true;
                        _syncMatchedCreditFromTitle();
                      }
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: pal.surfaceLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: pal.border),
              ),
              child: Row(
                children: [
                  _statusSegment(
                    pal: pal,
                    label: newTabLabel,
                    active: !_isOngoing,
                    onTap: () {
                      if (!_isOngoing) return;
                      HapticFeedback.selectionClick();
                      setState(() {
                        _isOngoing = false;
                        _userToggledDeductLimit = false;
                        _deductCreditLimit = true;
                        if (_entryMode == 'loan') {
                          _startNextMonth = true;
                        }
                        _syncMatchedCreditFromTitle();
                      });
                    },
                  ),
                  const SizedBox(width: 4),
                  _statusSegment(
                    pal: pal,
                    label: tr.ongoingTab,
                    active: _isOngoing,
                    onTap: () {
                      if (_isOngoing) return;
                      HapticFeedback.selectionClick();
                      setState(() {
                        _isOngoing = true;
                        _startNextMonth = false;
                        _userToggledDeductLimit = false;
                        _deductCreditLimit = false;
                        if (_variableMonthly) {
                          _variableMonths = _ongoingRemainingCount.clamp(
                            1,
                            240,
                          );
                          _syncMonthControllers(_variableMonths);
                        }
                      });
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 13,
                  color: pal.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _helperCaption(tr),
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 10.5,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
            if (providerChips.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: providerChips.map((w) {
                  final active =
                      _titleCtrl.text.trim().toLowerCase() ==
                      w.name.trim().toLowerCase();
                  return InkWell(
                    onTap: () => _selectCreditProvider(w),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? pal.primary.withValues(alpha: 0.18)
                            : pal.surfaceLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: active ? pal.primary : pal.border,
                        ),
                      ),
                      child: Text(
                        '${w.name} (${w.dueDay})',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: active ? pal.primary : pal.textPrimary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _titleCtrl,
              onChanged: (_) => setState(_syncMatchedCreditFromTitle),
              textCapitalization: TextCapitalization.words,
              style: TextStyle(color: pal.textPrimary),
              decoration: InputDecoration(
                labelText: tr.providerNameLabel,
                hintText: _entryMode == 'loan' ? 'SeaBank Pinjam' : 'SPayLater',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _subNoteCtrl,
              textCapitalization: TextCapitalization.words,
              style: TextStyle(color: pal.textPrimary),
              decoration: InputDecoration(labelText: tr.subNoteLabel),
            ),
            if (_isOngoing) ...[
              const SizedBox(height: 12),
              OngoingInstallmentFields(
                startNoController: _startNoCtrl,
                totalTenorController: _contractTotalTenorCtrl,
                remainingMonths: _ongoingRemainingCount,
              ),
            ] else if (_entryMode == 'loan') ...[
              const SizedBox(height: 12),
              LoanDisbursementFields(
                disbursedController: _disbursedCtrl,
                netReceivedController: _netReceivedCtrl,
                cashWallets: cashWallets,
                creditWallets: creditWallets,
                selectedTargetWalletId: activeTargetId,
                onTargetWalletChanged: (v) =>
                    setState(() => _targetWalletId = v),
                deductCreditLimit: _deductCreditLimit,
                onDeductCreditChanged: (v) => setState(() {
                  _userToggledDeductLimit = true;
                  _deductCreditLimit = v;
                }),
                selectedCreditWalletId: activeLoanCreditId,
                onCreditWalletChanged: (v) => setState(() {
                  _creditWalletId = v;
                  _userToggledDeductLimit = true;
                }),
              ),
            ] else if (creditWallets.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildPaylaterPurchaseCard(
                pal: pal,
                tr: tr,
                creditWallets: creditWallets,
                providerChips: providerChips,
                activeCredit: activeCredit,
              ),
            ],
            const SizedBox(height: 14),
            InstallmentSchemeSection(
              isOngoing: _isOngoing,
              isNewDisbursement: _isNewDisbursement,
              isNewPaylater: _isNewPaylater,
              showSummaryCard: false,
              principalAmount: summaryPrincipal,
              netReceivedAmount: _resolvedNetReceived,
              tenorCount: amounts.length,
              variableMonthly: _variableMonthly,
              startNextMonth: _startNextMonth,
              variableMonths: _variableMonths,
              monthOffset: offset,
              startInstallmentNo: startNo,
              totalTenorOverride: totalTenorOverride,
              totalCommitment: totalCommitment,
              firstDueDate: firstDueDate,
              amountCtrl: _amountCtrl,
              tenorCtrl: _tenorCtrl,
              dueDayCtrl: _dueDayCtrl,
              monthCtrls: _monthCtrls,
              onVariableMonthlyChanged: (isVar) => setState(() {
                _variableMonthly = isVar;
                if (isVar) {
                  if (_isOngoing) {
                    _variableMonths = _ongoingRemainingCount.clamp(1, 240);
                  } else {
                    _variableMonths =
                        (int.tryParse(_tenorCtrl.text.trim()) ??
                                _variableMonths)
                            .clamp(1, 240);
                  }
                  _syncMonthControllers(_variableMonths);
                }
              }),
              onStartNextMonthChanged: (v) =>
                  setState(() => _startNextMonth = v),
              onQuickTenorSelected: (t) =>
                  setState(() => _tenorCtrl.text = '$t'),
              onDecrementMonths: () => setState(() {
                _variableMonths--;
                _syncMonthControllers(_variableMonths);
              }),
              onIncrementMonths: () => setState(() {
                _variableMonths++;
                _syncMonthControllers(_variableMonths);
              }),
              onFillAllFromFirst: _fillAllVariableFromFirst,
              onFillZeroInterest: _isNewPaylater ? _fillZeroInterest : null,
            ),
            if (_isOngoing && creditWallets.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildOngoingLimitCard(
                pal: pal,
                tr: tr,
                creditWallets: creditWallets,
                providerChips: providerChips,
                activeCredit: activeCredit,
                totalCommitment: totalCommitment,
              ),
            ],
            const SizedBox(height: 12),
            InstallmentSummaryCard(
              totalCommitment: totalCommitment,
              firstDueDate: firstDueDate,
              isNewDisbursement: _isNewDisbursement,
              isNewPaylater: _isNewPaylater,
              principalAmount: summaryPrincipal,
              netReceivedAmount: _resolvedNetReceived,
              tenorCount: amounts.length,
              limitPreviewText: limitPreviewText,
              limitPreviewIsError: limitPreviewIsError,
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMsg!,
                style: TextStyle(color: pal.danger, fontSize: 12),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: pal.primary,
                  foregroundColor: const Color(0xFF090D16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _saving ? null : _submit,
                child: Text(
                  _saving
                      ? tr.savingText
                      : (_isNewDisbursement
                            ? tr.disburseAndCreateBtn
                            : (_isOngoing
                                  ? tr.saveOngoingBtn
                                  : tr.createScheduleBtn)),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _primaryModePill({
    required AppPalette pal,
    required String label,
    required Color accent,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
          decoration: BoxDecoration(
            color: active ? accent.withValues(alpha: 0.18) : pal.surfaceLight,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: active ? accent : pal.border,
              width: active ? 1.4 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: active ? accent : pal.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusSegment({
    required AppPalette pal,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          decoration: BoxDecoration(
            color: active ? pal.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: active
                  ? pal.textSecondary.withValues(alpha: 0.35)
                  : Colors.transparent,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active ? pal.textPrimary : pal.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
