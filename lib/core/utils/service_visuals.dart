import 'package:flutter/material.dart';

/// Icon, tint and copy for each service category the backend returns.
/// Each service has its own soft tint so lists scan quickly; status colours stay for status.
class ServiceVisual {
  const ServiceVisual(this.label, this.icon, this.color, this.tint, this.tagline);
  final String label;
  final IconData icon;

  /// Icon colour.
  final Color color;

  /// Tile background.
  final Color tint;
  final String tagline;

  static const _map = {
    'cook': ServiceVisual(
      'Cook',
      Icons.soup_kitchen_outlined,
      Color(0xFFE2552F),
      Color(0xFFFFEEE8),
      'Home-style meals',
    ),
    'maid': ServiceVisual(
      'Maid',
      Icons.cleaning_services_outlined,
      Color(0xFF4F3FE0),
      Color(0xFFEEEBFF),
      'Cleaning & chores',
    ),
    'electrician': ServiceVisual(
      'Electrician',
      Icons.bolt_outlined,
      Color(0xFFB7791F),
      Color(0xFFFFF4D6),
      'Wiring & fixtures',
    ),
    'plumber': ServiceVisual(
      'Plumber',
      Icons.water_drop_outlined,
      Color(0xFF1F6FB2),
      Color(0xFFE3F1FB),
      'Leaks & pipes',
    ),
    'painter': ServiceVisual(
      'Painter',
      Icons.format_paint_outlined,
      Color(0xFF0A8A66),
      Color(0xFFE4F6EF),
      'Walls & touch-ups',
    ),
  };

  static ServiceVisual of(String name) =>
      _map[name.toLowerCase()] ??
      ServiceVisual(
        name.isEmpty ? 'Service' : name[0].toUpperCase() + name.substring(1),
        Icons.home_repair_service_outlined,
        const Color(0xFF4F3FE0),
        const Color(0xFFEEEBFF),
        'Home service',
      );
}

/// Rounded tinted square holding the service icon.
class ServiceIcon extends StatelessWidget {
  const ServiceIcon(this.service, {super.key, this.size = 46, this.faded = false});
  final String service;
  final double size;
  final bool faded;

  @override
  Widget build(BuildContext context) {
    final v = ServiceVisual.of(service);
    return Opacity(
      opacity: faded ? 0.5 : 1,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: v.tint, borderRadius: BorderRadius.circular(size * 0.3)),
        child: Icon(v.icon, color: v.color, size: size * 0.5),
      ),
    );
  }
}
