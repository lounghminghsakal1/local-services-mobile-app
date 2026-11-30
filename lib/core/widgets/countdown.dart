import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Rebuilds every second with the time left until [deadline].
/// Calls [onExpired] once when the deadline passes.
class CountdownBuilder extends StatefulWidget {
  const CountdownBuilder({super.key, required this.deadline, required this.builder, this.onExpired});

  final DateTime deadline;
  final Widget Function(BuildContext context, Duration remaining) builder;
  final VoidCallback? onExpired;

  @override
  State<CountdownBuilder> createState() => _CountdownBuilderState();
}

class _CountdownBuilderState extends State<CountdownBuilder> {
  Timer? _timer;
  bool _fired = false;

  Duration get _remaining => widget.deadline.difference(DateTime.now());

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (!_fired && _remaining.isNegative) {
        _fired = true;
        widget.onExpired?.call();
      }
    });
  }

  @override
  void didUpdateWidget(covariant CountdownBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.deadline != widget.deadline) _fired = false;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _remaining);
}

/// A compact "mm:ss left" chip.
class CountdownChip extends StatelessWidget {
  const CountdownChip({
    super.key,
    required this.deadline,
    this.color = AppColors.coralDeep,
    this.background = AppColors.coralTint,
    this.onExpired,
    this.suffix = 'left',
  });
  final DateTime deadline;
  final Color color;
  final Color background;
  final VoidCallback? onExpired;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return CountdownBuilder(
      deadline: deadline,
      onExpired: onExpired,
      builder: (context, left) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(100)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.timer_outlined, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              left.isNegative ? 'Time is up' : '${Fmt.countdown(left)} $suffix',
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Coral ring that empties as the deadline approaches, with mm:ss in the middle.
class CountdownRing extends StatelessWidget {
  const CountdownRing({
    super.key,
    required this.deadline,
    required this.total,
    this.size = 104,
    this.caption = 'to decide',
    this.background = AppColors.coralTint,
    this.track = const Color(0xFFFFD3C6),
    this.textColor = AppColors.ink,
    this.captionColor = AppColors.coralDeep,
    this.onExpired,
  });

  final DateTime deadline;

  /// Full window (e.g. 30 min) used to compute how full the ring is.
  final Duration total;
  final double size;
  final String caption;
  final Color background;
  final Color track;
  final Color textColor;
  final Color captionColor;
  final VoidCallback? onExpired;

  @override
  Widget build(BuildContext context) {
    return CountdownBuilder(
      deadline: deadline,
      onExpired: onExpired,
      builder: (context, left) {
        final fraction = left.isNegative ? 0.0 : (left.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
        return SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _RingPainter(fraction: fraction, track: track, stroke: size * 0.1),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    Fmt.countdown(left),
                    style: TextStyle(
                      fontSize: size * 0.21,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    caption,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: captionColor),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.fraction, required this.track, required this.stroke});
  final double fraction;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    final base = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final arc = Paint()
      ..color = AppColors.coral
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(r, 0, math.pi * 2, false, base);
    if (fraction > 0) canvas.drawArc(r, -math.pi / 2, math.pi * 2 * fraction, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.fraction != fraction || old.track != track;
}
