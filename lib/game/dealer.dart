import 'dart:math';

import 'board.dart';
import 'shapes.dart';

/// Number of block colours the UI provides.
const int kColorCount = 7;

/// A shape waiting in the tray.
class TrayPiece {
  const TrayPiece(this.shape, this.color);

  final Shape shape;
  final int color;
}

/// Deals sets of three pieces.
///
/// It looks for a set that can be placed completely in at least one order, so a
/// game is lost by placing badly rather than by an impossible deal. On a board
/// too crowded for that, it still hands out at least one piece that fits.
class Dealer {
  Dealer([Random? random]) : _random = random ?? Random();

  static const int traySize = 3;
  static const int _attempts = 30;
  static const int _searchBudget = 3000;

  final Random _random;

  List<TrayPiece> deal(Board board) {
    final masks = board.rowMasks;
    for (var attempt = 0; attempt < _attempts; attempt++) {
      final shapes = List.generate(traySize, (_) => _pick(kShapes));
      if (canPlaceAll(masks, shapes)) return _paint(shapes);
    }

    final fitting = kShapes.where(board.fitsAnywhere).toList();
    return _paint(
      [
        fitting.isEmpty ? _pick(kShapes) : _pick(fitting),
        for (var i = 1; i < traySize; i++) _pick(kShapes),
      ]..shuffle(_random),
    );
  }

  /// Whether every shape of [shapes] can be placed in some order, with full
  /// lines clearing in between. Gives up (returns false) after a bounded search.
  static bool canPlaceAll(List<int> rowMasks, List<Shape> shapes) {
    var budget = _searchBudget;

    bool search(List<int> board, List<Shape> remaining) {
      if (remaining.isEmpty) return true;
      for (var i = 0; i < remaining.length; i++) {
        final shape = remaining[i];
        final rest = [...remaining]..removeAt(i);
        for (var row = 0; row <= kBoardSize - shape.height; row++) {
          for (var col = 0; col <= kBoardSize - shape.width; col++) {
            if (!_fits(board, shape, row, col)) continue;
            if (--budget < 0) return false;
            if (search(_after(board, shape, row, col), rest)) return true;
          }
        }
      }
      return false;
    }

    return search(rowMasks, shapes);
  }

  static bool _fits(List<int> board, Shape shape, int row, int col) {
    for (var r = 0; r < shape.height; r++) {
      if (board[row + r] & (shape.masks[r] << col) != 0) return false;
    }
    return true;
  }

  static List<int> _after(List<int> board, Shape shape, int row, int col) {
    final next = [...board];
    for (var r = 0; r < shape.height; r++) {
      next[row + r] |= shape.masks[r] << col;
    }
    final lines = Board.fullLines(next);
    if (lines.isEmpty) return next;
    var keep = kFullRow;
    for (final c in lines.cols) {
      keep &= ~(1 << c);
    }
    for (var r = 0; r < kBoardSize; r++) {
      next[r] = lines.rows.contains(r) ? 0 : next[r] & keep;
    }
    return next;
  }

  Shape _pick(List<Shape> from) {
    var roll =
        _random.nextDouble() * from.fold<double>(0, (sum, s) => sum + s.weight);
    for (final shape in from) {
      roll -= shape.weight;
      if (roll <= 0) return shape;
    }
    return from.last;
  }

  List<TrayPiece> _paint(List<Shape> shapes) {
    final colors = List.generate(kColorCount, (i) => i)..shuffle(_random);
    return [
      for (var i = 0; i < shapes.length; i++) TrayPiece(shapes[i], colors[i]),
    ];
  }
}
