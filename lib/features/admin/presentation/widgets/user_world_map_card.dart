import 'dart:math' as math;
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
  static const double _defaultLat = -2.2;
  static const double _defaultLng = 117.5;
  static const int _defaultZoom = 4;

  double _centerLat = _defaultLat;
  double _centerLng = _defaultLng;
  int _zoom = _defaultZoom;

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

    final dLat = ((index % 5) - 2) * 0.14;
    final dLng = ((index % 3) - 1) * 0.14;
    return (lat: lat + dLat, lng: lng + dLng);
  }

  double _lngToTileX(double lng, int z) => ((lng + 180.0) / 360.0) * (1 << z);

  double _latToTileY(double lat, int z) {
    final rad = lat.clamp(-85.0511, 85.0511) * math.pi / 180.0;
    return (1.0 -
            (math.log(math.tan(rad) + (1.0 / math.cos(rad))) / math.pi)) *
        0.5 *
        (1 << z);
  }

  double _tileXToLng(double tx, int z) => (tx / (1 << z)) * 360.0 - 180.0;

  double _tileYToLat(double ty, int z) {
    final n = math.pi - (2.0 * math.pi * ty) / (1 << z);
    final expN = math.exp(n);
    final expNegN = math.exp(-n);
    final sinhN = (expN - expNegN) * 0.5;
    return (180.0 / math.pi) * math.atan(sinhN);
  }

  String _esriBaseUrl(bool isDark, int z, int x, int y) {
    final n = 1 << z;
    final wx = ((x % n) + n) % n;
    final service = isDark
        ? 'Canvas/World_Dark_Gray_Base'
        : 'World_Topo_Map';
    return 'https://server.arcgisonline.com/ArcGIS/rest/services/$service/MapServer/tile/$z/$y/$wx';
  }

  String _esriLabelUrl(int z, int x, int y) {
    final n = 1 << z;
    final wx = ((x % n) + n) % n;
    return 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Reference/MapServer/tile/$z/$y/$wx';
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
            height: 220,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const tileSize = 256.0;
                  final w = constraints.maxWidth;
                  final h = constraints.maxHeight;
                  final maxTiles = 1 << _zoom;

                  final cx = _lngToTileX(_centerLng, _zoom) * tileSize;
                  final cy = _latToTileY(_centerLat, _zoom) * tileSize;
                  final leftPx = cx - (w * 0.5);
                  final topPx = cy - (h * 0.5);

                  final minTx = (leftPx / tileSize).floor();
                  final maxTx = ((leftPx + w) / tileSize).floor();
                  final minTy = (topPx / tileSize).floor();
                  final maxTy = ((topPx + h) / tileSize).floor();

                  final tiles = <Widget>[];
                  for (int ty = minTy; ty <= maxTy; ty++) {
                    if (ty < 0 || ty >= maxTiles) continue;
                    for (int tx = minTx; tx <= maxTx; tx++) {
                      final dx = tx * tileSize - leftPx;
                      final dy = ty * tileSize - topPx;
                      tiles.add(
                        Positioned(
                          left: dx,
                          top: dy,
                          width: tileSize,
                          height: tileSize,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                _esriBaseUrl(pal.isDark, _zoom, tx, ty),
                                fit: BoxFit.fill,
                                gaplessPlayback: true,
                                errorBuilder: (_, __, ___) => const SizedBox(),
                              ),
                              if (pal.isDark)
                                Image.network(
                                  _esriLabelUrl(_zoom, tx, ty),
                                  fit: BoxFit.fill,
                                  gaplessPlayback: true,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox(),
                                ),
                            ],
                          ),
                        ),
                      );
                    }
                  }

                  final markers = <Widget>[];
                  for (int i = 0; i < users.length; i++) {
                    final u = users[i];
                    final c = _coordsForUser(u, i);
                    final px = _lngToTileX(c.lng, _zoom) * tileSize - leftPx;
                    final py = _latToTileY(c.lat, _zoom) * tileSize - topPx;
                    if (px < -24 || px > w + 24 || py < -24 || py > h + 24) {
                      continue;
                    }
                    markers.add(
                      Positioned(
                        left: px - 16,
                        top: py - 16,
                        child: Tooltip(
                          message: '${u.fullName} • ${u.city}',
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: pal.primary.withValues(alpha: 0.24),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: pal.primary,
                                width: 1.6,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: pal.primary.withValues(alpha: 0.45),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: pal.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  return GestureDetector(
                    onPanUpdate: (details) {
                      setState(() {
                        final nextCx = cx - details.delta.dx;
                        final nextCy = cy - details.delta.dy;
                        _centerLng = _tileXToLng(nextCx / tileSize, _zoom)
                            .clamp(-175.0, 175.0);
                        _centerLat = _tileYToLat(nextCy / tileSize, _zoom)
                            .clamp(-75.0, 75.0);
                      });
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: pal.isDark
                            ? const Color(0xFF141820)
                            : const Color(0xFFE5ECF4),
                        border: Border.all(color: pal.border),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _MapGridPainter(isDark: pal.isDark),
                            ),
                          ),
                          ...tiles,
                          ...markers,
                          Positioned(
                            left: 10,
                            bottom: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: pal.surface.withValues(alpha: 0.90),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: pal.border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: pal.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'ESRI GIS • Z$_zoom',
                                    style: TextStyle(
                                      color: pal.textSecondary,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            right: 8,
                            bottom: 8,
                            child: Column(
                              children: [
                                _mapBtn(pal, Icons.my_location_rounded, () {
                                  setState(() {
                                    _centerLat = _defaultLat;
                                    _centerLng = _defaultLng;
                                    _zoom = _defaultZoom;
                                  });
                                }),
                                const SizedBox(height: 6),
                                _mapBtn(pal, Icons.add_rounded, () {
                                  setState(
                                      () => _zoom = (_zoom + 1).clamp(3, 8));
                                }),
                                const SizedBox(height: 6),
                                _mapBtn(pal, Icons.remove_rounded, () {
                                  setState(
                                      () => _zoom = (_zoom - 1).clamp(3, 8));
                                }),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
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
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${e.value} ${tr.usersUnit} (${(ratio * 100).toStringAsFixed(0)}%)',
                          style: TextStyle(
                            color: pal.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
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

class _MapGridPainter extends CustomPainter {
  final bool isDark;
  const _MapGridPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withValues(alpha: 0.04)
      ..strokeWidth = 1;
    const step = 32.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant _MapGridPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}