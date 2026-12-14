import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';
import '../../models/admin_user_model.dart';

class UserWorldMapCard extends ConsumerStatefulWidget {
  final List<AdminUserModel> users;
  const UserWorldMapCard({super.key, required this.users});

  @override
  ConsumerState<UserWorldMapCard> createState() => _UserWorldMapCardState();
}

class _UserWorldMapCardState extends ConsumerState<UserWorldMapCard> {
  double _zoom = 1.0;

  ({double lat, double lng}) _coordsForUser(AdminUserModel u, int index) {
    final city = u.city.toLowerCase();
    final tz = u.timezone.toUpperCase();

    double lat = -6.2088;
    double lng = 106.8456;

    if (city.contains('bandung')) {
      lat = -6.9175;
      lng = 107.6191;
    } else if (city.contains('semarang') || city.contains('yogya')) {
      lat = -7.0051;
      lng = 110.4381;
    } else if (city.contains('surabaya') || city.contains('malang')) {
      lat = -7.2575;
      lng = 112.7521;
    } else if (city.contains('medan') || city.contains('sumatra')) {
      lat = 3.5952;
      lng = 98.6722;
    } else if (city.contains('palembang') || city.contains('lampung')) {
      lat = -2.9761;
      lng = 104.7754;
    } else if (city.contains('pontianak') || city.contains('balikpapan')) {
      lat = -1.2379;
      lng = 116.8529;
    } else if (city.contains('bali') || city.contains('denpasar')) {
      lat = -8.6705;
      lng = 115.2126;
    } else if (city.contains('makassar') || tz.contains('WITA')) {
      lat = -5.1477;
      lng = 119.4327;
    } else if (city.contains('jayapura') ||
        city.contains('ambon') ||
        tz.contains('WIT')) {
      lat = -2.5916;
      lng = 140.6690;
    } else if (city.contains('singapore')) {
      lat = 1.3521;
      lng = 103.8198;
    } else if (city.contains('kuala lumpur') || city.contains('malaysia')) {
      lat = 3.1390;
      lng = 101.6869;
    }

    final dLat = ((index % 5) - 2) * 0.18;
    final dLng = ((index % 3) - 1) * 0.18;
    return (lat: lat + dLat, lng: lng + dLng);
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final users = widget.users;

    final regionCounts = <String, int>{};
    for (final u in users) {
      final label = '${u.city}, ${u.country}';
      regionCounts[label] = (regionCounts[label] ?? 0) + 1;
    }
    final sortedRegions = regionCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final pins = List.generate(users.length, (i) {
      final u = users[i];
      final c = _coordsForUser(u, i);
      return _UserPin(
        label: u.city.isNotEmpty ? u.city : u.fullName,
        lat: c.lat,
        lng: c.lng,
      );
    });

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: pal.border),
        boxShadow: pal.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.public_rounded, color: pal.primary, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    tr.userMapHeader,
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: pal.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${sortedRegions.length} ${tr.regionsUnit}',
                  style: TextStyle(
                    color: pal.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 210,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: pal.isDark
                      ? const Color(0xFF070B12)
                      : const Color(0xFFEEF3F9),
                  border: Border.all(color: pal.border),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Transform.scale(
                        scale: _zoom,
                        child: CustomPaint(
                          painter: _ArchipelagoMapPainter(
                            pins: pins,
                            accentColor: pal.primary,
                            landColor: pal.isDark
                                ? const Color(0xFF162033)
                                : const Color(0xFFD5E1F0),
                            landBorderColor: pal.isDark
                                ? const Color(0xFF263654)
                                : const Color(0xFFB5C7DF),
                            gridColor: pal.isDark
                                ? Colors.white.withValues(alpha: 0.04)
                                : Colors.black.withValues(alpha: 0.05),
                            labelColor: pal.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 10,
                      bottom: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: pal.surface.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: pal.border),
                        ),
                        child: Text(
                          'ID • SEA LIVE NODES (${users.length})',
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Column(
                        children: [
                          _mapBtn(pal, Icons.my_location_rounded, () {
                            setState(() => _zoom = 1.0);
                          }),
                          const SizedBox(height: 6),
                          _mapBtn(pal, Icons.add_rounded, () {
                            setState(
                                () => _zoom = (_zoom + 0.35).clamp(1.0, 2.4));
                          }),
                          const SizedBox(height: 6),
                          _mapBtn(pal, Icons.remove_rounded, () {
                            setState(
                                () => _zoom = (_zoom - 0.35).clamp(1.0, 2.4));
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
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
                        Expanded(
                          child: Text(
                            e.key,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: pal.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${e.value} ${tr.usersUnit} (${(ratio * 100).toStringAsFixed(0)}%)',
                          style: TextStyle(
                              color: pal.primary,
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
                        backgroundColor: pal.surfaceLight,
                        valueColor: AlwaysStoppedAnimation<Color>(pal.primary),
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

  Widget _mapBtn(AppPalette pal, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: pal.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: pal.border),
        ),
        child: Icon(icon, size: 15, color: pal.textPrimary),
      ),
    );
  }
}

class _UserPin {
  final String label;
  final double lat;
  final double lng;
  const _UserPin({required this.label, required this.lat, required this.lng});
}

class _ArchipelagoMapPainter extends CustomPainter {
  final List<_UserPin> pins;
  final Color accentColor;
  final Color landColor;
  final Color landBorderColor;
  final Color gridColor;
  final Color labelColor;

  const _ArchipelagoMapPainter({
    required this.pins,
    required this.accentColor,
    required this.landColor,
    required this.landBorderColor,
    required this.gridColor,
    required this.labelColor,
  });

  Offset _project(double lat, double lng, Size size) {
    final x = ((lng - 94.0) / 48.0).clamp(0.04, 0.96) * size.width;
    final y = ((8.0 - lat) / 20.0).clamp(0.06, 0.94) * size.height;
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (int i = 1; i < 6; i++) {
      final y = size.height * (i / 6);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (int i = 1; i < 8; i++) {
      final x = size.width * (i / 8);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    final landFill = Paint()
      ..color = landColor
      ..style = PaintingStyle.fill;
    final landStroke = Paint()
      ..color = landBorderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    const islands = <List<(double, double)>>[
      // Malay Peninsula & Singapore
      [(6.5, 100.2), (4.2, 103.4), (1.3, 103.8), (2.2, 102.2), (5.4, 100.3)],
      // Sumatra
      [(5.5, 95.3), (3.6, 98.8), (-0.8, 103.5), (-5.9, 105.8), (-4.2, 102.2), (1.5, 98.5)],
      // Java
      [(-5.9, 105.3), (-6.2, 107.2), (-6.9, 110.5), (-7.3, 112.9), (-8.5, 114.4), (-8.2, 111.0), (-7.4, 107.5), (-6.8, 105.4)],
      // Kalimantan
      [(1.5, 108.9), (4.1, 117.6), (1.0, 118.9), (-3.5, 116.2), (-3.4, 111.5), (-1.2, 109.3)],
      // Sulawesi
      [(1.4, 125.1), (-0.8, 123.2), (-3.8, 122.4), (-5.5, 120.2), (-5.1, 119.4), (-1.8, 119.3), (0.9, 120.8)],
      // Bali & Nusa Tenggara
      [(-8.2, 114.6), (-8.5, 116.5), (-8.7, 118.8), (-8.6, 122.5), (-10.1, 123.6), (-9.6, 120.0), (-8.8, 115.2)],
      // Maluku
      [(1.8, 127.8), (-0.5, 128.1), (-3.6, 130.5), (-3.7, 128.1), (-1.5, 127.4)],
      // Papua
      [(-0.9, 131.2), (-1.5, 134.2), (-2.6, 140.8), (-8.8, 140.9), (-7.5, 138.2), (-4.5, 135.0), (-2.5, 132.2)],
    ];

    for (final poly in islands) {
      final path = Path();
      for (int i = 0; i < poly.length; i++) {
        final pt = _project(poly[i].$1, poly[i].$2, size);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, landFill);
      canvas.drawPath(path, landStroke);
    }

    final haloPaint = Paint()..color = accentColor.withValues(alpha: 0.24);
    final ringPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final corePaint = Paint()..color = accentColor;

    final drawnLabels = <String>{};
    for (final pin in pins) {
      final pos = _project(pin.lat, pin.lng, size);
      canvas.drawCircle(pos, 11, haloPaint);
      canvas.drawCircle(pos, 6.5, ringPaint);
      canvas.drawCircle(pos, 3.2, corePaint);

      if (drawnLabels.add(pin.label)) {
        final tp = TextPainter(
          text: TextSpan(
            text: pin.label,
            style: TextStyle(
              color: labelColor,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: 90);
        final dx = (pos.dx + 9).clamp(6.0, size.width - tp.width - 6.0);
        final dy = (pos.dy - tp.height / 2).clamp(4.0, size.height - tp.height - 4.0);
        tp.paint(canvas, Offset(dx, dy));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ArchipelagoMapPainter oldDelegate) => true;
}