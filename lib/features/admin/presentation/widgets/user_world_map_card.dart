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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.public_rounded,
                      color: AppColors.primary, size: 16),
                  SizedBox(width: 6),
                  Text(
                    'SEBARAN PENGGUNA GLOBAL & NUSANTARA',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${sortedRegions.length} Wilayah',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 170,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF07131D), Color(0xFF0A0F1C)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: CustomPaint(
                painter: _WorldGeoMapPainter(users: users),
              ),
            ),
          ),
          if (sortedRegions.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...sortedRegions.take(5).map((e) {
              final ratio = users.isNotEmpty
                  ? (e.value / users.length).clamp(0.0, 1.0)
                  : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          e.key,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${e.value} user (${(ratio * 100).toStringAsFixed(0)}%)',
                          style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 4,
                        backgroundColor: AppColors.surfaceLight,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _WorldGeoMapPainter extends CustomPainter {
  final List<AdminUserModel> users;
  _WorldGeoMapPainter({required this.users});

  Path _poly(Size s, List<List<double>> pts) {
    final p = Path();
    if (pts.isEmpty) return p;
    p.moveTo(pts.first[0] * s.width, pts.first[1] * s.height);
    for (int i = 1; i < pts.length; i++) {
      p.lineTo(pts[i][0] * s.width, pts[i][1] * s.height);
    }
    p.close();
    return p;
  }

  Offset _pinForUser(Size size, AdminUserModel u, int index) {
    final tz = u.timezone.toUpperCase();
    final city = u.city.toLowerCase();
    double rx = 0.755; // Jawa / Jakarta
    double ry = 0.655;
    if (tz.contains('WITA') || city.contains('makassar') || city.contains('bali')) {
      rx = 0.795;
      ry = 0.645;
    } else if (tz.contains('WIT') || city.contains('papua') || city.contains('jayapura')) {
      rx = 0.848;
      ry = 0.645;
    } else if (city.contains('sumatra') || city.contains('medan')) {
      rx = 0.725;
      ry = 0.615;
    } else if (tz.contains('UTC') || tz.contains('GMT')) {
      rx = 0.48;
      ry = 0.34;
    }
    final jx = ((index % 5) - 2) * 0.008;
    final jy = ((index % 3) - 1) * 0.008;
    return Offset(
      (rx + jx).clamp(0.06, 0.94) * size.width,
      (ry + jy).clamp(0.12, 0.90) * size.height,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Graticule garis lintang & bujur halus
    final gridPaint = Paint()
      ..color = const Color(0xFF38BDF8).withValues(alpha: 0.07)
      ..strokeWidth = 0.8;
    for (int i = 1; i < 6; i++) {
      final y = size.height * (i / 6);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (int i = 1; i < 12; i++) {
      final x = size.width * (i / 12);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    // Garis khatulistiwa
    final eqPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.16)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(0, size.height * 0.60),
      Offset(size.width, size.height * 0.60),
      eqPaint,
    );

    final landFill = Paint()..color = const Color(0xFF133A3E);
    final landStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = AppColors.primary.withValues(alpha: 0.38);

    final landmasses = <Path>[
      // Amerika Utara
      _poly(size, [
        [0.08, 0.18], [0.22, 0.14], [0.30, 0.24], [0.24, 0.42], [0.18, 0.46], [0.12, 0.34]
      ]),
      // Amerika Selatan
      _poly(size, [
        [0.24, 0.50], [0.32, 0.54], [0.34, 0.68], [0.28, 0.86], [0.24, 0.72]
      ]),
      // Eropa
      _poly(size, [
        [0.44, 0.18], [0.56, 0.16], [0.58, 0.30], [0.46, 0.34], [0.43, 0.26]
      ]),
      // Afrika
      _poly(size, [
        [0.44, 0.38], [0.56, 0.38], [0.60, 0.56], [0.53, 0.78], [0.47, 0.62], [0.43, 0.48]
      ]),
      // Asia Daratan
      _poly(size, [
        [0.58, 0.16], [0.84, 0.18], [0.86, 0.38], [0.76, 0.52], [0.66, 0.48], [0.60, 0.34]
      ]),
      // Sumatra
      _poly(size, [
        [0.70, 0.57], [0.72, 0.57], [0.745, 0.63], [0.725, 0.64]
      ]),
      // Jawa
      _poly(size, [
        [0.74, 0.65], [0.785, 0.655], [0.785, 0.67], [0.74, 0.665]
      ]),
      // Kalimantan
      _poly(size, [
        [0.755, 0.56], [0.79, 0.56], [0.795, 0.61], [0.76, 0.615]
      ]),
      // Sulawesi
      _poly(size, [
        [0.80, 0.57], [0.82, 0.575], [0.815, 0.625], [0.798, 0.62]
      ]),
      // Papua
      _poly(size, [
        [0.835, 0.61], [0.875, 0.62], [0.875, 0.66], [0.84, 0.65]
      ]),
      // Australia
      _poly(size, [
        [0.78, 0.72], [0.88, 0.72], [0.89, 0.84], [0.80, 0.85], [0.77, 0.78]
      ]),
    ];

    for (final path in landmasses) {
      canvas.drawPath(path, landFill);
      canvas.drawPath(path, landStroke);
    }

    // Radar beacon untuk tiap pengguna
    final outerGlow = Paint()..color = AppColors.primary.withValues(alpha: 0.25);
    final midRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.primary.withValues(alpha: 0.7);
    final coreDot = Paint()..color = const Color(0xFF6EE7B7);

    for (int i = 0; i < users.length; i++) {
      final pos = _pinForUser(size, users[i], i);
      canvas.drawCircle(pos, 13, outerGlow);
      canvas.drawCircle(pos, 7, midRing);
      canvas.drawCircle(pos, 3.2, coreDot);
    }
  }

  @override
  bool shouldRepaint(covariant _WorldGeoMapPainter oldDelegate) =>
      oldDelegate.users.length != users.length;
}