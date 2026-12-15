import 'package:rakkebha/game/board.dart';
import 'package:rakkebha/game/dealer.dart';
import 'package:rakkebha/game/shapes.dart';

Shape shape(String picture) =>
    kShapes.firstWhere((s) => s.toString() == picture);

/// Always deals the same three shapes.
class FixedDealer extends Dealer {
  FixedDealer(this.pictures);

  final List<String> pictures;

  @override
  List<TrayPiece> deal(Board board) => [
    for (var i = 0; i < pictures.length; i++) TrayPiece(shape(pictures[i]), i),
  ];
}

/// A saved game with the given board, drawn with `X` and `.`.
Map<String, dynamic> savedGame(
  List<String> rows,
  List<String> tray, {
  int score = 10,
  int combo = 0,
}) => {
  'cells': [
    for (final row in rows)
      for (final cell in row.split('')) cell == 'X' ? 0 : Board.empty,
  ],
  'tray': [
    for (final picture in tray) [shape(picture).index, 1],
  ],
  'score': score,
  'bestBeforeRun': 0,
  'combo': combo,
  'movesSinceClear': 0,
};
