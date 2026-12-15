import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/providers/custom_presets_provider.dart';
import '../../transactions/presentation/widgets/category_chip_selector.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../models/captured_tx_candidate.dart';
import '../services/bank_notification_parser.dart';
import '../services/receipt_ocr_service.dart';

class AutoCaptureState {
  final List<CapturedTxCandidate> pendingItems;
  final CapturedTxCandidate? latestSharedCandidate;
  final String? lastDebugSummary;

  const AutoCaptureState({
    this.pendingItems = const [],
    this.latestSharedCandidate,
    this.lastDebugSummary,
  });

  AutoCaptureState copyWith({
    List<CapturedTxCandidate>? pendingItems,
    CapturedTxCandidate? latestSharedCandidate,
    bool clearSharedCandidate = false,
    String? lastDebugSummary,
  }) {
    return AutoCaptureState(
      pendingItems: pendingItems ?? this.pendingItems,
      latestSharedCandidate: clearSharedCandidate
          ? null
          : (latestSharedCandidate ?? this.latestSharedCandidate),
      lastDebugSummary: lastDebugSummary ?? this.lastDebugSummary,
    );
  }
}

class AutoCaptureNotifier extends StateNotifier<AutoCaptureState> {
  static const MethodChannel _channel =
      MethodChannel('id.dompetgua.app/share_capture');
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
    if (call.method == 'onSharedPayload' && call.arguments is String) {
      await _ingestSharedJson(call.arguments as String);
    }
  }

  Future<void> _loadLocalState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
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
        state = state.copyWith(pendingItems: parsed);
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

  List<String> _allActiveCategories() {
    final presets = _ref.read(customPresetsProvider);
    final result = <String>[];
    for (final type in ['expense', 'income']) {
      final defaults = CategoryChipSelector.defaultCategories[type] ?? const [];
      for (final d in defaults) {
        final lbl = d['label'] as String;
        if (!presets.isHidden(type, lbl)) result.add(lbl);
      }
      result.addAll(presets.categoriesFor(type));
    }
    return result;
  }

  Future<void> syncFromNative() async {
    if (kIsWeb) return;
    try {
      final rawItems = await _channel
              .invokeMethod<List<dynamic>>('consumePendingShares') ??
          const [];
      for (final raw in rawItems) {
        if (raw is String) {
          await _ingestSharedJson(raw);
        }
      }
    } catch (_) {}
  }

  Future<void> _ingestSharedJson(String rawJson) async {
    try {
      final map = jsonDecode(rawJson);
      if (map is! Map) return;
      final kind = (map['kind'] as String?) ?? '';
      final wallets = _ref.read(walletsProvider).valueOrNull ?? [];
      final categories = _allActiveCategories();

      CapturedTxCandidate? candidate;
      if (kind == 'image') {
        final path = (map['path'] as String?) ?? '';
        if (path.isNotEmpty) {
          final res = await ReceiptOcrService.parseImagePath(
            path,
            wallets: wallets,
            availableCategories: categories,
          );
          candidate = res.candidate;
        }
      } else if (kind == 'text') {
        final title = (map['title'] as String?) ?? '';
        final body = (map['body'] as String?) ?? '';
        candidate = BankNotificationParser.parseNotification(
          packageName: 'android.share',
          title: title,
          body: body,
          wallets: wallets,
          availableCategories: categories,
        );
      }

      if (candidate != null) {
        _enqueueCandidate(candidate, openSheetImmediately: true);
      }
    } catch (_) {}
  }

  void clearLatestSharedCandidate() {
    state = state.copyWith(clearSharedCandidate: true);
  }

  CapturedTxCandidate? simulateBankNotification({
    required String packageName,
    required String title,
    required String body,
  }) {
    final wallets = _ref.read(walletsProvider).valueOrNull ?? [];
    final categories = _allActiveCategories();
    final candidate = BankNotificationParser.parseNotification(
      packageName: packageName,
      title: title,
      body: body,
      timestamp: DateTime.now(),
      wallets: wallets,
      availableCategories: categories,
      isSimulated: true,
    );

    if (candidate == null) {
      state = state.copyWith(
        lastDebugSummary:
            'GAGAL PARSE: Tidak ditemukan nominal Rp/IDR valid pada teks.',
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

  void _enqueueCandidate(
    CapturedTxCandidate candidate, {
    bool openSheetImmediately = false,
  }) {
    final isDup = state.pendingItems.any((e) =>
        e.amount == candidate.amount &&
        e.merchantOrTitle == candidate.merchantOrTitle &&
        e.capturedAt.difference(candidate.capturedAt).inSeconds.abs() < 15);
    if (isDup) return;

    final next = [candidate, ...state.pendingItems].take(15).toList();
    state = state.copyWith(
      pendingItems: next,
      latestSharedCandidate: openSheetImmediately ? candidate : null,
    );
    _persistPending(next);
  }

  Future<bool> confirmCandidate(
    CapturedTxCandidate item, {
    String? overrideWalletId,
  }) async {
    final wallets = _ref.read(walletsProvider).valueOrNull ?? [];
    final nonCredit = wallets.where((w) => !w.isCredit).toList();
    if (nonCredit.isEmpty) return false;

    final targetId =
        overrideWalletId ?? item.matchedWalletId ?? nonCredit.first.id;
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
}

final autoCaptureProvider =
    StateNotifierProvider<AutoCaptureNotifier, AutoCaptureState>(
  (ref) => AutoCaptureNotifier(ref),
);