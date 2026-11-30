import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../theme/app_theme.dart';

/// Non-interactive OpenStreetMap backdrop with up to two markers:
/// the place (coral pin) and a person (Iris dot with initial).
class StaticMap extends StatelessWidget {
  const StaticMap({super.key, required this.center, this.place, this.person, this.personLabel = '', this.zoom = 14});

  final LatLng center;
  final LatLng? place;
  final LatLng? person;
  final String personLabel;
  final double zoom;

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      options: MapOptions(
        initialCenter: center,
        initialZoom: zoom,
        interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.localservices.local_services_customer_app',
        ),
        MarkerLayer(
          markers: [
            if (place != null)
              Marker(point: place!, width: 44, height: 52, alignment: Alignment.topCenter, child: const MapPin()),
            if (person != null)
              Marker(
                point: person!,
                width: 44,
                height: 44,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.iris,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.ink.withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    personLabel.isEmpty ? '' : personLabel[0].toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// The coral teardrop pin used on every map.
class MapPin extends StatelessWidget {
  const MapPin({super.key, this.color = AppColors.coral, this.size = 40});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.rotate(
          angle: -0.785398, // -45°
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(size / 2),
                topRight: Radius.circular(size / 2),
                bottomRight: Radius.circular(size / 2),
              ),
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: [
                BoxShadow(color: AppColors.ink.withValues(alpha: 0.25), blurRadius: 14, offset: const Offset(0, 6)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 14,
          height: 6,
          decoration: BoxDecoration(
            color: AppColors.ink.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ],
    );
  }
}
