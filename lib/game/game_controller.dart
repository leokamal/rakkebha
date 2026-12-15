import 'package:flutter/foundation.dart';

import 'board.dart';
import 'dealer.dart';
import 'scoring.dart';
import 'shapes.dart';

/// What one placement did, so the UI can animate it.
class Move {
  const Move({
    required this.row,
    required this.col,
    required this.piece,
    required this.lines,
    required this.cleared,
    required this.points,
    required this.combo,
    required this.allClear,
    required this.gameOver,
  });

  final int row;
  final int col;
  final TrayPiece piece;
  final Lines lines;

  /// Colour of every removed block, keyed by cell index.
  final Map<int, int> cleared;

  final int points;

  /// Length of the current clearing streak, 0 if there is none.
  final int combo;

  final bool allClear;
  final bool gameOver;
}

/// The state of one run of the game.
class GameController extends ChangeNotifier {
  GameController({Dealer? dealer, this._best = 0})
    : _dealer = dealer ?? Dealer() {
    _reset();
  }

  final Dealer _dealer;

  Board _board = Board();
  List<TrayPiece?> _tray = const [];
  int _score = 0;
  int _best;
  int _bestBeforeRun = 0;
  int _combo = 0;
  int _movesSinceClear = 0;
  bool _isOver = false;

  Board get board => _board;

  /// Three slots; a slot is null once its piece has been placed.
  List<TrayPiece?> get tray => List.unmodifiable(_tray);

  int get score => _score;
  int get best => _best;
  int get combo => _combo;
  bool get isOver => _isOver;
  bool get isNewBest => _score > _bestBeforeRun;

  /// True while nothing has been placed yet.
  bool get isFresh => _score == 0;

  bool canPlace(int slot, int row, int col) {
    final piece = _tray[slot];
    return !_isOver && piece != null && _board.canPlace(piece.shape, row, col);
  }

  /// Places the piece in [slot] with its top-left corner at ([row], [col]).
  /// Returns null, changing nothing, if it does not fit there.
  Move? place(int slot, int row, int col) {
    if (!canPlace(slot, row, col)) return null;
    final piece = _tray[slot]!;

    final lines = _board.linesCompletedBy(piece.shape, row, col);
    _board.place(piece.shape, row, col, piece.color);
    _tray[slot] = null;

    var points = piece.shape.cells.length * Scoring.perCell;
    var cleared = const <int, int>{};
    var allClear = false;

    if (lines.isEmpty) {
      if (++_movesSinceClear >= Scoring.comboPatience) _combo = 0;
    } else {
      _movesSinceClear = 0;
      _combo++;
      cleared = _board.clear(lines);
      points += Scoring.lineBonus(lines.count, _combo);
      allClear = _board.isClear;
      if (allClear) points += Scoring.allClear;
    }

    _score += points;
    if (_score > _best) _best = _score;

    if (_tray.every((p) => p == null)) _tray = [..._dealer.deal(_board)];
    _isOver = !_hasMove();

    notifyListeners();
    return Move(
      row: row,
      col: col,
      piece: piece,
      lines: lines,
      cleared: cleared,
      points: points,
      combo: _combo,
      allClear: allClear,
      gameOver: _isOver,
    );
  }

  void newGame() {
    _reset();
    notifyListeners();
  }

  Map<String, Object> toJson() => {
    'cells': _board.cells,
    'tray': [
      for (final piece in _tray)
        piece == null ? <int>[] : [piece.shape.index, piece.color],
    ],
    'score': _score,
    'bestBeforeRun': _bestBeforeRun,
    'combo': _combo,
    'movesSinceClear': _movesSinceClear,
  };

  /// Restores a game saved with [toJson]. Returns false, leaving the current
  /// game alone, if the data is not usable.
  bool restore(Object? json) {
    try {
      final map = json! as Map<String, dynamic>;
      final cells = (map['cells'] as List).cast<int>().toList();
      if (cells.length != kBoardSize * kBoardSize ||
          cells.any((c) => c < Board.empty || c >= kColorCount)) {
        return false;
      }
      final tray = <TrayPiece?>[
        for (final entry in map['tray'] as List)
          if ((entry as List).isEmpty)
            null
          else
            TrayPiece(kShapes[entry[0] as int], entry[1] as int),
      ];
      if (tray.length != Dealer.traySize ||
          tray.every((p) => p == null) ||
          tray.any(
            (p) => p != null && (p.color < 0 || p.color >= kColorCount),
          )) {
        return false;
      }
      final score = map['score'] as int;
      final bestBeforeRun = map['bestBeforeRun'] as int;
      final combo = map['combo'] as int;
      final movesSinceClear = map['movesSinceClear'] as int;

      _board = Board.fromCells(cells);
      _tray = tray;
      _score = score;
      _bestBeforeRun = bestBeforeRun;
      if (_score > _best) _best = _score;
      _combo = combo;
      _movesSinceClear = movesSinceClear;
      _isOver = !_hasMove();
      notifyListeners();
      return true;
    } on Object {
      return false;
    }
  }

  bool _hasMove() =>
      _tray.any((p) => p != null && _board.fitsAnywhere(p.shape));

  void _reset() {
    _board = Board();
    _tray = [..._dealer.deal(_board)];
    _score = 0;
    _bestBeforeRun = _best;
    _combo = 0;
    _movesSinceClear = 0;
    _isOver = false;
  }
}
