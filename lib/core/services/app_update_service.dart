import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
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

class AppUpdateBanner extends StatefulWidget {
  const AppUpdateBanner({super.key});

  @override
  State<AppUpdateBanner> createState() => _AppUpdateBannerState();
}

class _AppUpdateBannerState extends State<AppUpdateBanner> {
  AppUpdateInfo? _update;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final info = await AppUpdateService.checkForUpdate();
    if (mounted && info != null) {
      setState(() => _update = info);
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _update;
    if (info == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.system_update_rounded, color: AppColors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Update Build #${info.latestBuild} tersedia (versi saat ini #${info.currentBuild})',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => AppUpdateService.openApkDownload(info.apkUrl),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: const Color(0xFF090D16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
    );
  }
}