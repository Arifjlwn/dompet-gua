import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CustomPresetsState {
  final List<String> ojolPlatforms;
  final List<String> expenseCategories;
  final List<String> incomeCategories;
  final List<String> sideIncomeCategories;

  const CustomPresetsState({
    this.ojolPlatforms = const [],
    this.expenseCategories = const [],
    this.incomeCategories = const [],
    this.sideIncomeCategories = const [],
  });

  factory CustomPresetsState.fromJson(Map<String, dynamic> json) {
    return CustomPresetsState(
      ojolPlatforms: List<String>.from(json['ojol_platforms'] ?? const []),
      expenseCategories: List<String>.from(json['expense_categories'] ?? const []),
      incomeCategories: List<String>.from(json['income_categories'] ?? const []),
      sideIncomeCategories:
          List<String>.from(json['side_income_categories'] ?? const []),
    );
  }

  Map<String, dynamic> toJson() => {
        'ojol_platforms': ojolPlatforms,
        'expense_categories': expenseCategories,
        'income_categories': incomeCategories,
        'side_income_categories': sideIncomeCategories,
      };

  CustomPresetsState mergeWith(CustomPresetsState other) {
    List<String> union(List<String> a, List<String> b) =>
        {...a, ...b}.toList();
    return CustomPresetsState(
      ojolPlatforms: union(ojolPlatforms, other.ojolPlatforms),
      expenseCategories: union(expenseCategories, other.expenseCategories),
      incomeCategories: union(incomeCategories, other.incomeCategories),
      sideIncomeCategories:
          union(sideIncomeCategories, other.sideIncomeCategories),
    );
  }

  List<String> categoriesFor(String type) {
    if (type == 'expense') return expenseCategories;
    if (type == 'income') return incomeCategories;
    if (type == 'side_income') return sideIncomeCategories;
    return const [];
  }
}

final customPresetsProvider =
    NotifierProvider<CustomPresetsNotifier, CustomPresetsState>(
  CustomPresetsNotifier.new,
);

class CustomPresetsNotifier extends Notifier<CustomPresetsState> {
  static const _localKey = 'dompetgua_custom_presets_v1';

  @override
  CustomPresetsState build() {
    _initAndSync();
    return const CustomPresetsState();
  }

  Future<void> _initAndSync() async {
    // 1. Load cepat dari penyimpanan lokal (jalan walau offline)
    final prefs = await SharedPreferences.getInstance();
    CustomPresetsState local = const CustomPresetsState();
    final rawLocal = prefs.getString(_localKey);
    if (rawLocal != null && rawLocal.isNotEmpty) {
      try {
        local = CustomPresetsState.fromJson(
            jsonDecode(rawLocal) as Map<String, dynamic>);
        state = local;
      } catch (_) {}
    }

    // 2. Coba tarik & gabung dengan Supabase (jika internet menyala)
    try {
      final res = await Supabase.instance.client
          .from('app_settings')
          .select('id, custom_presets')
          .limit(1)
          .maybeSingle();

      if (res != null) {
        final cloudMap =
            (res['custom_presets'] as Map<String, dynamic>?) ?? {};
        final cloud = CustomPresetsState.fromJson(cloudMap);
        final merged = local.mergeWith(cloud);
        state = merged;

        // Simpan hasil gabungan ke lokal & push balik ke cloud jika ada tambahan lokal
        await prefs.setString(_localKey, jsonEncode(merged.toJson()));
        await Supabase.instance.client
            .from('app_settings')
            .update({'custom_presets': merged.toJson()}).eq('id', res['id']);
      }
    } catch (_) {
      // Offline / gagal koneksi: tetap aman pakai data lokal
    }
  }

  Future<void> _persist(CustomPresetsState next) async {
    state = next;
    // Simpan lokal dulu (instan & offline-safe)
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localKey, jsonEncode(next.toJson()));

    // Sync ke Supabase di background
    try {
      final res = await Supabase.instance.client
          .from('app_settings')
          .select('id')
          .limit(1)
          .maybeSingle();
      if (res != null) {
        await Supabase.instance.client
            .from('app_settings')
            .update({'custom_presets': next.toJson()}).eq('id', res['id']);
      }
    } catch (_) {
      // Akan otomatis tersinkron saat internet menyala kembali di _initAndSync()
    }
  }

  Future<void> addOjolPlatform(String name) async {
    final clean = name.trim();
    if (clean.isEmpty || state.ojolPlatforms.contains(clean)) return;
    await _persist(CustomPresetsState(
      ojolPlatforms: [...state.ojolPlatforms, clean],
      expenseCategories: state.expenseCategories,
      incomeCategories: state.incomeCategories,
      sideIncomeCategories: state.sideIncomeCategories,
    ));
  }

  Future<void> addCategory(String type, String label) async {
    final clean = label.trim();
    if (clean.isEmpty) return;

    if (type == 'expense' && !state.expenseCategories.contains(clean)) {
      await _persist(CustomPresetsState(
        ojolPlatforms: state.ojolPlatforms,
        expenseCategories: [...state.expenseCategories, clean],
        incomeCategories: state.incomeCategories,
        sideIncomeCategories: state.sideIncomeCategories,
      ));
    } else if (type == 'income' && !state.incomeCategories.contains(clean)) {
      await _persist(CustomPresetsState(
        ojolPlatforms: state.ojolPlatforms,
        expenseCategories: state.expenseCategories,
        incomeCategories: [...state.incomeCategories, clean],
        sideIncomeCategories: state.sideIncomeCategories,
      ));
    } else if (type == 'side_income' &&
        !state.sideIncomeCategories.contains(clean)) {
      await _persist(CustomPresetsState(
        ojolPlatforms: state.ojolPlatforms,
        expenseCategories: state.expenseCategories,
        incomeCategories: state.incomeCategories,
        sideIncomeCategories: [...state.sideIncomeCategories, clean],
      ));
    }
  }
}