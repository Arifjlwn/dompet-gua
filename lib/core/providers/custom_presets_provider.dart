import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CustomPresetsState {
  final List<String> ojolPlatforms;
  final List<String> expenseCategories;
  final List<String> incomeCategories;
  final List<String> sideIncomeCategories;
  final List<String> hiddenCategories;
  final Map<String, String> categoryIcons;

  const CustomPresetsState({
    this.ojolPlatforms = const [],
    this.expenseCategories = const [],
    this.incomeCategories = const [],
    this.sideIncomeCategories = const [],
    this.hiddenCategories = const [],
    this.categoryIcons = const {},
  });

  factory CustomPresetsState.fromJson(Map<String, dynamic> json) {
    final rawIcons = json['category_icons'];
    final iconMap = <String, String>{};
    if (rawIcons is Map) {
      rawIcons.forEach((k, v) {
        if (k != null && v != null) {
          iconMap[k.toString()] = v.toString();
        }
      });
    }

    return CustomPresetsState(
      ojolPlatforms: List<String>.from(json['ojol_platforms'] ?? const []),
      expenseCategories:
          List<String>.from(json['expense_categories'] ?? const []),
      incomeCategories:
          List<String>.from(json['income_categories'] ?? const []),
      sideIncomeCategories:
          List<String>.from(json['side_income_categories'] ?? const []),
      hiddenCategories:
          List<String>.from(json['hidden_categories'] ?? const []),
      categoryIcons: iconMap,
    );
  }

  Map<String, dynamic> toJson() => {
        'ojol_platforms': ojolPlatforms,
        'expense_categories': expenseCategories,
        'income_categories': incomeCategories,
        'side_income_categories': sideIncomeCategories,
        'hidden_categories': hiddenCategories,
        'category_icons': categoryIcons,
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
      hiddenCategories: union(hiddenCategories, other.hiddenCategories),
      categoryIcons: {...other.categoryIcons, ...categoryIcons},
    );
  }

  List<String> categoriesFor(String type) {
    if (type == 'expense') return expenseCategories;
    if (type == 'income') return incomeCategories;
    if (type == 'side_income') return sideIncomeCategories;
    return const [];
  }

  bool isHidden(String type, String label) {
    return hiddenCategories.contains('$type::$label');
  }

  bool hasHiddenIn(String type) {
    return hiddenCategories.any((e) => e.startsWith('$type::'));
  }

  String? iconKeyFor(String type, String label) {
    return categoryIcons['$type::$label'] ?? categoryIcons[label];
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

        await prefs.setString(_localKey, jsonEncode(merged.toJson()));
        await Supabase.instance.client
            .from('app_settings')
            .update({'custom_presets': merged.toJson()}).eq('id', res['id']);
      }
    } catch (_) {}
  }

  Future<void> _persist(CustomPresetsState next) async {
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localKey, jsonEncode(next.toJson()));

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
    } catch (_) {}
  }

  Future<void> addOjolPlatform(String name) async {
    final clean = name.trim();
    if (clean.isEmpty || state.ojolPlatforms.contains(clean)) return;
    await _persist(CustomPresetsState(
      ojolPlatforms: [...state.ojolPlatforms, clean],
      expenseCategories: state.expenseCategories,
      incomeCategories: state.incomeCategories,
      sideIncomeCategories: state.sideIncomeCategories,
      hiddenCategories: state.hiddenCategories,
      categoryIcons: state.categoryIcons,
    ));
  }

  Future<void> addCategory(
    String type,
    String label, {
    String? iconKey,
  }) async {
    final clean = label.trim();
    if (clean.isEmpty) return;

    final hiddenKey = '$type::$clean';
    final nextHidden =
        state.hiddenCategories.where((e) => e != hiddenKey).toList();
    final nextIcons = Map<String, String>.from(state.categoryIcons);
    if (iconKey != null && iconKey.isNotEmpty) {
      nextIcons[hiddenKey] = iconKey;
      nextIcons[clean] = iconKey;
    }

    var nextExpense = state.expenseCategories;
    var nextIncome = state.incomeCategories;
    var nextSide = state.sideIncomeCategories;

    if (type == 'expense' && !nextExpense.contains(clean)) {
      nextExpense = [...nextExpense, clean];
    } else if (type == 'income' && !nextIncome.contains(clean)) {
      nextIncome = [...nextIncome, clean];
    } else if (type == 'side_income' && !nextSide.contains(clean)) {
      nextSide = [...nextSide, clean];
    }

    await _persist(CustomPresetsState(
      ojolPlatforms: state.ojolPlatforms,
      expenseCategories: nextExpense,
      incomeCategories: nextIncome,
      sideIncomeCategories: nextSide,
      hiddenCategories: nextHidden,
      categoryIcons: nextIcons,
    ));
  }

  Future<void> removeCategory(
    String type,
    String label, {
    required bool isDefault,
  }) async {
    final clean = label.trim();
    if (clean.isEmpty) return;

    final hiddenKey = '$type::$clean';
    final nextHidden = isDefault
        ? {...state.hiddenCategories, hiddenKey}.toList()
        : state.hiddenCategories.where((e) => e != hiddenKey).toList();

    final nextIcons = Map<String, String>.from(state.categoryIcons)
      ..remove(hiddenKey);

    var nextExpense = state.expenseCategories;
    var nextIncome = state.incomeCategories;
    var nextSide = state.sideIncomeCategories;

    if (type == 'expense') {
      nextExpense = nextExpense.where((e) => e != clean).toList();
    } else if (type == 'income') {
      nextIncome = nextIncome.where((e) => e != clean).toList();
    } else if (type == 'side_income') {
      nextSide = nextSide.where((e) => e != clean).toList();
    }

    await _persist(CustomPresetsState(
      ojolPlatforms: state.ojolPlatforms,
      expenseCategories: nextExpense,
      incomeCategories: nextIncome,
      sideIncomeCategories: nextSide,
      hiddenCategories: nextHidden,
      categoryIcons: nextIcons,
    ));
  }

  Future<void> restoreDefaultCategories(String type) async {
    final nextHidden = state.hiddenCategories
        .where((e) => !e.startsWith('$type::'))
        .toList();
    await _persist(CustomPresetsState(
      ojolPlatforms: state.ojolPlatforms,
      expenseCategories: state.expenseCategories,
      incomeCategories: state.incomeCategories,
      sideIncomeCategories: state.sideIncomeCategories,
      hiddenCategories: nextHidden,
      categoryIcons: state.categoryIcons,
    ));
  }
}