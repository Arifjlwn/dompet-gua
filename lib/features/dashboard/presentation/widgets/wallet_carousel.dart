import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/presentation/add_wallet_sheet.dart';
import '../../../wallets/providers/wallet_provider.dart';

class WalletCarousel extends ConsumerStatefulWidget {
  final List<WalletModel> wallets;
  final String? selectedCategory;
  final ValueChanged<String>? onCategoryChanged;

  const WalletCarousel({
    super.key,
    required this.wallets,
    this.selectedCategory,
    this.onCategoryChanged,
  });

  @override
  ConsumerState<WalletCarousel> createState() => _WalletCarouselState();
}

class _WalletCarouselState extends ConsumerState<WalletCarousel> {
  String _localTab = 'all'; // all | bank_cash | ewallet | nfc_card

  String get _selectedTab => widget.selectedCategory ?? _localTab;

  int _typePriority(String type) {
    switch (type) {
      case 'bank':
        return 1;
      case 'ewallet':
        return 2;
      case 'nfc_card':
        return 3;
      case 'cash':
        return 4;
      default:
        return 5;
    }
  }

  String _typeLabel(String type) {
    switch (type) {
      case 'bank':
        return 'REKENING BANK';
      case 'ewallet':
        return 'E-WALLET';
      case 'nfc_card':
        return 'KARTU NFC';
      case 'cash':
        return 'UANG TUNAI';
      default:
        return type.toUpperCase();
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'bank':
        return Icons.account_balance_rounded;
      case 'ewallet':
        return Icons.account_balance_wallet_rounded;
      case 'nfc_card':
        return Icons.contactless_rounded;
      case 'cash':
        return Icons.payments_rounded;
      default:
        return Icons.credit_card_rounded;
    }
  }

  Color _cardColor(WalletModel w) {
    final lower = w.name.toLowerCase();
    if (lower.contains('bca') || lower.contains('flazz')) {
      return const Color(0xFF1D4ED8);
    }
    if (lower.contains('mandiri') || lower.contains('emoney') || lower.contains('e-money')) {
      return const Color(0xFF0369A1);
    }
    if (lower.contains('bni') || lower.contains('tapcash') || lower.contains('seabank')) {
      return const Color(0xFFEA580C);
    }
    if (lower.contains('bri') || lower.contains('brizzi')) {
      return const Color(0xFF1E40AF);
    }
    if (lower.contains('jago') || lower.contains('ovo')) {
      return const Color(0xFF7C3AED);
    }
    if (lower.contains('gopay') || lower.contains('dana')) {
      return const Color(0xFF0D9488);
    }

    switch (w.walletType) {
      case 'bank':
        return const Color(0xFF2563EB);
      case 'ewallet':
        return const Color(0xFF0D9488);
      case 'nfc_card':
        return const Color(0xFFD97706);
      case 'cash':
        return const Color(0xFF16A34A);
      default:
        return AppColors.primary;
    }
  }

  void _openSheet([WalletModel? wallet]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AddWalletSheet(existing: wallet),
    );
  }

  Future<void> _showCardActions(WalletModel w) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(w.name,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                '${_typeLabel(w.walletType)} • ${CurrencyFormatter.format(w.balance)}',
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.edit_rounded, color: AppColors.primary),
                title: Text(
                  w.walletType == 'nfc_card'
                      ? 'Update Saldo via NFC / Edit Kartu'
                      : 'Edit Nama & Saldo Dompet',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _openSheet(w);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_outline_rounded,
                    color: AppColors.danger),
                title: const Text('Hapus Dompet / Kartu',
                    style: TextStyle(
                        color: AppColors.danger, fontWeight: FontWeight.w700)),
                onTap: () async {
                  Navigator.pop(ctx);
                  await ref.read(walletsProvider.notifier).deleteWallet(w.id);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sortedAll = [...widget.wallets]..sort((a, b) {
        final p =
            _typePriority(a.walletType).compareTo(_typePriority(b.walletType));
        if (p != 0) return p;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    final filtered = sortedAll.where((w) {
      if (_selectedTab == 'bank_cash') {
        return w.walletType == 'bank' || w.walletType == 'cash';
      }
      if (_selectedTab == 'ewallet') return w.walletType == 'ewallet';
      if (_selectedTab == 'nfc_card') return w.walletType == 'nfc_card';
      return true;
    }).toList();

    final tabSubtotal = filtered.fold<int>(0, (sum, w) => sum + w.balance);

    final bankCashCount = sortedAll
        .where((w) => w.walletType == 'bank' || w.walletType == 'cash')
        .length;
    final ewalletCount =
        sortedAll.where((w) => w.walletType == 'ewallet').length;
    final nfcCount =
        sortedAll.where((w) => w.walletType == 'nfc_card').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'DOMPET & KARTU SAYA',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
              ),
            ),
            InkWell(
              onTap: () => _openSheet(),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  '+ Tambah',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _categoryTab('all', 'Semua (${sortedAll.length})'),
              const SizedBox(width: 6),
              _categoryTab('bank_cash', 'Bank & Tunai ($bankCashCount)'),
              const SizedBox(width: 6),
              _categoryTab('ewallet', 'E-Wallet ($ewalletCount)'),
              const SizedBox(width: 6),
              _categoryTab('nfc_card', 'Kartu NFC ($nfcCount)'),
            ],
          ),
        ),
        if (_selectedTab != 'all' && filtered.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Subtotal kategori ini: ${CurrencyFormatter.format(tabSubtotal)}',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: 10),
        if (filtered.isEmpty)
          InkWell(
            onTap: () => _openSheet(),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                widget.wallets.isEmpty
                    ? 'Belum ada dompet. Ketuk + Tambah untuk mulai.'
                    : 'Belum ada kartu/dompet di kategori ini. Ketuk + Tambah.',
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 13),
              ),
            ),
          )
        else
          SizedBox(
            height: 138,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final w = filtered[i];
                final baseColor = _cardColor(w);
                final isNfc = w.walletType == 'nfc_card';

                return InkWell(
                  onTap: () => _showCardActions(w),
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    width: 196,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          baseColor.withValues(alpha: 0.92),
                          baseColor.withValues(alpha: 0.55),
                          const Color(0xFF0F172A),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _typeLabel(w.walletType),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                            Icon(
                              _typeIcon(w.walletType),
                              color: isNfc
                                  ? const Color(0xFFFDE047)
                                  : Colors.white.withValues(alpha: 0.9),
                              size: 20,
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              w.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 3),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                CurrencyFormatter.format(w.balance),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _categoryTab(String key, String label) {
    final active = _selectedTab == key;
    return InkWell(
      onTap: () {
        setState(() => _localTab = key);
        widget.onCategoryChanged?.call(key);
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withValues(alpha: 0.2)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}