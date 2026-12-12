import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/providers/credit_limit_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/presentation/add_wallet_sheet.dart';
import '../../../wallets/providers/wallet_provider.dart';
import 'wallet_card_item.dart';

class WalletCarousel extends ConsumerStatefulWidget {
  final List<WalletModel> wallets;
  final String? selectedCategory;
  final ValueChanged<String>? onCategoryChanged;
  final String? selectedWalletId;
  final ValueChanged<String?>? onWalletSelected;

  const WalletCarousel({
    super.key,
    required this.wallets,
    this.selectedCategory,
    this.onCategoryChanged,
    this.selectedWalletId,
    this.onWalletSelected,
  });

  @override
  ConsumerState<WalletCarousel> createState() => _WalletCarouselState();
}

class _WalletCarouselState extends ConsumerState<WalletCarousel> {
  String _localTab = 'all';

  String get _selectedTab => widget.selectedCategory ?? _localTab;

  int _typePriority(String type) {
    switch (type) {
      case 'bank':
        return 1;
      case 'ewallet':
        return 2;
      case 'nfc_card':
        return 3;
      case 'credit':
        return 4;
      case 'cash':
        return 5;
      default:
        return 6;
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
    final isSelected = widget.selectedWalletId == w.id;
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
                w.isCredit
                    ? 'Sisa Limit: ${CurrencyFormatter.format(w.balance)}'
                    : CurrencyFormatter.format(w.balance),
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  isSelected
                      ? Icons.filter_alt_off_rounded
                      : Icons.filter_alt_rounded,
                  color: AppColors.primary,
                ),
                title: Text(
                  isSelected
                      ? 'Tampilkan Semua Mutasi'
                      : 'Filter Mutasi Khusus ${w.name}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onWalletSelected?.call(isSelected ? null : w.id);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading:
                    const Icon(Icons.edit_rounded, color: AppColors.primary),
                title: Text(
                  w.isCredit
                      ? 'Edit Limit & Jatuh Tempo'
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
                  if (isSelected) widget.onWalletSelected?.call(null);
                  await ref.read(creditLimitProvider.notifier).removeMeta(w.id);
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
      if (_selectedTab == 'credit') return w.isCredit;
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
    final creditCount = sortedAll.where((w) => w.isCredit).length;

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
              const SizedBox(width: 6),
              _categoryTab('credit', 'Kredit & PayLater ($creditCount)'),
            ],
          ),
        ),
        if (_selectedTab != 'all' && filtered.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            _selectedTab == 'credit'
                ? 'Total sisa limit kredit: ${CurrencyFormatter.format(tabSubtotal)}'
                : 'Subtotal kategori ini: ${CurrencyFormatter.format(tabSubtotal)}',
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
                    : 'Belum ada kartu/dompet di kategori ini.',
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 13),
              ),
            ),
          )
        else
          SizedBox(
            height: 156,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final w = filtered[i];
                final isSelected = widget.selectedWalletId == w.id;
                return WalletCardItem(
                  wallet: w,
                  isSelected: isSelected,
                  onTap: () =>
                      widget.onWalletSelected?.call(isSelected ? null : w.id),
                  onMoreTap: () => _showCardActions(w),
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
        widget.onWalletSelected?.call(null);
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