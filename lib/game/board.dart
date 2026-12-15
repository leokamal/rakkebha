import 'shapes.dart';

/// Number of rows and columns on the board.
const int kBoardSize = 8;

/// Row mask of a completely filled row.
const int kFullRow = (1 << kBoardSize) - 1;

/// Rows and columns that are completely filled.
class Lines {
  const Lines(this.rows, this.cols);

  static const none = Lines([], []);

  final List<int> rows;
  final List<int> cols;

  int get count => rows.length + cols.length;

  bool get isEmpty => count == 0;

  bool contains(int row, int col) => rows.contains(row) || cols.contains(col);
}

/// The 8x8 grid. A cell holds a colour index, or [empty].
class Board {
  Board() : _cells = List.filled(kBoardSize * kBoardSize, empty);

  Board.fromCells(List<int> cells)
    : assert(cells.length == kBoardSize * kBoardSize),
      _cells = List.of(cells);

  static const int empty = -1;

  final List<int> _cells;

  List<int> get cells => List.unmodifiable(_cells);

  int at(int row, int col) => _cells[row * kBoardSize + col];

  void set(int row, int col, int color) {
    _cells[row * kBoardSize + col] = color;
  }

  bool get isClear => _cells.every((c) => c == empty);

  /// One bit mask of occupied cells per row.
  List<int> get rowMasks => [
    for (var r = 0; r < kBoardSize; r++)
      [
        for (var c = 0; c < kBoardSize; c++)
          if (at(r, c) != empty) 1 << c,
      ].fold(0, (a, b) => a | b),
  ];

  bool canPlace(Shape shape, int row, int col) {
    if (row < 0 || col < 0) return false;
    if (row + shape.height > kBoardSize || col + shape.width > kBoardSize) {
      return false;
    }
    return shape.cells.every((o) => at(row + o.$1, col + o.$2) == empty);
  }

  bool fitsAnywhere(Shape shape) {
    for (var r = 0; r <= kBoardSize - shape.height; r++) {
      for (var c = 0; c <= kBoardSize - shape.width; c++) {
        if (canPlace(shape, r, c)) return true;
      }
    }
    return false;
  }

  /// The lines that would be full after putting [shape] at ([row], [col]).
  Lines linesCompletedBy(Shape shape, int row, int col) {
    if (!canPlace(shape, row, col)) return Lines.none;
    final masks = rowMasks;
    for (var r = 0; r < shape.height; r++) {
      masks[row + r] |= shape.masks[r] << col;
    }
    return fullLines(masks);
  }

  /// Puts [shape] on the board without clearing any line.
  void place(Shape shape, int row, int col, int color) {
    assert(canPlace(shape, row, col));
    for (final (dr, dc) in shape.cells) {
      set(row + dr, col + dc, color);
    }
  }

  /// Empties every cell of [lines] and returns the colours that were there,
  /// keyed by cell index.
  Map<int, int> clear(Lines lines) {
    final removed = <int, int>{};
    for (var r = 0; r < kBoardSize; r++) {
      for (var c = 0; c < kBoardSize; c++) {
        if (lines.contains(r, c) && at(r, c) != empty) {
          removed[r * kBoardSize + c] = at(r, c);
          set(r, c, empty);
        }
      }
    }
    return removed;
  }

  static Lines fullLines(List<int> rowMasks) {
    final rows = <int>[];
    var columns = kFullRow;
    for (var r = 0; r < kBoardSize; r++) {
      if (rowMasks[r] == kFullRow) rows.add(r);
      columns &= rowMasks[r];
    }
    return Lines(rows, [
      for (var c = 0; c < kBoardSize; c++)
        if (columns & (1 << c) != 0) c,
    ]);
  }
}
