import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rakkebha/game/board.dart';
import 'package:rakkebha/game/dealer.dart';
import 'package:rakkebha/game/game_controller.dart';
import 'package:rakkebha/game/shapes.dart';

import 'fixtures.dart';

void main() {
  group('shapes', () {
    test('are distinct and at most five cells long', () {
      expect(
        kShapes.map((s) => s.toString()).toSet(),
        hasLength(kShapes.length),
      );
      for (final s in kShapes) {
        expect(max(s.width, s.height), lessThanOrEqualTo(5), reason: '$s');
      }
    });

    test('include every orientation', () {
      // Four turns of L and four of its mirror image, J.
      expect(
        kShapes.where((s) => s.cells.length == 4 && _isL(s)),
        hasLength(8),
      );
      expect(kShapes.where((s) => s.toString() == 'XXXXX'), hasLength(1));
      expect(shape('X/X/X/X/X').height, 5);
    });
  });

  group('board', () {
    test('refuses pieces that leave the grid or overlap', () {
      final board = Board();
      expect(board.canPlace(shape('XXX'), 0, 5), isTrue);
      expect(board.canPlace(shape('XXX'), 0, 6), isFalse);
      expect(board.canPlace(shape('XXX'), -1, 0), isFalse);
      board.place(shape('X'), 0, 6, 0);
      expect(board.canPlace(shape('XXX'), 0, 5), isFalse);
    });
  });

  group('scoring', () {
    GameController gameWith(
      List<String> rows,
      List<String> tray, {
      int combo = 0,
    }) {
      final game = GameController(dealer: FixedDealer(['X', 'X', 'X']));
      expect(game.restore(savedGame(rows, tray, combo: combo)), isTrue);
      return game;
    }

    test('one point per block when nothing clears', () {
      final game = GameController(dealer: FixedDealer(['XX/XX', 'X', 'X']));
      expect(game.place(0, 0, 0)!.points, 4);
      expect(game.score, 4);
      expect(game.best, 4);
      expect(game.tray.first, isNull);
    });

    test('a row and a column clear together, emptying the board', () {
      final game = gameWith(
        [
          '.XXXXXXX',
          'X.......',
          'X.......',
          'X.......',
          'X.......',
          'X.......',
          'X.......',
          'X.......',
        ],
        ['X', 'XX', 'XX'],
      );

      final move = game.place(0, 0, 0)!;

      expect(move.lines.rows, [0]);
      expect(move.lines.cols, [0]);
      expect(move.cleared, hasLength(15));
      expect(move.allClear, isTrue);
      expect(move.points, 1 + 30 + 300);
      expect(game.board.isClear, isTrue);
    });

    test('a streak multiplies the bonus and ends after three idle moves', () {
      final game = gameWith(
        [
          'XXXXXXX.',
          'X.......',
          '........',
          '........',
          '........',
          '........',
          '........',
          '........',
        ],
        ['X', 'X', 'X'],
        combo: 2,
      );

      final clearing = game.place(0, 0, 7)!;
      expect(clearing.combo, 3);
      expect(clearing.points, 1 + 10 * 3);

      expect(game.place(1, 4, 0)!.combo, 3);
      expect(game.place(2, 4, 2)!.combo, 3);
      expect(game.place(0, 4, 4)!.combo, 0);
    });

    test('the tray refills once all three pieces are placed', () {
      final game = GameController(dealer: FixedDealer(['X', 'X', 'X']));
      game
        ..place(0, 0, 0)
        ..place(1, 0, 2);
      expect(game.tray.whereType<TrayPiece>(), hasLength(1));
      game.place(2, 0, 4);
      expect(game.tray.whereType<TrayPiece>(), hasLength(3));
    });

    test('an occupied spot changes nothing', () {
      final game = GameController(dealer: FixedDealer(['X', 'X', 'X']));
      game.place(0, 3, 3);
      expect(game.place(1, 3, 3), isNull);
      expect(game.score, 1);
      expect(game.tray[1], isNotNull);
    });
  });

  group('game over', () {
    test('does not happen while a clear makes room', () {
      final game = GameController(dealer: FixedDealer(['X', 'X', 'X']));
      // Single holes only, so a domino cannot go anywhere.
      game.restore(
        savedGame(
          [
            '.XXXXXX.',
            'X.XXXXXX',
            'XX.XXXXX',
            'XXX.XXXX',
            'XXXX.XXX',
            'XXXXX.XX',
            'XXXXXX.X',
            'XXXXXXX.',
          ],
          ['X', 'XX', 'XX'],
        ),
      );
      expect(game.isOver, isFalse);

      final move = game.place(0, 1, 1)!;

      // Row 1 had one other hole-free line: it clears, leaving room.
      expect(move.lines.rows, [1]);
      expect(game.isOver, isFalse);
    });

    test('is detected', () {
      final game = GameController(dealer: FixedDealer(['X', 'X', 'X']));
      game.restore(
        savedGame(
          [
            '.X.X.X.X',
            'X.X.X.X.',
            '.X.X.X.X',
            'X.X.X.X.',
            '.X.X.X.X',
            'X.X.X.X.',
            '.X.X.X.X',
            'X.X.X.X.',
          ],
          ['XX', 'XX', 'XX'],
        ),
      );
      expect(game.isOver, isTrue);
      expect(game.place(0, 0, 0), isNull);

      game.newGame();
      expect(game.isOver, isFalse);
      expect(game.score, 0);
      expect(game.board.isClear, isTrue);
    });
  });

  group('saving', () {
    test('survives a round trip through JSON', () {
      final game = GameController(dealer: Dealer(Random(1)));
      final first = game.tray[0]!;
      game.place(0, 0, 0);

      final copy = GameController(dealer: Dealer(Random(2)));
      expect(copy.restore(jsonDecode(jsonEncode(game.toJson()))), isTrue);

      expect(copy.score, first.shape.cells.length);
      expect(copy.board.cells, game.board.cells);
      expect(copy.tray[0], isNull);
      expect(copy.tray[1]!.shape, game.tray[1]!.shape);
      expect(copy.tray[2]!.color, game.tray[2]!.color);
    });

    test('rejects damaged data and keeps the current game', () {
      final game = GameController(dealer: FixedDealer(['X', 'X', 'X']));
      game.place(0, 0, 0);
      for (final bad in <Object?>[
        null,
        'nonsense',
        <String, dynamic>{},
        <String, dynamic>{
          ...game.toJson(),
          'cells': <int>[1, 2],
        },
        <String, dynamic>{
          ...game.toJson(),
          'tray': [
            [9999, 0],
            <int>[],
            <int>[],
          ],
        },
      ]) {
        expect(game.restore(bad), isFalse, reason: '$bad');
      }
      expect(game.score, 1);
    });
  });

  group('dealer', () {
    test('knows when a set cannot be placed', () {
      final empty = List.filled(kBoardSize, 0);
      final full = List.filled(kBoardSize, kFullRow);
      final three = [shape('XXX/XXX/XXX'), shape('X'), shape('X')];
      expect(Dealer.canPlaceAll(empty, three), isTrue);
      expect(Dealer.canPlaceAll(full, three), isFalse);
    });

    test('counts the room that clearing a line makes', () {
      // Only (0, 7) is free; filling it clears row 0 for the long piece.
      final board = [kFullRow & ~(1 << 7), ...List.filled(7, kFullRow & ~1)];
      expect(Dealer.canPlaceAll(board, [shape('XXXXX'), shape('X')]), isTrue);
    });

    test('always offers a piece that fits when something can fit', () {
      for (var seed = 0; seed < 300; seed++) {
        final random = Random(seed);
        final board = Board.fromCells([
          for (var i = 0; i < kBoardSize * kBoardSize; i++)
            random.nextDouble() < 0.75 ? 0 : Board.empty,
        ]);
        final pieces = Dealer(random).deal(board);
        expect(pieces, hasLength(3));
        expect(
          pieces.any((p) => board.fitsAnywhere(p.shape)),
          isTrue,
          reason: 'seed $seed',
        );
      }
    });

    test('a long random run stays consistent', () {
      final random = Random(7);
      final game = GameController(dealer: Dealer(random));
      var games = 0;
      for (var step = 0; step < 3000; step++) {
        final moves = [
          for (var slot = 0; slot < 3; slot++)
            for (var r = 0; r < kBoardSize; r++)
              for (var c = 0; c < kBoardSize; c++)
                if (game.canPlace(slot, r, c)) (slot, r, c),
        ];
        expect(moves.isEmpty, game.isOver);
        if (game.isOver) {
          game.newGame();
          games++;
          continue;
        }
        final (slot, r, c) = moves[random.nextInt(moves.length)];
        final before = game.score;
        game.place(slot, r, c);
        expect(game.score, greaterThan(before));
        // Full lines never stay on the board.
        expect(Board.fullLines(game.board.rowMasks).isEmpty, isTrue);
      }
      expect(games, greaterThan(0));
    });
  });
}

bool _isL(Shape s) =>
    (s.width == 3 && s.height == 2 || s.width == 2 && s.height == 3) &&
    // Three of the four cells in a straight line along the long side, with
    // the fourth at one end of it.
    (s.width == 3
        ? s.rows.any((row) => row == 'XXX') &&
              s.rows.any((row) => row == 'X..' || row == '..X')
        : [0, 1].any((c) => s.rows.every((row) => row[c] == 'X')) &&
              (s.rows.first == 'XX' || s.rows.last == 'XX'));
