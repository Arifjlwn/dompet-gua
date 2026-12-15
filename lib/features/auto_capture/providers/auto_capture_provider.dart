import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/captured_tx_candidate.dart';
import '../services/bank_notification_parser.dart';

class AutoCaptureState {
  final bool isEnabled;
  final bool hasAndroidPermission;
  final List<CapturedTxCandidate> pendingItems;
  final String? lastDebugSummary;

  const AutoCaptureState({
    this.isEnabled = true,
    this.hasAndroidPermission = false,
    this.pendingItems = const [],
    this.lastDebugSummary,
  });

  AutoCaptureState copyWith({
    bool? isEnabled,
    bool? hasAndroidPermission,
    List<CapturedTxCandidate>? pendingItems,
    String? lastDebugSummary,
  }) {
    return AutoCaptureState(
      isEnabled: isEnabled ?? this.isEnabled,
      hasAndroidPermission: hasAndroidPermission ?? this.hasAndroidPermission,
      pendingItems: pendingItems ?? this.pendingItems,
      lastDebugSummary: lastDebugSummary ?? this.lastDebugSummary,
    );
  }
}

class AutoCaptureNotifier extends StateNotifier<AutoCaptureState> {
  static const MethodChannel _channel =
      MethodChannel('id.dompetgua.app/bank_notif');
  static const String _kEnabledKey = 'dg_auto_capture_enabled_v1';
  static const String _kPendingKey = 'dg_auto_capture_pending_v1';

  final Ref _ref;

  AutoCaptureNotifier(this._ref) : super(const AutoCaptureState()) {
    _init();
  }

  Future<void> _init() async {
    await _loadLocalState();
    if (!kIsWeb) {
      _channel.setMethodCallHandler(_handleNativeCall);
      await syncFromNative();
    }
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (call.method == 'onLiveNotification' && call.arguments is String) {
      _ingestRawJsonString(call.arguments as String);
    }
  }

  Future<void> _loadLocalState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool(_kEnabledKey) ?? true;
      final rawList = prefs.getString(_kPendingKey);
      final parsed = <CapturedTxCandidate>[];
      if (rawList != null && rawList.isNotEmpty) {
        final decoded = jsonDecode(rawList);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              parsed.add(
                CapturedTxCandidate.fromJson(Map<String, dynamic>.from(item)),
              );
            }
          }
        }
      }
      if (mounted) {
        state = state.copyWith(isEnabled: enabled, pendingItems: parsed);
      }
    } catch (_) {}
  }

  Future<void> _persistPending(List<CapturedTxCandidate> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kPendingKey,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> setEnabled(bool enabled) async {
    state = state.copyWith(isEnabled: enabled);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kEnabledKey, enabled);
    } catch (_) {}
  }

  Future<void> refreshPermission() async {
    if (kIsWeb) return;
    try {
      final granted =
          await _channel.invokeMethod<bool>('isPermissionGranted') ?? false;
      if (mounted) {
        state = state.copyWith(hasAndroidPermission: granted);
      }
    } catch (_) {}
  }

  Future<void> openAndroidPermissionSettings() async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod('openPermissionSettings');
    } catch (_) {}
  }

  Future<void> syncFromNative() async {
    if (kIsWeb) return;
    await refreshPermission();
    try {
      final rawItems = await _channel
              .invokeMethod<List<dynamic>>('consumePendingNotifications') ??
          const [];
      for (final raw in rawItems) {
        if (raw is String) {
          _ingestRawJsonString(raw);
        }
      }
    } catch (_) {}
  }

  void _ingestRawJsonString(String rawJson) {
    if (!state.isEnabled) return;
    try {
      final map = jsonDecode(rawJson);
      if (map is! Map) return;
      final pkg = (map['packageName'] as String?) ?? '';
      final title = (map['title'] as String?) ?? '';
      final body = (map['body'] as String?) ?? '';
      final tsMs = (map['timestamp'] as num?)?.toInt();
      final ts = tsMs != null
          ? DateTime.fromMillisecondsSinceEpoch(tsMs)
          : DateTime.now();

      final wallets = _ref.read(walletsProvider).valueOrNull ?? [];
      final candidate = BankNotificationParser.parseNotification(
        packageName: pkg,
        title: title,
        body: body,
        timestamp: ts,
        wallets: wallets,
      );
      if (candidate != null) {
        _enqueueCandidate(candidate);
      }
    } catch (_) {}
  }

  CapturedTxCandidate? simulateBankNotification({
    required String packageName,
    required String title,
    required String body,
  }) {
    final wallets = _ref.read(walletsProvider).valueOrNull ?? [];
    final candidate = BankNotificationParser.parseNotification(
      packageName: packageName,
      title: title,
      body: body,
      timestamp: DateTime.now(),
      wallets: wallets,
      isSimulated: true,
    );

    if (candidate == null) {
      state = state.copyWith(
        lastDebugSummary:
            'GAGAL PARSE: Tidak ditemukan nominal Rp/IDR valid pada teks notifikasi.',
      );
      return null;
    }

    _enqueueCandidate(candidate);
    state = state.copyWith(
      lastDebugSummary:
          'TERDETEKSI [${candidate.providerName}] • ${candidate.type == 'income' ? '+' : '-'}Rp ${candidate.amount} • ${candidate.merchantOrTitle} (${candidate.suggestedCategory})',
    );
    return candidate;
  }

  void _enqueueCandidate(CapturedTxCandidate candidate) {
    final isDup = state.pendingItems.any((e) =>
        e.amount == candidate.amount &&
        e.merchantOrTitle == candidate.merchantOrTitle &&
        e.capturedAt.difference(candidate.capturedAt).inSeconds.abs() < 15);
    if (isDup) return;

    final next = [candidate, ...state.pendingItems].take(15).toList();
    state = state.copyWith(pendingItems: next);
    _persistPending(next);
  }

  Future<bool> confirmCandidate(
    CapturedTxCandidate item, {
    String? overrideWalletId,
  }) async {
    final wallets = _ref.read(walletsProvider).valueOrNull ?? [];
    final nonCredit = wallets.where((w) => !w.isCredit).toList();
    if (nonCredit.isEmpty) return false;

    final targetId = overrideWalletId ??
        item.matchedWalletId ??
        nonCredit.first.id;
    final wallet = nonCredit.firstWhere(
      (w) => w.id == targetId,
      orElse: () => nonCredit.first,
    );

    final prefix = item.suggestedCategory.isNotEmpty
        ? '[${item.suggestedCategory}] '
        : '';
    final note = '$prefix${item.merchantOrTitle}';

    await _ref.read(transactionsProvider.notifier).addTransaction(
          walletId: wallet.id,
          currentWalletBalance: wallet.balance,
          type: item.type,
          amount: item.amount,
          note: note,
          createdAt: item.capturedAt.toUtc(),
        );

    dismissCandidate(item.id);
    return true;
  }

  void dismissCandidate(String id) {
    final next = state.pendingItems.where((e) => e.id != id).toList();
    state = state.copyWith(pendingItems: next);
    _persistPending(next);
  }

  void clearAll() {
    state = state.copyWith(pendingItems: const []);
    _persistPending(const []);
  }
}

final autoCaptureProvider =
    StateNotifierProvider<AutoCaptureNotifier, AutoCaptureState>(
  (ref) => AutoCaptureNotifier(ref),
);