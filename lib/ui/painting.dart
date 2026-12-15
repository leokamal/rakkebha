import 'package:flutter/material.dart';

import '../game/board.dart';
import '../game/shapes.dart';
import 'theme.dart';

/// Draws one bevelled block filling [rect].
void paintBlock(Canvas canvas, Rect rect, Color color, {double opacity = 1}) {
  final tile = rect.deflate(rect.width * 0.035);
  final radius = Radius.circular(tile.width * 0.2);
  final outer = RRect.fromRectAndRadius(tile, radius);

  Color shade(Color towards, double amount) =>
      Color.lerp(color, towards, amount)!.withValues(alpha: opacity);

  canvas.drawRRect(outer, Paint()..color = shade(Colors.black, 0.32));

  // Lit face, sitting a little high so a dark lip shows underneath.
  final face = Rect.fromLTRB(
    tile.left + tile.width * 0.06,
    tile.top + tile.width * 0.04,
    tile.right - tile.width * 0.06,
    tile.bottom - tile.width * 0.13,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(face, Radius.circular(tile.width * 0.16)),
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [shade(Colors.white, 0.3), shade(Colors.black, 0.02)],
      ).createShader(face),
  );

  // Glint.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(
        face.left + face.width * 0.14,
        face.top + face.height * 0.11,
        face.width * 0.34,
        face.height * 0.15,
      ),
      Radius.circular(face.height * 0.08),
    ),
    Paint()..color = Colors.white.withValues(alpha: 0.5 * opacity),
  );
}

/// A shape on its own, as shown in the tray and under the finger.
class ShapePainter extends CustomPainter {
  const ShapePainter(this.shape, this.color);

  final Shape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / shape.width;
    for (final (r, c) in shape.cells) {
      paintBlock(canvas, Rect.fromLTWH(c * cell, r * cell, cell, cell), color);
    }
  }

  @override
  bool shouldRepaint(ShapePainter old) =>
      old.shape != shape || old.color != color;
}

/// Where a dragged piece would land.
class Preview {
  const Preview(this.shape, this.color, this.row, this.col, this.lines);

  final Shape shape;
  final int color;
  final int row;
  final int col;
  final Lines lines;

  @override
  bool operator ==(Object other) =>
      other is Preview &&
      other.shape == shape &&
      other.color == color &&
      other.row == row &&
      other.col == col;

  @override
  int get hashCode => Object.hash(shape, color, row, col);
}

class BoardPainter extends CustomPainter {
  BoardPainter(this.cells, this.preview);

  /// Snapshot of the board's cells.
  final List<int> cells;
  final Preview? preview;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / kBoardSize;
    Rect rectOf(int row, int col) =>
        Rect.fromLTWH(col * cell, row * cell, cell, cell);

    final preview = this.preview;
    final emptyPaint = Paint()..color = Palette.cell;

    for (var r = 0; r < kBoardSize; r++) {
      for (var c = 0; c < kBoardSize; c++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            rectOf(r, c).deflate(cell * 0.03),
            Radius.circular(cell * 0.14),
          ),
          emptyPaint,
        );
        final color = cells[r * kBoardSize + c];
        if (color == Board.empty) continue;
        // Blocks in a line about to clear take the dragged piece's colour.
        final doomed = preview != null && preview.lines.contains(r, c);
        paintBlock(
          canvas,
          rectOf(r, c),
          Palette.blocks[doomed ? preview.color : color],
        );
      }
    }

    if (preview == null) return;
    final completes = !preview.lines.isEmpty;
    for (final (dr, dc) in preview.shape.cells) {
      paintBlock(
        canvas,
        rectOf(preview.row + dr, preview.col + dc),
        Palette.blocks[preview.color],
        opacity: completes ? 0.85 : 0.4,
      );
    }
    if (!completes) return;

    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = cell * 0.08
      ..color = Colors.white.withValues(alpha: 0.85);
    void outline(Rect rect) => canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(cell * 0.18)),
      glow,
    );
    for (final r in preview.lines.rows) {
      outline(Rect.fromLTWH(0, r * cell, size.width, cell));
    }
    for (final c in preview.lines.cols) {
      outline(Rect.fromLTWH(c * cell, 0, cell, size.height));
    }
  }

  @override
  bool shouldRepaint(BoardPainter old) =>
      old.preview != preview || !_same(old.cells, cells);

  static bool _same(List<int> a, List<int> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
