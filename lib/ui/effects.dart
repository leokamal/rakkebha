import 'dart:math';

import 'package:flutter/material.dart';

import '../game/board.dart';
import 'painting.dart';
import 'theme.dart';

/// Runs an animation once, then reports that it can be removed.
class OneShot extends StatefulWidget {
  const OneShot({
    super.key,
    required this.duration,
    required this.builder,
    required this.onDone,
  });

  final Duration duration;
  final Widget Function(BuildContext context, double t) builder;
  final VoidCallback onDone;

  @override
  State<OneShot> createState() => _OneShotState();
}

class _OneShotState extends State<OneShot> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => widget.builder(context, _controller.value),
  );
}

/// Removed blocks flashing, shrinking and breaking into sparks, spreading
/// outwards from where the piece was dropped.
class ClearPainter extends CustomPainter {
  const ClearPainter(this.cleared, this.origin, this.t);

  /// Colour index of each removed block, keyed by cell index.
  final Map<int, int> cleared;

  /// Drop point in cell units.
  final Offset origin;

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / kBoardSize;
    for (final MapEntry(key: index, value: color) in cleared.entries) {
      final center = Offset(
        index % kBoardSize + 0.5,
        index ~/ kBoardSize + 0.5,
      );
      final delay = min((center - origin).distance * 0.045, 0.35);
      final local = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
      final tint = Palette.blocks[color];
      final at = center * cell;

      if (local < 0.45) {
        final shrink = Curves.easeInBack.transform(local / 0.45);
        final side = cell * (1 - shrink).clamp(0.0, 1.15);
        final rect = Rect.fromCenter(center: at, width: side, height: side);
        paintBlock(canvas, rect, Color.lerp(tint, Colors.white, local * 1.6)!);
      }
      if (local <= 0) continue;

      final random = Random(index);
      final fly = Curves.easeOutCubic.transform(local);
      for (var i = 0; i < 4; i++) {
        final angle = random.nextDouble() * 2 * pi;
        final reach = cell * (0.4 + random.nextDouble() * 0.9);
        final spark =
            at +
            Offset(cos(angle), sin(angle)) * reach * fly +
            Offset(0, cell * 0.8 * local * local);
        final side = cell * 0.16 * (1 - local);
        canvas.drawRect(
          Rect.fromCenter(center: spark, width: side, height: side),
          Paint()..color = Color.lerp(tint, Colors.white, 0.35)!,
        );
      }
    }
  }

  @override
  bool shouldRepaint(ClearPainter old) => old.t != t;
}

/// Text that pops in, drifts up and fades away.
class FloatingLabel extends StatelessWidget {
  const FloatingLabel({
    super.key,
    required this.t,
    required this.text,
    required this.fontSize,
    this.color = Palette.text,
  });

  final double t;
  final String text;
  final double fontSize;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pop = Curves.easeOutBack.transform((t * 4).clamp(0.0, 1.0));
    final fade = 1 - ((t - 0.65) / 0.35).clamp(0.0, 1.0);
    return Opacity(
      opacity: fade,
      child: Transform.translate(
        offset: Offset(0, -fontSize * 1.2 * Curves.easeOut.transform(t)),
        child: Transform.scale(
          scale: 0.4 + 0.6 * pop,
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: color,
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              height: 1.15,
              shadows: const [
                Shadow(color: Colors.black87, blurRadius: 8),
                Shadow(color: Colors.black54, offset: Offset(0, 3)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
