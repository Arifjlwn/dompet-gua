import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ojol_shift_model.dart';

class OjolShiftState {
  final bool isActive;
  final DateTime? shiftStart;
  final int modalTunai;
  final int modalAplikasi;
  final int orderCount;
  final List<String> activePlatforms;
  final List<ShiftExpense> expenses;
  final int tick;

  const OjolShiftState({
    this.isActive = false,
    this.shiftStart,
    this.modalTunai = 0,
    this.modalAplikasi = 0,
    this.orderCount = 0,
    this.activePlatforms = const [],
    this.expenses = const [],
    this.tick = 0,
  });

  int get totalModal => modalTunai + modalAplikasi;

  int get totalOpsExpense => expenses
      .where((e) => !e.reimbursed)
      .fold<int>(0, (sum, e) => sum + e.amount);

  int get cashSpentFromFloat => expenses
      .where((e) => e.walletId == null)
      .fold<int>(0, (sum, e) => sum + e.amount);

  int get remainingCashFloat =>
      (modalTunai - cashSpentFromFloat).clamp(0, 999999999);

  String get elapsedLabel {
    final start = shiftStart;
    if (start == null) return '00:00';
    final diff = DateTime.now().difference(start);
    if (diff.isNegative) return '00:00';
    final hrs = diff.inHours;
    final mins = diff.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = diff.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hrs > 0
        ? '${hrs.toString().padLeft(2, '0')}:$mins:$secs'
        : '$mins:$secs';
  }

  OjolShiftState copyWith({
    bool? isActive,
    DateTime? shiftStart,
    bool clearStart = false,
    int? modalTunai,
    int? modalAplikasi,
    int? orderCount,
    List<String>? activePlatforms,
    List<ShiftExpense>? expenses,
    int? tick,
  }) {
    return OjolShiftState(
      isActive: isActive ?? this.isActive,
      shiftStart: clearStart ? null : (shiftStart ?? this.shiftStart),
      modalTunai: modalTunai ?? this.modalTunai,
      modalAplikasi: modalAplikasi ?? this.modalAplikasi,
      orderCount: orderCount ?? this.orderCount,
      activePlatforms: activePlatforms ?? this.activePlatforms,
      expenses: expenses ?? this.expenses,
      tick: tick ?? this.tick,
    );
  }
}

class OjolShiftController extends StateNotifier<OjolShiftState> {
  static const String _kActiveShiftKey = 'dg_active_ojol_shift_v1';
  static const String _kLastModalTunai = 'dg_last_ojol_modal_tunai_v1';
  static const String _kLastModalApp = 'dg_last_ojol_modal_app_v1';
  Timer? _ticker;

  OjolShiftController() : super(const OjolShiftState()) {
    _restore();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && state.isActive) {
        state = state.copyWith(tick: state.tick + 1);
      }
    });
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    if (!state.isActive || state.shiftStart == null) {
      await prefs.remove(_kActiveShiftKey);
      return;
    }
    await prefs.setString(
      _kActiveShiftKey,
      jsonEncode({
        'shiftStart': state.shiftStart!.toIso8601String(),
        'modalTunai': state.modalTunai,
        'modalAplikasi': state.modalAplikasi,
        'orderCount': state.orderCount,
        'activePlatforms': state.activePlatforms,
        'expenses': state.expenses.map((e) => e.toJson()).toList(),
      }),
    );
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kActiveShiftKey);
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final startStr = map['shiftStart'] as String?;
      final parsedStart = startStr != null ? DateTime.tryParse(startStr) : null;
      if (parsedStart == null || !mounted) return;

      final rawList = (map['expenses'] as List?) ?? const [];
      final restoredExpenses = <ShiftExpense>[];
      for (final item in rawList) {
        if (item is Map) {
          restoredExpenses.add(
            ShiftExpense.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }

      final tunai = (map['modalTunai'] as num?)?.toInt() ??
          (map['modalAwal'] as num?)?.toInt() ??
          0;
      final app = (map['modalAplikasi'] as num?)?.toInt() ?? 0;

      state = OjolShiftState(
        isActive: true,
        shiftStart: parsedStart,
        modalTunai: tunai,
        modalAplikasi: app,
        orderCount: (map['orderCount'] as num?)?.toInt() ?? 0,
        activePlatforms: ((map['activePlatforms'] as List?) ?? [])
            .map((e) => '$e')
            .toList(),
        expenses: restoredExpenses,
      );
      _startTicker();
    } catch (_) {}
  }

  Future<void> startShift({
    required DateTime startTime,
    required int modalTunai,
    required int modalAplikasi,
    required List<String> activePlatforms,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLastModalTunai, modalTunai);
    await prefs.setInt(_kLastModalApp, modalAplikasi);

    state = OjolShiftState(
      isActive: true,
      shiftStart: startTime,
      modalTunai: modalTunai,
      modalAplikasi: modalAplikasi,
      orderCount: 0,
      activePlatforms: activePlatforms,
      expenses: const [],
    );
    _startTicker();
    await _persist();
  }

  Future<void> incrementOrder() async {
    if (!state.isActive) return;
    state = state.copyWith(orderCount: state.orderCount + 1);
    await _persist();
  }

  Future<void> decrementOrder() async {
    if (!state.isActive || state.orderCount <= 0) return;
    state = state.copyWith(orderCount: state.orderCount - 1);
    await _persist();
  }

  Future<void> addExpense(ShiftExpense expense) async {
    if (!state.isActive) return;
    state = state.copyWith(expenses: [...state.expenses, expense]);
    await _persist();
  }

  Future<void> removeExpenseAt(int index) async {
    if (index < 0 || index >= state.expenses.length) return;
    final next = [...state.expenses]..removeAt(index);
    state = state.copyWith(expenses: next);
    await _persist();
  }

  Future<void> endOrCancelShift() async {
    _ticker?.cancel();
    state = const OjolShiftState();
    await _persist();
  }
}

final ojolShiftProvider =
    StateNotifierProvider<OjolShiftController, OjolShiftState>(
  (_) => OjolShiftController(),
);