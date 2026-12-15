import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/app_colors.dart';

class AppUpdateInfo {
  final int currentBuild;
  final int latestBuild;
  final String apkUrl;

  const AppUpdateInfo({
    required this.currentBuild,
    required this.latestBuild,
    required this.apkUrl,
  });
}

class AppUpdateService {
  static Future<AppUpdateInfo?> checkForUpdate() async {
    if (kIsWeb) return null;

    final repo = dotenv.env['GITHUB_REPO']?.trim() ?? '';
    final currentBuild =
        int.tryParse(dotenv.env['APP_BUILD_NUMBER']?.trim() ?? '') ?? 0;

    if (repo.isEmpty || currentBuild <= 0) return null;

    try {
      final uri = Uri.parse(
        'https://github.com/$repo/releases/download/latest/version.json?t=${DateTime.now().millisecondsSinceEpoch}',
      );
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
      final req = await client.getUrl(uri);
      req.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      final res = await req.close();

      if (res.statusCode != 200) {
        client.close();
        return null;
      }

      final body = await res.transform(utf8.decoder).join();
      client.close();

      final jsonMap = jsonDecode(body) as Map<String, dynamic>;
      final latestBuild = (jsonMap['build'] as num?)?.toInt() ?? 0;
      final apkUrl = (jsonMap['apk_url'] as String?)?.trim() ?? '';

      if (latestBuild > currentBuild && apkUrl.isNotEmpty) {
        return AppUpdateInfo(
          currentBuild: currentBuild,
          latestBuild: latestBuild,
          apkUrl: apkUrl,
        );
      }
    } catch (_) {}

    return null;
  }

  static Future<void> openApkDownload(String apkUrl) async {
    final uri = Uri.parse(apkUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

final appUpdateProvider = FutureProvider<AppUpdateInfo?>((_) {
  return AppUpdateService.checkForUpdate();
});

class AppUpdateBanner extends ConsumerStatefulWidget {
  const AppUpdateBanner({super.key});

  @override
  ConsumerState<AppUpdateBanner> createState() => _AppUpdateBannerState();
}

class _AppUpdateBannerState extends ConsumerState<AppUpdateBanner>
    with WidgetsBindingObserver {
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pollTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      if (mounted) ref.invalidate(appUpdateProvider);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      ref.invalidate(appUpdateProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = ref.watch(appUpdateProvider).valueOrNull;
    if (info == null) return const SizedBox.shrink();
    final pal = context.colors;

    return Material(
      color: pal.background,
      child: SafeArea(
        bottom: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: pal.primary.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: pal.primary.withValues(alpha: 0.55)),
          ),
          child: Row(
            children: [
              Icon(Icons.system_update_rounded, color: pal.primary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Update Build #${info.latestBuild} tersedia (versi saat ini #${info.currentBuild})',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: pal.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => AppUpdateService.openApkDownload(info.apkUrl),
                style: ElevatedButton.styleFrom(
                  backgroundColor: pal.primary,
                  foregroundColor: const Color(0xFF090D16),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'Update',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}