import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import 'settings_section_card.dart';

class SettingsDataLegalCards extends ConsumerWidget {
  final VoidCallback onExportCsv;
  final Future<void> Function() onResetTransactions;

  const SettingsDataLegalCards({
    super.key,
    required this.onExportCsv,
    required this.onResetTransactions,
  });

  void _showLegalDialog(BuildContext context, String title, String body) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Text(
            body,
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 12, height: 1.5),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    bool processing = false;
    String? dlgError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Hapus Semua Riwayat Transaksi?',
              style: TextStyle(fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Seluruh catatan mutasi transaksi akan dihapus permanen (saldo dompet saat ini tidak berubah).',
                style: TextStyle(fontSize: 13),
              ),
              if (dlgError != null) ...[
                const SizedBox(height: 12),
                Text(dlgError!,
                    style:
                        const TextStyle(color: AppColors.danger, fontSize: 11)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: processing ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: processing
                  ? null
                  : () async {
                      setDlgState(() {
                        processing = true;
                        dlgError = null;
                      });
                      try {
                        await onResetTransactions();
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        setDlgState(() {
                          processing = false;
                          dlgError = 'Error reset transaksi: $e';
                        });
                      }
                    },
              child:
                  Text(processing ? 'Menghapus...' : 'Hapus Semua Transaksi'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(appStringsProvider);

    return Column(
      children: [
        SettingsSectionCard(
          title: tr.secData,
          icon: Icons.storage_rounded,
          children: [
            SettingsActionTile(
              icon: Icons.table_chart_rounded,
              accentColor: AppColors.secondary,
              title: 'Ekspor Mutasi ke CSV',
              subtitle: 'Salin laporan untuk Excel / Google Sheets',
              onTap: onExportCsv,
            ),
            const Divider(color: AppColors.border, height: 16),
            SettingsActionTile(
              icon: Icons.delete_sweep_rounded,
              accentColor: AppColors.danger,
              title: 'Bersihkan Riwayat Transaksi',
              subtitle: 'Hapus catatan mutasi uji coba (saldo tetap aman)',
              onTap: () => _confirmReset(context),
              isDanger: true,
            ),
          ],
        ),
        const SizedBox(height: 16),
        SettingsSectionCard(
          title: tr.secLegal,
          icon: Icons.shield_outlined,
          children: [
            SettingsActionTile(
              icon: Icons.privacy_tip_outlined,
              accentColor: AppColors.primary,
              title: 'Kebijakan Privasi',
              subtitle: 'Perlindungan & enkripsi data keuangan pengguna',
              onTap: () => _showLegalDialog(
                context,
                'Kebijakan Privasi DompetGua',
                'Seluruh data transaksi, saldo dompet, dan jadwal cicilan disimpan secara terenkripsi untuk keperluan pencatatan keuangan pribadi pengguna. DompetGua tidak pernah menjual data finansial kepada pihak ketiga maupun mengakses kredensial perbankan secara langsung.',
              ),
            ),
            const Divider(color: AppColors.border, height: 16),
            SettingsActionTile(
              icon: Icons.description_outlined,
              accentColor: AppColors.secondary,
              title: 'Ketentuan Layanan',
              subtitle: 'Aturan penggunaan aplikasi DompetGua',
              onTap: () => _showLegalDialog(
                context,
                'Ketentuan Layanan',
                'DompetGua adalah alat bantu pencatatan dan perencanaan keuangan personal. Perhitungan sisa aman harian dan estimasi cicilan bersifat informatif sesuai data yang dicatat oleh pengguna.',
              ),
            ),
            const SizedBox(height: 10),
            const Center(
              child: Text(
                'DompetGua v1.0.0 • Build Production',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
              ),
            ),
          ],
        ),
      ],
    );
  }
}