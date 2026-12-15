import 'package:flutter/material.dart';

/// Rakkebha's palette: a deep teal night with warm, saturated blocks.
class Palette {
  const Palette._();

  static const backgroundTop = Color(0xFF12515C);
  static const backgroundBottom = Color(0xFF0A2230);
  static const board = Color(0xFF081C27);
  static const cell = Color(0xFF0E2B38);
  static const panel = Color(0xFF13404C);
  static const accent = Color(0xFFFFC145);
  static const accentDark = Color(0xFFB57A12);
  static const text = Color(0xFFF4FBFB);
  static const textDim = Color(0xFF8FBFC4);

  /// One per colour index of the game (see `kColorCount`).
  static const blocks = [
    Color(0xFFFF5D5D), // coral
    Color(0xFFFF9838), // tangerine
    Color(0xFFFFD23F), // saffron
    Color(0xFF53D86A), // mint
    Color(0xFF32C5E8), // sky
    Color(0xFF6C7BFF), // indigo
    Color(0xFFD66BFF), // orchid
  ];
}

ThemeData rakkebhaTheme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: Palette.accent,
    brightness: Brightness.dark,
  ),
  scaffoldBackgroundColor: Palette.backgroundBottom,
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: Palette.accent,
      foregroundColor: Palette.board,
      minimumSize: const Size(220, 56),
      textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: Palette.text,
      side: const BorderSide(color: Palette.textDim, width: 1.5),
      minimumSize: const Size(220, 52),
      textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  ),
);

class Background extends StatelessWidget {
  const Background({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Palette.backgroundTop, Palette.backgroundBottom],
      ),
    ),
    child: child,
  );
}
