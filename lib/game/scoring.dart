/// All the numbers that decide the score, in one place.
class Scoring {
  const Scoring._();

  /// Points for each block put on the board.
  static const int perCell = 1;

  /// Bonus for emptying the whole board.
  static const int allClear = 300;

  /// A combo ends after this many moves in a row without clearing a line.
  static const int comboPatience = 3;

  /// Points for clearing [lines] lines at once while at combo [combo]
  /// (1 = first clear of a streak). Clearing several lines at once pays far
  /// more than clearing them one by one: 10, 30, 60, 100, ...
  static int lineBonus(int lines, int combo) =>
      10 * lines * (lines + 1) ~/ 2 * combo;
}
