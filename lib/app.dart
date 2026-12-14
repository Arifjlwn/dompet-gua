import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/constants/app_colors.dart';
import 'core/localization/app_strings.dart';
import 'core/providers/user_prefs_provider.dart';
import 'core/services/app_update_service.dart';
import 'core/services/device_session_service.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/cycle_date_helper.dart';
import 'core/widgets/branded_splash_screen.dart';
import 'core/widgets/dompet_gua_logo.dart';
import 'features/analytics/presentation/analytics_screen.dart';
import 'features/auth/presentation/maintenance_screen.dart';
import 'features/auth/presentation/onboarding_setup_screen.dart';
import 'features/auth/presentation/welcome_auth_screen.dart';
import 'features/auth/presentation/widgets/system_announcement_banner.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/installments/presentation/installments_screen.dart';
import 'features/installments/providers/installment_provider.dart';
import 'features/nfc/presentation/nfc_scanner_screen.dart';
import 'features/ojol/presentation/ojol_screen.dart';
import 'features/security/presentation/pin_lock_screen.dart';
import 'features/security/providers/pin_lock_provider.dart';
import 'features/settings/models/app_settings_model.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'features/settings/providers/settings_provider.dart';
import 'features/transactions/presentation/sheets/add_transaction_sheet.dart';
import 'features/transactions/providers/transaction_provider.dart';
import 'features/wallets/providers/wallet_provider.dart';

class DompetGuaApp extends ConsumerStatefulWidget {
  const DompetGuaApp({super.key});

  @override
  ConsumerState<DompetGuaApp> createState() => _DompetGuaAppState();
}

