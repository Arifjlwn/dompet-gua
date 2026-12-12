import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_colors.dart';
import '../../models/admin_user_model.dart';

class UserWorldMapCard extends StatefulWidget {
  final List<AdminUserModel> users;
  const UserWorldMapCard({super.key, required this.users});

  @override
  State<UserWorldMapCard> createState() => _UserWorldMapCardState();
}

class _UserWorldMapCardState extends State<UserWorldMapCard> {
  final MapController _mapCtrl = MapController();

  static const LatLng _indonesiaCenter = LatLng(-2.4, 117.5);

  // Matrix dark-mode dingin untuk OpenStreetMap tanpa perlu API key
  static const ColorFilter _darkMapFilter = ColorFilter.matrix(<double>[
    -0.25, -0.50, -0.10, 0, 225,
    -0.26, -0.52, -0.10, 0, 235,
    -0.24, -0.48, -0.10, 0, 242,
    0, 0, 0, 1, 0,
  ]);

  LatLng _coordsForUser(AdminUserModel u, int index) {
    final city = u.city.toLowerCase();
    final tz = u.timezone.toUpperCase();

    LatLng base = const LatLng(-6.2088, 106.8456);
    if (city.contains('bandung')) {
      base = const LatLng(-6.9175, 107.6191);
    } else if (city.contains('surabaya')) {
      base = const LatLng(-7.2575, 112.7521);
    } else if (city.contains('medan') || city.contains('sumatra')) {
      base = const LatLng(3.5952, 98.6722);
    } else if (city.contains('bali') || city.contains('denpasar')) {
      base = const LatLng(-8.6705, 115.2126);
    } else if (city.contains('makassar') || tz.contains('WITA')) {
      base = const LatLng(-5.1477, 119.4327);
    } else if (city.contains('jayapura') ||
        city.contains('ambon') ||
        tz.contains('WIT')) {
      base = const LatLng(-2.5916, 140.6690);
    } else if (city.contains('singapore')) {
      base = const LatLng(1.3521, 103.8198);
    } else if (city.contains('kuala lumpur') || city.contains('malaysia')) {
      base = const LatLng(3.1390, 101.6869);
    }

    final dLat = ((index % 5) - 2) * 0.12;
    final dLng = ((index % 3) - 1) * 0.12;
    return LatLng(base.latitude + dLat, base.longitude + dLng);
  }

  @override
  Widget build(BuildContext context) {
    final users = widget.users;
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
                    'PETA SEBARAN PENGGUNA',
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
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
          SizedBox(
            height: 220,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapCtrl,
                    options: const MapOptions(
                      initialCenter: _indonesiaCenter,
                      initialZoom: 4.1,
                      minZoom: 2.0,
                      maxZoom: 16.0,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'id.dompetgua',
                        tileBuilder: isDark
                            ? (context, tileWidget, tile) => ColorFiltered(
                                  colorFilter: _darkMapFilter,
                                  child: tileWidget,
                                )
                            : null,
                      ),
                      MarkerLayer(
                        markers: List.generate(users.length, (i) {
                          final u = users[i];
                          return Marker(
                            point: _coordsForUser(u, i),
                            width: 34,
                            height: 34,
                            child: Tooltip(
                              message: '${u.fullName} (${u.city})',
                              child: Container(
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.28),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.primary,
                                    width: 1.8,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF6EE7B7),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Column(
                      children: [
                        _mapBtn(Icons.my_location_rounded, () {
                          _mapCtrl.move(_indonesiaCenter, 4.1);
                        }),
                        const SizedBox(height: 6),
                        _mapBtn(Icons.add_rounded, () {
                          _mapCtrl.move(
                            _mapCtrl.camera.center,
                            (_mapCtrl.camera.zoom + 1.2).clamp(2.0, 16.0),
                          );
                        }),
                        const SizedBox(height: 6),
                        _mapBtn(Icons.remove_rounded, () {
                          _mapCtrl.move(
                            _mapCtrl.camera.center,
                            (_mapCtrl.camera.zoom - 1.2).clamp(2.0, 16.0),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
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

  Widget _mapBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, size: 16, color: Colors.white),
      ),
    );
  }
}