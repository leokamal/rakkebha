// Renders the Google Play screenshots from the real app: the same widgets and
// painters players see, laid out for a 1080x1920 phone and drawn with the real
// Roboto font from the Flutter SDK. It is a test only so that it can drive the
// app (taps, drags, saved games) without a device or emulator.
//
// Run from the project root:
//
//     flutter test tool/store_screenshots_test.dart
//
// Output: store/screenshots/*.png, 24-bit PNG without alpha, 1080x1920 (16:9),
// which Google Play accepts. The status bar and navigation bar are not drawn.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rakkebha/game/board.dart';
import 'package:rakkebha/services/feedback.dart';
import 'package:rakkebha/services/storage.dart';
import 'package:rakkebha/ui/home_screen.dart';
import 'package:rakkebha/ui/painting.dart';
import 'package:rakkebha/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/fixtures.dart';
import 'png.dart';

const _width = 1080;
const _height = 1920;
const _pixelRatio = 3.0;
const _out = 'store/screenshots';

/// Block colours by index: coral, tangerine, saffron, mint, sky, indigo, orchid.
const _letters = 'roygbip';

/// The best score every screenshot starts from.
const _best = 1530;

final _shotKey = GlobalKey();

final _boardFinder = find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter is BoardPainter,
);

BoardPainter _painter(WidgetTester tester) =>
    tester.widget<CustomPaint>(_boardFinder).painter! as BoardPainter;

/// A saved game. [rows] are 8 strings of 8 characters: `.` is empty and a
/// letter of [_letters] is a block of that colour. [tray] is a list of
/// (shape picture, colour index).
String _game(
  List<String> rows,
  List<(String, int)> tray, {
  required int score,
  int combo = 0,
}) {
  assert(rows.length == kBoardSize && rows.every((r) => r.length == kBoardSize));
  return jsonEncode({
    'cells': [
      for (final row in rows)
        for (final ch in row.split(''))
          if (ch == '.') Board.empty else _letters.indexOf(ch),
    ],
    'tray': [
      for (final (picture, color) in tray) [shape(picture).index, color],
    ],
    'score': score,
    'bestBeforeRun': _best,
    'combo': combo,
    'movesSinceClear': 0,
  });
}

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? 'C:/flutter';
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<ByteData> read(String name) async =>
      ByteData.sublistView(await File('$dir/$name').readAsBytes());

  final roboto = FontLoader('Roboto');
  for (final name in [
    'roboto-thin.ttf',
    'roboto-light.ttf',
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
    'roboto-black.ttf',
  ]) {
    roboto.addFont(read(name));
  }
  await roboto.load();
  await (FontLoader('MaterialIcons')
        ..addFont(read('materialicons-regular.otf')))
      .load();
}

/// The game's theme, with Roboto named on the two button styles.
///
/// Those styles name no font family, so on a phone they use the system font,
/// which on Android is Roboto. `flutter test` instead forces every unnamed
/// family to the blocky "Ahem" test font, so the labels would be black bars.
ThemeData _theme() {
  final base = rakkebhaTheme();
  ButtonStyle roboto(ButtonStyle style) => style.copyWith(
    textStyle: WidgetStatePropertyAll(
      style.textStyle!.resolve({})!.copyWith(fontFamily: 'Roboto'),
    ),
  );
  return base.copyWith(
    filledButtonTheme: FilledButtonThemeData(
      style: roboto(base.filledButtonTheme.style!),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: roboto(base.outlinedButtonTheme.style!),
    ),
  );
}

Future<void> _launch(
  WidgetTester tester, {
  String? game,
  List<String> pieces = const ['X', 'X', 'X'],
}) async {
  tester.view
    ..physicalSize = const Size(_width * 1.0, _height * 1.0)
    ..devicePixelRatio = _pixelRatio;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({
    'best': _best,
    'game': ?game,
  });
  final storage = await Storage.open();
  await tester.pumpWidget(
    RepaintBoundary(
      key: _shotKey,
      child: MaterialApp(
        title: 'Rakkebha',
        debugShowCheckedModeBanner: false,
        theme: _theme(),
        home: HomeScreen(
          storage: storage,
          feedback: GameFeedback(storage, audio: false),
          dealer: FixedDealer(pieces),
        ),
      ),
    ),
  );
}

