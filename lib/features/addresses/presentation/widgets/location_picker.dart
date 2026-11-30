import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../core/widgets/static_map.dart';

/// Map with a fixed centre pin. The user drags the map under the pin.
/// [onChanged] fires with the centre whenever a move ends.
class LocationPicker extends StatefulWidget {
  const LocationPicker({
    super.key,
    required this.initial,
    required this.onChanged,
    this.height = 240,
    this.autoLocate = false,
    this.radius = 22,
    this.pinColor = AppColors.coral,
    this.showRadius = false,
    this.showHint = true,
    this.locateLabel = false,
    this.controlsBottomPadding = 12,
  });

  final LatLng initial;
  final ValueChanged<LatLng> onChanged;
  final double height;

  /// Jump to the device location on open (used for new addresses).
  final bool autoLocate;

  /// Corner radius; 0 for a full-bleed header map.
  final double radius;
  final Color pinColor;

  /// Shaded "you get jobs around here" circle (partner signup).
  final bool showRadius;
  final bool showHint;

  /// Show "Locate me" text next to the location icon.
  final bool locateLabel;

  /// Lift the locate button (e.g. above a sheet overlapping the map).
  final double controlsBottomPadding;

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  final _map = MapController();
  bool _locating = false;
  bool _moving = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoLocate) WidgetsBinding.instance.addPostFrameCallback((_) => _locate(silent: true));
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  Future<void> _locate({bool silent = false}) async {
    setState(() => _locating = true);
    try {
      final pos = await LocationService.current();
      final p = LatLng(pos.latitude, pos.longitude);
      _map.move(p, 17);
      widget.onChanged(p);
    } on LocationException catch (e) {
      if (!silent && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!silent && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Couldn't get your location. Move the pin instead.")));
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: SizedBox(
        height: widget.height,
        child: Stack(
          children: [
            FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: widget.initial,
                initialZoom: 16,
                backgroundColor: AppColors.mapGround,
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
                onMapEvent: (event) {
                  if (event is MapEventMoveStart) {
                    setState(() => _moving = true);
                  } else if (event is MapEventMoveEnd ||
                      event is MapEventFlingAnimationEnd ||
                      event is MapEventDoubleTapZoomEnd ||
                      event is MapEventScrollWheelZoom) {
                    setState(() => _moving = false);
                    widget.onChanged(event.camera.center);
                  }
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.localservices.local_services_customer_app',
                ),
              ],
            ),
            if (widget.showRadius)
              IgnorePointer(
                child: Center(
                  child: Container(
                    width: widget.height * 0.95,
                    height: widget.height * 0.95,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.iris.withValues(alpha: 0.10),
                      border: Border.all(color: AppColors.iris.withValues(alpha: 0.45), width: 1.5),
                    ),
                  ),
                ),
              ),
            // Centre pin, lifted while the map moves; its tip sits on the centre.
            IgnorePointer(
              child: Center(
                child: AnimatedSlide(
                  duration: const Duration(milliseconds: 150),
                  offset: Offset(0, _moving ? -0.62 : -0.45),
                  child: MapPin(color: widget.pinColor, size: 36),
                ),
              ),
            ),
            if (widget.showHint)
              Positioned(
                left: 12,
                top: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.ink.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: const Text(
                    'Move the map to place the pin',
                    style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            Positioned(
              right: 12,
              bottom: widget.controlsBottomPadding,
              child: Material(
                color: Colors.white,
                elevation: 0,
                shadowColor: Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _locating ? null : _locate,
                  child: Container(
                    height: 44,
                    constraints: const BoxConstraints(minWidth: 44),
                    padding: EdgeInsets.symmetric(horizontal: widget.locateLabel ? 14 : 0),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.ink.withValues(alpha: 0.12),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_locating)
                          const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        else
                          const Icon(Icons.my_location_rounded, color: AppColors.iris, size: 20),
                        if (widget.locateLabel) ...[
                          const SizedBox(width: 6),
                          const Text(
                            'Locate me',
                            style: TextStyle(color: AppColors.iris, fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 10,
              bottom: widget.controlsBottomPadding - 6,
              child: const Text('© OpenStreetMap', style: TextStyle(fontSize: 10, color: Colors.black54)),
            ),
          ],
        ),
      ),
    );
  }
}
