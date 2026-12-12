import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_colors.dart';
import '../../models/admin_user_model.dart';

class UserWorldMapCard extends StatelessWidget {
  final List<AdminUserModel> users;
  const UserWorldMapCard({super.key, required this.users});

  @override
  Widget build(BuildContext context) {
    final regionCounts = <String, int>{};
    for (final u in users) {
      final label = '${u.city}, ${u.country}';
      regionCounts[label] = (regionCounts[label] ?? 0) + 1;
    }
    final sortedRegions = regionCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.public_rounded, color: AppColors.primary, size: 16),
              SizedBox(width: 6),
              Text(
                'PETA SEBARAN PENGGUNA AKTIF',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 145,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: CustomPaint(
                painter: _WorldRadarPainter(users: users),
              ),
            ),
          ),
          if (sortedRegions.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: sortedRegions.take(6).map((e) {
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    '${e.key} (${e.value})',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _WorldRadarPainter extends CustomPainter {
  final List<AdminUserModel> users;
  _WorldRadarPainter({required this.users});

  Offset _pinForTimezone(Size size, String tz, int index) {
    // Koordinat relatif peta dunia dengan fokus Nusantara (Indonesia)
    double rx = 0.76;
    double ry = 0.64;
    if (tz.contains('WITA')) {
      rx = 0.80;
      ry = 0.65;
    } else if (tz.contains('WIT')) {
      rx = 0.85;
      ry = 0.66;
    } else if (tz.contains('UTC') || tz.contains('GMT')) {
      rx = 0.48;
      ry = 0.36;
    }
    final jitterX = ((index % 5) - 2) * 0.014;
    final jitterY = ((index % 3) - 1) * 0.018;
    return Offset(
      (rx + jitterX).clamp(0.08, 0.92) * size.width,
      (ry + jitterY).clamp(0.15, 0.88) * size.height,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 1;

    for (int i = 1; i < 6; i++) {
      final y = size.height * (i / 6);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (int i = 1; i < 10; i++) {
      final x = size.width * (i / 10);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    // Siluet benua bergaya dot-matrix minimalis
    final landPaint = Paint()..color = AppColors.primary.withValues(alpha: 0.16);
    final continents = <Rect>[
      Rect.fromLTWH(size.width * 0.14, size.height * 0.22, size.width * 0.18, size.height * 0.26), // Amerika Utara
      Rect.fromLTWH(size.width * 0.25, size.height * 0.54, size.width * 0.11, size.height * 0.28), // Amerika Selatan
      Rect.fromLTWH(size.width * 0.45, size.height * 0.20, size.width * 0.16, size.height * 0.22), // Eropa
      Rect.fromLTWH(size.width * 0.47, size.height * 0.44, size.width * 0.13, size.height * 0.30), // Afrika
      Rect.fromLTWH(size.width * 0.62, size.height * 0.22, size.width * 0.24, size.height * 0.30), // Asia
      Rect.fromLTWH(size.width * 0.72, size.height * 0.60, size.width * 0.16, size.height * 0.08), // Nusantara
      Rect.fromLTWH(size.width * 0.79, size.height * 0.73, size.width * 0.11, size.height * 0.14), // Australia
    ];
    for (final rect in continents) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(10)),
        landPaint,
      );
    }

    final pulsePaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.32);
    final dotPaint = Paint()..color = AppColors.primary;

    for (int i = 0; i < users.length; i++) {
      final pos = _pinForTimezone(size, users[i].timezone, i);
      canvas.drawCircle(pos, 9, pulsePaint);
      canvas.drawCircle(pos, 3.8, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WorldRadarPainter oldDelegate) =>
      oldDelegate.users.length != users.length;
}