/// The home screen animates forever, so settle by waiting a fixed time.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _shoot(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_shotKey),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _pixelRatio);
    expect((image.width, image.height), (_width, _height));
    final rgba = (await image.toByteData())!.buffer.asUint8List();
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(encodePng(_width, _height, rgba, alpha: false));
    image.dispose();
  });
}

/// Where the finger must be for the piece in the tray to land with its top
/// left corner on ([row], [col]); the game lifts the piece above the finger.
Offset _finger(
  WidgetTester tester,
  int row,
  int col, {
  int width = 1,
  int height = 1,
}) {
  final board = tester.getRect(_boardFinder);
  final cell = board.width / kBoardSize;
  return board.topLeft +
      Offset((col + width / 2) * cell, (row + height + 1.2) * cell);
}

Future<TestGesture> _lift(WidgetTester tester, int slot) =>
    tester.startGesture(tester.getCenter(find.byKey(Key('slot$slot'))));

void main() {
  setUpAll(_loadFonts);

  testWidgets('01 home', (tester) async {
    await _launch(tester);
    await _settle(tester);
    expect(find.text('Play'), findsOneWidget);
    await _shoot(tester, '01-home');
  });

  testWidgets('02 gameplay', (tester) async {
    await _launch(
      tester,
      game: _game(
        [
          '........',
          '........',
          '..yy....',
          '..yyoo..',
          'rr..oogg',
          'rrbb.ggi',
          'ppbbi.ii',
          'pp.biiii',
        ],
        [('XXX/.X.', 5), ('XX/XX', 3), ('XXXX', 0)],
        score: 468,
        combo: 1,
      ),
    );
    await tester.tap(find.text('Continue'));
    await _settle(tester);
    await _shoot(tester, '02-gameplay');
  });

  testWidgets('03 drag and 04 clear', (tester) async {
    await _launch(
      tester,
      game: _game(
        [
          '........',
          '........',
          '........',
          '..ii....',
          '.oii....',
          '..ooyggp',
          '..bbiggi',
          'ppp.yyoo',
        ],
        [('XX/XX', 3), ('XXX/X..', 1), ('X', 6)],
        score: 212,
        combo: 2,
      ),
    );
    await tester.tap(find.text('Continue'));
    await _settle(tester);

    // The square is held over the gap: rows 5 and 6 are about to clear.
    final gesture = await _lift(tester, 0);
    await gesture.moveTo(_finger(tester, 5, 0, width: 2, height: 2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(_painter(tester).preview?.lines.rows, [5, 6]);
    await _shoot(tester, '03-drag');

    // Let go: praise, combo and the burst of blocks.
    await gesture.up();
    // The first frame only starts the animations; then let them run a while.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Great!'), findsOneWidget);
    await _shoot(tester, '04-clear');
  });

  testWidgets('05 game over', (tester) async {
    // Two isolated holes in every row and column: the one dot placed below
    // completes nothing, and no three-in-a-row gap is left for the others.
    const holes = {
      (0, 1), (0, 5), (1, 3), (1, 6), (2, 0), (2, 4), (3, 2), (3, 7), //
      (4, 1), (4, 5), (5, 3), (5, 6), (6, 0), (6, 4), (7, 2), (7, 7),
    };
    final rows = [
      for (var r = 0; r < kBoardSize; r++)
        [
          for (var c = 0; c < kBoardSize; c++)
            holes.contains((r, c)) ? '.' : _letters[(r * 2 + c * 3) % 7],
        ].join(),
    ];
    await _launch(
      tester,
      game: _game(
        rows,
        [('X', 2), ('XXX', 4), ('XXX', 0)],
        score: 1612,
        combo: 0,
      ),
    );
    await tester.tap(find.text('Continue'));
    await _settle(tester);

    final gesture = await _lift(tester, 0);
    await gesture.moveTo(_finger(tester, 3, 2));
    await tester.pump();
    await gesture.up();
    await _settle(tester);
    expect(find.text('No more moves'), findsOneWidget);
    expect(find.text('NEW BEST!'), findsOneWidget);
    await _shoot(tester, '05-game-over');
  });
}
