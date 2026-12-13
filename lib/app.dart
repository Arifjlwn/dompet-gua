import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/constants/app_colors.dart';
import 'core/constants/app_icons.dart';
import 'core/localization/app_strings.dart';
import 'core/providers/user_prefs_provider.dart';
import 'core/services/app_update_service.dart';
import 'core/services/device_session_service.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/cycle_date_helper.dart';
import 'core/widgets/app_svg_icon.dart';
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
import 'features/transactions/presentation/add_transaction_sheet.dart';
import 'features/transactions/providers/transaction_provider.dart';
import 'features/wallets/providers/wallet_provider.dart';

class DompetGuaApp extends ConsumerWidget {
  const DompetGuaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
              child: child ?? const SizedBox.shrink(),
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
  bool _isPrivacyShieldActive = false;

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
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (!_isPrivacyShieldActive && mounted) {
        setState(() => _isPrivacyShieldActive = true);
      }
      if (state == AppLifecycleState.paused) {
        _pausedAt ??= DateTime.now();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_isPrivacyShieldActive && mounted) {
        setState(() => _isPrivacyShieldActive = false);
      }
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

    if (!prefs.loaded || !pinState.loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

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

    if (sysStatus != null && sysStatus.isMaintenance && !prefs.isAdmin) {
      if (_adminBypassToLogin && session == null) {
        return const WelcomeAuthScreen();
      }
      return MaintenanceScreen(
        status: sysStatus,
        onAdminLoginTap: session == null
            ? () => setState(() => _adminBypassToLogin = true)
            : null,
      );
    }

    if (session == null && !prefs.isGuestMode) {
      if (sessionAsync.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return const WelcomeAuthScreen();
    }

    if (!prefs.isSetupDone) {
      return const OnboardingSetupScreen();
    }

    final activeScreen = (pinState.isPinEnabled && !pinState.isUnlocked)
        ? const PinLockScreen()
        : const MainShell();

    if (!_isPrivacyShieldActive) return activeScreen;

    return Stack(
      children: [
        activeScreen,
        Positioned.fill(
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
                      color: AppColors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.shield_rounded,
                          size: 14,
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
        ),
      ],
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

  Widget _buildCycleHeader(AppSettingsModel s, DateFormat fmt, AppStrings tr,
      {bool isOfflineFallback = false}) {
    final c = CycleDateHelper.getCycle(payday: s.paydayDate);
    final left = CycleDateHelper.daysLeft(payday: s.paydayDate);
    final pal = context.colors;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.border),
        boxShadow: pal.cardShadow,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppSvgIcon(AppIcons.calendar, size: 15, color: pal.primary),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              '${tr.cycleLabel}: ${fmt.format(c.start)} - ${fmt.format(c.end)}  •  $left ${tr.daysToPayday}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: pal.textSecondary),
            ),
          ),
          if (isOfflineFallback) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: pal.warning.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'OFFLINE',
                style: TextStyle(
                  color: pal.warning,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsProvider);
    final isOjolEnabled = ref.watch(userPrefsProvider).isOjolEnabled;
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
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
          centerTitle: false,
          title: const DompetGuaLogo(),
          actions: [
            IconButton(
              tooltip: tr.nfcTooltip,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NfcScannerScreen()),
              ),
              icon: Icon(Icons.contactless_rounded, color: pal.primary),
            ),
            IconButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ),
              icon: AppSvgIcon(AppIcons.settings, color: pal.textPrimary),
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
                error: (_, __) => _buildCycleHeader(
                  AppSettingsModel.fallback(),
                  fmt,
                  tr,
                  isOfflineFallback: true,
                ),
                data: (s) => _buildCycleHeader(s, fmt, tr),
              ),
              Expanded(
                child: _LazyIndexedStack(index: safeIndex, children: pages),
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: pal.surface,
            constraints: const BoxConstraints(maxWidth: 430),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            builder: (_) => const AddTransactionSheet(),
          ),
          backgroundColor: pal.primary,
          foregroundColor: const Color(0xFF090D16),
          shape: const CircleBorder(),
          child: const AppSvgIcon(AppIcons.plus,
              size: 26, color: Color(0xFF090D16)),
        ),
        floatingActionButtonLocation: isOjolEnabled
            ? FloatingActionButtonLocation.centerDocked
            : FloatingActionButtonLocation.endFloat,
        bottomNavigationBar: BottomAppBar(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          color: pal.surface,
          shape: isOjolEnabled ? const CircularNotchedRectangle() : null,
          notchMargin: 8,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: isOjolEnabled
                ? [
                    _navItem(0, AppIcons.home, tr.navHome, safeIndex),
                    _navItem(
                        1, AppIcons.calendar, tr.navInstallments, safeIndex),
                    const SizedBox(width: 52),
                    _navItem(2, AppIcons.bike, tr.navOjol, safeIndex),
                    _navItem(3, AppIcons.chart, tr.navAnalytics, safeIndex),
                  ]
                : [
                    _navItem(0, AppIcons.home, tr.navHome, safeIndex),
                    _navItem(
                        1, AppIcons.calendar, tr.navInstallments, safeIndex),
                    _navItem(2, AppIcons.chart, tr.navAnalytics, safeIndex),
                  ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int idx, String svg, String label, int currentIdx) {
    final pal = context.colors;
    final active = currentIdx == idx;
    final color = active ? pal.primary : pal.textSecondary;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _index = idx),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppSvgIcon(svg, size: 20, color: color),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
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