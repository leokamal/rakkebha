import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rakkebha/app.dart';
import 'package:rakkebha/game/board.dart';
import 'package:rakkebha/services/feedback.dart';
import 'package:rakkebha/services/storage.dart';
import 'package:rakkebha/ui/painting.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

Future<Storage> _launch(
  WidgetTester tester, {
  Map<String, Object> stored = const {},
  List<String> pieces = const ['XX', 'X', 'X'],
}) async {
  tester.view
    ..physicalSize = const Size(1080, 2340)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(stored);
  final storage = await Storage.open();
  await tester.pumpWidget(
    RakkebhaApp(
      storage: storage,
      feedback: GameFeedback(storage, audio: false),
      dealer: FixedDealer(pieces),
    ),
  );
  return storage;
}

/// The home screen animates forever, so settle by waiting a fixed time.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
  await tester.pump(const Duration(milliseconds: 100));
}

final _board = find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter is BoardPainter,
);

BoardPainter _painter(WidgetTester tester) =>
    tester.widget<CustomPaint>(_board).painter! as BoardPainter;

/// Drags the piece of [slot], which is [width] x [height] cells, so that its
/// top-left corner lands on ([row], [col]).
Future<void> _drag(
  WidgetTester tester,
  int slot,
  int row,
  int col, {
  int width = 1,
  int height = 1,
}) async {
  final board = tester.getRect(_board);
  final cell = board.width / kBoardSize;
  final finger =
      board.topLeft +
      Offset((col + width / 2) * cell, (row + height + 1.2) * cell);
  final gesture = await tester.startGesture(
    tester.getCenter(find.byKey(Key('slot$slot'))),
  );
  await gesture.moveTo(finger);
  await tester.pump();
  await gesture.up();
  await _settle(tester);
}

void main() {
  testWidgets('drag a piece from the tray onto the board', (tester) async {
    final storage = await _launch(tester);
    await tester.tap(find.text('Play'));
    await _settle(tester);

    await _drag(tester, 0, 2, 3, width: 2);

    final cells = _painter(tester).cells;
    expect(cells[2 * 8 + 3], isNot(Board.empty));
    expect(cells[2 * 8 + 4], isNot(Board.empty));
    expect(cells.where((c) => c != Board.empty), hasLength(2));
    expect(find.text('2'), findsWidgets);
    expect(storage.best, 2);
    expect(storage.savedGame, isNotNull);
  });

  testWidgets('a drop off the board puts the piece back', (tester) async {
    await _launch(tester);
    await tester.tap(find.text('Play'));
    await _settle(tester);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('slot0'))),
    );
    await gesture.moveBy(const Offset(0, 20));
    await tester.pump();
    await gesture.up();
    await _settle(tester);

    expect(_painter(tester).cells.every((c) => c == Board.empty), isTrue);
    // It can be picked up again.
    await _drag(tester, 0, 0, 0, width: 2);
    expect(_painter(tester).cells[0], isNot(Board.empty));
  });

  testWidgets('the saved game can be continued and finished', (tester) async {
    final storage = await _launch(
      tester,
      stored: {
        'best': 40,
        'game': jsonEncode(
          savedGame(
            [
              '..X.X.X.',
              '.X.X.X.X',
              'X.X.X.X.',
              '.X.X.X.X',
              'X.X.X.X.',
              '.X.X.X.X',
              'X.X.X.X.',
              '.X.X.X.X',
            ],
            ['X', 'XXX', 'XXX'],
            score: 55,
          ),
        ),
      },
    );
    expect(find.text('Best 55'), findsNothing);

    await tester.tap(find.text('Continue'));
    await _settle(tester);
    await _drag(tester, 0, 0, 0);

    expect(find.text('No more moves'), findsOneWidget);
    expect(find.text('NEW BEST!'), findsOneWidget);
    expect(storage.best, 56);
    expect(storage.savedGame, isNull);

    await tester.tap(find.text('Play again'));
    await _settle(tester);
    expect(find.text('No more moves'), findsNothing);
    expect(_painter(tester).cells.every((c) => c == Board.empty), isTrue);
  });

  testWidgets('clearing a line shows praise and removes the blocks', (
    tester,
  ) async {
    await _launch(
      tester,
      stored: {
        'game': jsonEncode(
          savedGame(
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
          ),
        ),
      },
    );
    await tester.tap(find.text('Continue'));
    await _settle(tester);

    final board = tester.getRect(_board);
    final cell = board.width / kBoardSize;
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('slot0'))),
    );
    await gesture.moveTo(board.topLeft + Offset(7.5 * cell, 2.2 * cell));
    await tester.pump();
    expect(_painter(tester).preview?.lines.rows, [0]);
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Nice!'), findsOneWidget);
    expect(find.text('+11'), findsOneWidget);
    await _settle(tester);
    expect(find.text('Nice!'), findsNothing);
    expect(_painter(tester).cells.where((c) => c != Board.empty), hasLength(1));
  });

  testWidgets('pause offers restart and home', (tester) async {
    await _launch(tester);
    await tester.tap(find.text('Play'));
    await _settle(tester);
    await _drag(tester, 1, 0, 0);

    await tester.tap(find.byTooltip('Pause'));
    await _settle(tester);
    await tester.tap(find.text('Restart'));
    await _settle(tester);
    expect(_painter(tester).cells.every((c) => c == Board.empty), isTrue);

    await tester.tap(find.byTooltip('Pause'));
    await _settle(tester);
    await tester.tap(find.text('Home'));
    await _settle(tester);
    expect(find.text('Rakkebha'), findsOneWidget);
  });
}
