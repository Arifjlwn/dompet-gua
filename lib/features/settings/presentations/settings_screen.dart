import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../models/app_settings_model.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _paydayCtrl = TextEditingController();
  final _pctCtrl = TextEditingController();
  final _dividerCtrl = TextEditingController();
  final _reminderCtrl = TextEditingController();
  final _emailsCtrl = TextEditingController();
  bool _initialized = false;

  @override
  void dispose() {
    _paydayCtrl.dispose();
    _pctCtrl.dispose();
    _dividerCtrl.dispose();
    _reminderCtrl.dispose();
    _emailsCtrl.dispose();
    super.dispose();
  }

  void _fill(AppSettingsModel s) {
    if (_initialized) return;
    _paydayCtrl.text = s.paydayDate.toString();
    _pctCtrl.text = s.sideIncomeTargetPct.toStringAsFixed(0);
    _dividerCtrl.text = s.weeklyDivider.toString();
    _reminderCtrl.text = s.reminderDaysBefore.toString();
    _emailsCtrl.text = s.reportEmails.join(', ');
    _initialized = true;
  }

  Future<void> _save(AppSettingsModel current) async {
    final payday = int.tryParse(_paydayCtrl.text.trim()) ?? current.paydayDate;
    final pct = double.tryParse(_pctCtrl.text.trim()) ?? current.sideIncomeTargetPct;
    final div = int.tryParse(_dividerCtrl.text.trim()) ?? current.weeklyDivider;
    final rem = int.tryParse(_reminderCtrl.text.trim()) ?? current.reminderDaysBefore;
    final emails = _emailsCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    await ref.read(settingsProvider.notifier).save(AppSettingsModel(
          id: current.id,
          paydayDate: payday.clamp(1, 31),
          sideIncomeTargetPct: pct.clamp(0, 100),
          weeklyDivider: div.clamp(1, 31),
          reminderDaysBefore: rem.clamp(0, 14),
          reportEmails: emails,
        ));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan tersimpan ke cloud')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncSettings = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Dinamis')),
      body: asyncSettings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Gagal memuat: $e')),
        data: (s) {
          _fill(s);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _field('Tanggal Gajian (1-31)', _paydayCtrl, TextInputType.number),
              _field('Target Sampingan / Ojol (% dari Cicilan)', _pctCtrl, TextInputType.number),
              _field('Pembagi Target Mingguan (misal: 4)', _dividerCtrl, TextInputType.number),
              _field('Pengingat Cicilan (H-berapa hari)', _reminderCtrl, TextInputType.number),
              _field('Email Laporan (pisah koma untuk Suami & Istri)', _emailsCtrl, TextInputType.emailAddress),
              const SizedBox(height: 20),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.background,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => _save(s),
                  child: const Text('Simpan Pengaturan', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, TextInputType type) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: ctrl,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: AppColors.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.border),
          ),
        ),
      ),
    );
  }
}