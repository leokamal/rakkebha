/// A block shape. Shapes cannot be rotated by the player, so every
/// orientation is its own entry in [kShapes].
class Shape {
  Shape._(this.index, this.rows, this.weight)
    : height = rows.length,
      width = rows.first.length,
      masks = [
        for (final row in rows)
          [
            for (var c = 0; c < row.length; c++)
              if (row[c] == 'X') 1 << c,
          ].fold(0, (a, b) => a | b),
      ],
      cells = [
        for (var r = 0; r < rows.length; r++)
          for (var c = 0; c < rows[r].length; c++)
            if (rows[r][c] == 'X') (r, c),
      ];

  /// Position in [kShapes]; used when saving a game.
  final int index;

  /// Picture of the shape, `X` = block, `.` = hole.
  final List<String> rows;

  /// How often the dealer picks this shape, relative to the others.
  final double weight;

  final int width;
  final int height;

  /// One bit mask per row, bit 0 = leftmost column.
  final List<int> masks;

  /// Occupied (row, column) offsets from the top-left corner.
  final List<(int, int)> cells;

  @override
  String toString() => rows.join('/');
}

/// Base shapes with the total weight of all their orientations.
const List<(List<String>, double)> _families = [
  (['X'], 1.5), // dot
  (['XX'], 4), // domino
  (['XXX'], 6), // line 3
  (['XXXX'], 5), // line 4
  (['XXXXX'], 3), // line 5
  (['XX', 'XX'], 6), // square 2x2
  (['XXX', 'XXX', 'XXX'], 3), // square 3x3
  (['XXX', 'XXX'], 5), // rectangle 2x3
  (['XX', 'X.'], 6), // small corner
  (['XXX', 'X..', 'X..'], 4), // big corner
  (['XXX', 'X..'], 8), // L and J
  (['XXX', '.X.'], 5), // T
  (['XX.', '.XX'], 5), // S and Z
  (['X.', '.X'], 2), // diagonal 2
  (['X..', '.X.', '..X'], 1), // diagonal 3
];

/// Every distinct orientation (rotations and mirror images) of every family.
final List<Shape> kShapes = _buildShapes();

List<Shape> _buildShapes() {
  final shapes = <Shape>[];
  for (final (base, familyWeight) in _families) {
    final variants = <String, List<String>>{};
    for (var shape in [base, _mirror(base)]) {
      for (var turn = 0; turn < 4; turn++) {
        variants.putIfAbsent(shape.join('/'), () => shape);
        shape = _rotate(shape);
      }
    }
    for (final rows in variants.values) {
      shapes.add(Shape._(shapes.length, rows, familyWeight / variants.length));
    }
  }
  return List.unmodifiable(shapes);
}

List<String> _mirror(List<String> rows) => [
  for (final row in rows) row.split('').reversed.join(),
];

/// Rotates clockwise by 90 degrees.
List<String> _rotate(List<String> rows) => [
  for (var c = 0; c < rows.first.length; c++)
    [for (var r = rows.length - 1; r >= 0; r--) rows[r][c]].join(),
];