class _DompetGuaAppState extends ConsumerState<DompetGuaApp>
    with WidgetsBindingObserver {
  final ValueNotifier<bool> _privacyShieldNotifier = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _privacyShieldNotifier.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final shouldShield = state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        (!kIsWeb && state == AppLifecycleState.inactive);

    if (shouldShield) {
      if (!_privacyShieldNotifier.value) {
        _privacyShieldNotifier.value = true;
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_privacyShieldNotifier.value) {
        _privacyShieldNotifier.value = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode =
        ref.watch(userPrefsProvider.select((s) => s.flutterThemeMode));

    return MaterialApp(
      title: 'DompetGua',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.trackpad,
        },
      ),
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return ColoredBox(
          color: isDark ? const Color(0xFF060A12) : const Color(0xFFE2E8F0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Stack(
                children: [
                  child ?? const SizedBox.shrink(),
                  ValueListenableBuilder<bool>(
                    valueListenable: _privacyShieldNotifier,
                    builder: (context, shielded, _) {
                      if (!shielded) return const SizedBox.shrink();
                      return Positioned.fill(
                        child: ColoredBox(
                          color: const Color(0xFF070B14),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const DompetGuaLogo(),
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.4),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Iconsax.shield_tick,
                                        size: 15,
                                        color: AppColors.primary,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Privasi Saldo Terlindungi',
                                        style: TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          decoration: TextDecoration.none,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
      home: const _RootNavigationGate(),
    );
  }
}

class _RootNavigationGate extends ConsumerStatefulWidget {
  const _RootNavigationGate();

  @override
  ConsumerState<_RootNavigationGate> createState() =>
      _RootNavigationGateState();
}

class _RootNavigationGateState extends ConsumerState<_RootNavigationGate>
    with WidgetsBindingObserver {
  String? _lastSyncedUserId;
  RealtimeChannel? _deviceGuardChannel;
  DateTime? _pausedAt;
  bool _adminBypassToLogin = false;
  bool _splashAnimDone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _detachDeviceWatcher();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _attachDeviceWatcher(String userId) {
    _detachDeviceWatcher();
    _deviceGuardChannel = DeviceSessionService.watchUserDevice(
      userId: userId,
      onRemoteDeviceChanged: (remoteId, remoteName) async {
        await ref
            .read(userPrefsProvider.notifier)
            .handleRemoteDeviceTakeover(remoteId, remoteName);
        if (mounted) {
          ref.invalidate(walletsProvider);
          ref.invalidate(transactionsProvider);
          ref.invalidate(installmentsProvider);
          ref.invalidate(settingsProvider);
        }
      },
    );
  }

  void _detachDeviceWatcher() {
    if (_deviceGuardChannel != null) {
      Supabase.instance.client.removeChannel(_deviceGuardChannel!);
      _deviceGuardChannel = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      ref.invalidate(systemStatusProvider);
      if (Supabase.instance.client.auth.currentSession != null) {
        ref.read(userPrefsProvider.notifier).syncCloudProfile();
      }
      if (_pausedAt != null) {
        final elapsed = DateTime.now().difference(_pausedAt!);
        _pausedAt = null;
        if (elapsed.inSeconds >= 30) {
          ref.read(pinLockProvider.notifier).lockNow();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(userPrefsProvider);
    final pinState = ref.watch(pinLockProvider);
    final sysStatus = ref.watch(systemStatusProvider).valueOrNull;
    final sessionAsync = ref.watch(authSessionProvider);
    final session = sessionAsync.valueOrNull;
    final currentUserId = session?.user.id;

    if (currentUserId != null && _lastSyncedUserId != currentUserId) {
      _lastSyncedUserId = currentUserId;
      _adminBypassToLogin = false;
      _attachDeviceWatcher(currentUserId);
      Future.microtask(() async {
        await ref.read(userPrefsProvider.notifier).syncCloudProfile();
        ref.invalidate(walletsProvider);
        ref.invalidate(transactionsProvider);
        ref.invalidate(installmentsProvider);
        ref.invalidate(settingsProvider);
        ref.invalidate(systemStatusProvider);
      });
    } else if (currentUserId == null && _lastSyncedUserId != null) {
      _lastSyncedUserId = null;
      _detachDeviceWatcher();
    }

    final isBooting = !_splashAnimDone ||
        !prefs.loaded ||
        !pinState.loaded ||
        (session == null && !prefs.isGuestMode && sessionAsync.isLoading);

    late final Widget targetScreen;
    if (isBooting) {
      targetScreen = BrandedSplashScreen(
        key: const ValueKey('branded_splash'),
        onCompleted: () {
          if (mounted && !_splashAnimDone) {
            setState(() => _splashAnimDone = true);
          }
        },
      );
    } else if (sysStatus != null && sysStatus.isMaintenance && !prefs.isAdmin) {
      if (_adminBypassToLogin && session == null) {
        targetScreen = const WelcomeAuthScreen(key: ValueKey('welcome_admin'));
      } else {
        targetScreen = MaintenanceScreen(
          key: const ValueKey('maintenance'),
          status: sysStatus,
          onAdminLoginTap: session == null
              ? () => setState(() => _adminBypassToLogin = true)
              : null,
        );
      }
    } else if (session == null && !prefs.isGuestMode) {
      targetScreen = const WelcomeAuthScreen(key: ValueKey('welcome'));
    } else if (!prefs.isSetupDone) {
      targetScreen = const OnboardingSetupScreen(key: ValueKey('onboarding'));
    } else {
      targetScreen = (pinState.isPinEnabled && !pinState.isUnlocked)
          ? const PinLockScreen(key: ValueKey('pin_lock'))
          : const MainShell(key: ValueKey('main_shell'));
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      child: targetScreen,
    );
  }
}

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _index = 0;
  DateTime? _lastBackTap;
  OverlayEntry? _exitToastEntry;
  Timer? _exitToastTimer;

  @override
  void dispose() {
    _removeExitToast();
    super.dispose();
  }

  void _removeExitToast() {
    _exitToastTimer?.cancel();
    _exitToastTimer = null;
    _exitToastEntry?.remove();
    _exitToastEntry = null;
  }

  void _showExitToast(String message) {
    _removeExitToast();
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    _exitToastEntry = OverlayEntry(
      builder: (ctx) => Positioned(
        bottom: 112,
        left: 24,
        right: 24,
        child: IgnorePointer(
          child: Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.4),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(_exitToastEntry!);
    _exitToastTimer = Timer(const Duration(seconds: 2), _removeExitToast);
  }

  void _openAddTransaction(AppPalette pal) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: pal.surface,
      constraints: const BoxConstraints(maxWidth: 430),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const AddTransactionSheet(),
    );
  }

  Widget _buildStreamlinedHeader(
    AppSettingsModel s,
    DateFormat fmt,
    AppStrings tr,
    String fullName,
    bool isFullOjol, {
    bool isOfflineFallback = false,
  }) {
    final c = CycleDateHelper.getCycle(
      payday: s.paydayDate,
      isCalendarMonth: isFullOjol,
    );
    final left = CycleDateHelper.daysLeft(
      payday: s.paydayDate,
      isCalendarMonth: isFullOjol,
    );
    final pal = context.colors;
    final firstName = fullName.trim().split(RegExp(r'\s+')).first;
    final countdownText = isFullOjol
        ? (tr.isEn ? '$left days left' : '$left hari lagi')
        : '$left ${tr.daysToPayday}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Row(
        children: [
          if (firstName.isNotEmpty) ...[
            Expanded(
              child: Text(
                tr.isEn ? 'Hi, $firstName' : 'Halo, $firstName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: pal.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ] else
            const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: pal.surface.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: pal.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Iconsax.calendar_1_copy,
                  size: 13,
                  color: pal.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  '${fmt.format(c.start)} – ${fmt.format(c.displayEnd)}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: pal.textSecondary,
                  ),
                ),
                Container(
                  width: 3,
                  height: 3,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: pal.textSecondary.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                  ),
                ),
                Text(
                  countdownText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: pal.primary,
                  ),
                ),
                if (isOfflineFallback) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: pal.warning.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'OFFLINE',
                      style: TextStyle(
                        color: pal.warning,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsProvider);
    final prefs = ref.watch(userPrefsProvider);
    final isOjolEnabled = prefs.isOjolEnabled;
    final isFullOjol = prefs.effectiveFullTimeOjol;
    final tr = ref.watch(appStringsProvider);
    final fmt = DateFormat('dd MMM');
    final pal = context.colors;

    final pages = isOjolEnabled
        ? const [
            DashboardScreen(),
            InstallmentsScreen(),
            OjolScreen(),
            AnalyticsScreen(),
          ]
        : const [
            DashboardScreen(),
            InstallmentsScreen(),
            AnalyticsScreen(),
          ];

    final safeIndex = _index >= pages.length ? 0 : _index;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final now = DateTime.now();
        if (_lastBackTap == null ||
            now.difference(_lastBackTap!) > const Duration(seconds: 2)) {
          _lastBackTap = now;
          _showExitToast(tr.pressBackAgain);
          return;
        }
        _removeExitToast();
        _lastBackTap = null;
        if (_index != 0) {
          setState(() => _index = 0);
        }
        ref.read(pinLockProvider.notifier).lockNow();
        SystemNavigator.pop();
      },
      child: Scaffold(
        extendBody: true,
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
          centerTitle: false,
          title: const DompetGuaLogo(),
          actions: [
            IconButton(
              tooltip: tr.nfcTooltip,
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NfcScannerScreen()),
                );
              },
              icon: Container(
                padding: const EdgeInsets.all(7.5),
                decoration: BoxDecoration(
                  color: pal.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: pal.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(
                  LucideIcons.nfc,
                  color: pal.primary,
                  size: 18,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: IconButton(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
                icon: Container(
                  padding: const EdgeInsets.all(7.5),
                  decoration: BoxDecoration(
                    color: pal.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: pal.border),
                  ),
                  child: Icon(
                    Iconsax.setting_2_copy,
                    color: pal.textPrimary,
                    size: 18,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const SystemAnnouncementBanner(),
              const AppUpdateBanner(),
              settingsAsync.when(
                loading: () => const LinearProgressIndicator(minHeight: 2),
                error: (_, __) => _buildStreamlinedHeader(
                  AppSettingsModel.fallback(),
                  fmt,
                  tr,
                  prefs.fullName,
                  isFullOjol,
                  isOfflineFallback: true,
                ),
                data: (s) => _buildStreamlinedHeader(
                  s,
                  fmt,
                  tr,
                  prefs.fullName,
                  isFullOjol,
                ),
              ),
              Expanded(
                child: _LazyIndexedStack(index: safeIndex, children: pages),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Container(
              height: 66,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: pal.surface.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: pal.isDark
                      ? Colors.white.withValues(alpha: 0.12)
                      : pal.border,
                  width: 1.1,
                ),
                boxShadow: [
                  BoxShadow(
                    color:
                        Colors.black.withValues(alpha: pal.isDark ? 0.42 : 0.12),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: isOjolEnabled
                    ? [
                        _navItem(
                          0,
                          Iconsax.home_2,
                          Iconsax.home_2_copy,
                          tr.navHome,
                          safeIndex,
                        ),
                        _navItem(
                          1,
                          Iconsax.calendar_1,
                          Iconsax.calendar_1_copy,
                          tr.navInstallments,
                          safeIndex,
                        ),
                        _centerAddButton(pal),
                        _navItem(
                          2,
                          LucideIcons.bike,
                          LucideIcons.bike,
                          tr.navOjol,
                          safeIndex,
                        ),
                        _navItem(
                          3,
                          Iconsax.chart_2,
                          Iconsax.chart_2_copy,
                          tr.navAnalytics,
                          safeIndex,
                        ),
                      ]
                    : [
                        _navItem(
                          0,
                          Iconsax.home_2,
                          Iconsax.home_2_copy,
                          tr.navHome,
                          safeIndex,
                        ),
                        _navItem(
                          1,
                          Iconsax.calendar_1,
                          Iconsax.calendar_1_copy,
                          tr.navInstallments,
                          safeIndex,
                        ),
                        _navItem(
                          2,
                          Iconsax.chart_2,
                          Iconsax.chart_2_copy,
                          tr.navAnalytics,
                          safeIndex,
                        ),
                        _centerAddButton(pal, compact: true),
                      ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _centerAddButton(AppPalette pal, {bool compact = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 4),
      child: GestureDetector(
        onTap: () => _openAddTransaction(pal),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                pal.primary,
                const Color(0xFF00B884),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: pal.primary.withValues(alpha: 0.38),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: const Icon(
            Iconsax.add,
            size: 24,
            color: Color(0xFF090D16),
          ),
        ),
      ),
    );
  }

  Widget _navItem(
    int idx,
    IconData activeIcon,
    IconData inactiveIcon,
    String label,
    int currentIdx,
  ) {
    final pal = context.colors;
    final active = currentIdx == idx;
    final color = active ? pal.primary : pal.textSecondary;
    return Expanded(
      child: InkWell(
        onTap: () {
          if (_index == idx) return;
          HapticFeedback.selectionClick();
          setState(() => _index = idx);
        },
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          decoration: BoxDecoration(
            color: active
                ? pal.primary.withValues(alpha: 0.14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                active ? activeIcon : inactiveIcon,
                size: 20,
                color: color,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LazyIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;

  const _LazyIndexedStack({required this.index, required this.children});

  @override
  State<_LazyIndexedStack> createState() => _LazyIndexedStackState();
}

class _LazyIndexedStackState extends State<_LazyIndexedStack> {
  final Set<int> _activated = {0};

  @override
  void didUpdateWidget(covariant _LazyIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.children.length != widget.children.length) {
      _activated
        ..clear()
        ..add(0);
    }
    _activated.add(widget.index);
  }

  @override
  Widget build(BuildContext context) {
    _activated.add(widget.index);
    return IndexedStack(
      index: widget.index,
      children: List.generate(widget.children.length, (i) {
        if (!_activated.contains(i)) return const SizedBox.shrink();
        return widget.children[i];
      }),
    );
  }
}