import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../../features/installments/models/installment_model.dart';
import '../utils/currency_formatter.dart';

class BillNotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static const MethodChannel _widgetChannel =
      MethodChannel('id.dompetgua.app/widgets');
  static bool _initialized = false;
  static bool _askedPermissionOnce = false;

  static const _channelId = 'dompetgua_bill_reminders_v1';
  static const _channelName = 'Pengingat Jatuh Tempo Cicilan';
  static const _channelDesc =
      'Notifikasi pengingat tagihan cicilan & PayLater sebelum jatuh tempo';
  static const _kTaskbarEnabledKey = 'dg_taskbar_widget_enabled_v1';

  static final StreamController<String> _quickActionController =
      StreamController<String>.broadcast();
  static Stream<String> get quickActionStream => _quickActionController.stream;

  static String? _pendingLaunchAction;
  static String? consumePendingLaunchAction() {
    final v = _pendingLaunchAction;
    _pendingLaunchAction = null;
    return v;
  }

  static String? _lastWidgetSignature;
  static ({
    int safeRemaining,
    int dailySafe,
    int totalBalance,
    String languageCode,
  })? _lastWidgetSnapshot;

  static NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/launcher_icon',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

  static Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      _configureLocalTimezone();

      const androidInit = AndroidInitializationSettings('@mipmap/launcher_icon');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
        macOS: darwinInit,
      );

      await _plugin.initialize(settings: initSettings);

      if (defaultTargetPlatform == TargetPlatform.android) {
        _widgetChannel.setMethodCallHandler((call) async {
          if (call.method == 'onQuickAction' && call.arguments is String) {
            final act = call.arguments as String;
            _pendingLaunchAction = act;
            _quickActionController.add(act);
          }
        });
        final pending = await _widgetChannel
            .invokeMethod<String>('consumePendingQuickAction');
        if (pending != null && pending.isNotEmpty) {
          _pendingLaunchAction = pending;
        }
      }

      _initialized = true;
    } catch (_) {}
  }

  static void _configureLocalTimezone() {
    final offset = DateTime.now().timeZoneOffset;
    final hours = offset.inMinutes / 60.0;
    String resolved = 'Asia/Jakarta';
    if ((hours - 7.0).abs() < 0.1) {
      resolved = 'Asia/Jakarta';
    } else if ((hours - 8.0).abs() < 0.1) {
      resolved = 'Asia/Makassar';
    } else if ((hours - 9.0).abs() < 0.1) {
      resolved = 'Asia/Jayapura';
    } else {
      final targetMs = offset.inMilliseconds;
      for (final entry in tz.timeZoneDatabase.locations.entries) {
        if (entry.value.currentTimeZone.offset == targetMs) {
          resolved = entry.key;
          break;
        }
      }
    }
    tz.setLocalLocation(tz.getLocation(resolved));
  }

  static Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await init();
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin =
            _plugin.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        return await androidPlugin?.requestNotificationsPermission() ?? true;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        return await iosPlugin?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            true;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isTaskbarWidgetEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_kTaskbarEnabledKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> setTaskbarWidgetEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kTaskbarEnabledKey, enabled);
    } catch (_) {}

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    if (!enabled) {
      _lastWidgetSignature = null;
      try {
        await _widgetChannel.invokeMethod('cancelTaskbar');
      } catch (_) {}
      return;
    }

    await requestPermission();
    _lastWidgetSignature = null;
    final snap = _lastWidgetSnapshot;
    await updateTaskbarAndHomeWidgets(
      safeRemaining: snap?.safeRemaining ?? 0,
      dailySafe: snap?.dailySafe ?? 0,
      totalBalance: snap?.totalBalance ?? 0,
      languageCode: snap?.languageCode ?? 'id',
      force: true,
    );
  }

  static Future<void> updateTaskbarAndHomeWidgets({
    required int safeRemaining,
    required int dailySafe,
    required int totalBalance,
    String languageCode = 'id',
    bool force = false,
  }) async {
    _lastWidgetSnapshot = (
      safeRemaining: safeRemaining,
      dailySafe: dailySafe,
      totalBalance: totalBalance,
      languageCode: languageCode,
    );

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await init();

    final enabled = await isTaskbarWidgetEnabled();
    if (enabled && !_askedPermissionOnce) {
      _askedPermissionOnce = true;
      await requestPermission();
    }

    final sig = '$safeRemaining|$dailySafe|$totalBalance|$enabled|$languageCode';
    if (!force && sig == _lastWidgetSignature) return;

    final isEn = languageCode == 'en';
    final safeText = CurrencyFormatter.format(safeRemaining);
    final dailyText =
        '${CurrencyFormatter.format(dailySafe)}/${isEn ? 'day' : 'hr'}';
    final balanceText = CurrencyFormatter.format(totalBalance);

    try {
      await _widgetChannel.invokeMethod('updateWidgets', {
        'safeText': safeText,
        'dailyText': dailyText,
        'balanceText': balanceText,
        'taskbarEnabled': enabled,
      });
      _lastWidgetSignature = sig;
    } catch (_) {}
  }

  static Future<void> sendTestNotification({String languageCode = 'id'}) async {
    if (kIsWeb) return;
    await requestPermission();
    final isEn = languageCode == 'en';
    try {
      await _plugin.show(
        id: 990001,
        title: isEn
            ? 'DompetGua Reminder Active'
            : 'Pengingat DompetGua Aktif',
        body: isEn
            ? 'You will receive bill alerts automatically before your installment due dates.'
            : 'Notifikasi pengingat cicilan & PayLater siap muncul otomatis sebelum jatuh tempo.',
        notificationDetails: _details,
      );
    } catch (_) {}
  }

  static Future<void> syncBillReminders({
    required ScheduleList schedules,
    required int reminderDaysBefore,
    String languageCode = 'id',
  }) async {
    if (kIsWeb) return;
    await init();
    if (!_initialized) return;

    try {
      await _plugin.cancelAll();

      final snap = _lastWidgetSnapshot;
      if (snap != null) {
        await updateTaskbarAndHomeWidgets(
          safeRemaining: snap.safeRemaining,
          dailySafe: snap.dailySafe,
          totalBalance: snap.totalBalance,
          languageCode: snap.languageCode,
          force: true,
        );
      }

      final unpaid = schedules
          .where((s) => s.status != 'paid' && s.amountDue > 0)
          .toList();
      if (unpaid.isEmpty) return;

      final safeDaysBefore = reminderDaysBefore.clamp(1, 30);
      final isEn = languageCode == 'en';
      final dateFmt = DateFormat('dd MMM');
      final now = tz.TZDateTime.now(tz.local);

      final grouped = <String, ScheduleList>{};
      for (final item in unpaid) {
        final d = item.dueDate;
        final dateKey =
            '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
        final key = '${item.providerName}::$dateKey';
        grouped.putIfAbsent(key, () => []).add(item);
      }

      int notifId = 1000;
      for (final entry in grouped.entries) {
        final items = entry.value;
        final provider = items.first.providerName;
        final due = items.first.dueDate;
        final totalDue = items.fold<int>(0, (sum, e) => sum + e.amountDue);

        final dueMorning = tz.TZDateTime(
          tz.local,
          due.year,
          due.month,
          due.day,
          9,
          0,
        );
        final primaryTrigger =
            dueMorning.subtract(Duration(days: safeDaysBefore));

        tz.TZDateTime? fireAt;
        if (primaryTrigger.isAfter(now)) {
          fireAt = primaryTrigger;
        } else {
          final tomorrowMorning = tz.TZDateTime(
            tz.local,
            now.year,
            now.month,
            now.day + 1,
            9,
            0,
          );
          if (!tomorrowMorning.isAfter(dueMorning)) {
            fireAt = tomorrowMorning;
          } else if (due.year == now.year &&
              due.month == now.month &&
              due.day == now.day &&
              now.hour < 18) {
            fireAt = now.add(const Duration(minutes: 15));
          }
        }

        if (fireAt == null || !fireAt.isAfter(now)) continue;

        final formattedAmount = CurrencyFormatter.format(totalDue);
        final dueLabel = dateFmt.format(due);
        final title = isEn
            ? 'Bill Due Soon: $provider'
            : 'Pengingat Tagihan $provider';
        final body = isEn
            ? (items.length > 1
                ? '$formattedAmount (${items.length} items) due on $dueLabel.'
                : '$formattedAmount due on $dueLabel.')
            : (items.length > 1
                ? 'Tagihan $formattedAmount (${items.length} cicilan) jatuh tempo $dueLabel.'
                : 'Tagihan $formattedAmount jatuh tempo $dueLabel.');

        await _plugin.zonedSchedule(
          id: notifId++,
          title: title,
          body: body,
          scheduledDate: fireAt,
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (_) {}
  }
}