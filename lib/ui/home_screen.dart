import 'dart:math';

import 'package:flutter/material.dart';

import '../game/dealer.dart';
import '../services/feedback.dart';
import '../services/storage.dart';
import '../services/store_links.dart';
import 'about_game_dialog.dart';
import 'game_screen.dart';
import 'painting.dart';
import 'settings_toggles.dart';
import 'theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.storage,
    required this.feedback,
    this.dealer,
    this.links = const StoreLinks(),
  });

  final Storage storage;
  final GameFeedback feedback;
  final Dealer? dealer;
  final StoreLinks links;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<void> _play({required bool resume}) async {
    widget.feedback.tap();
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(
          storage: widget.storage,
          feedback: widget.feedback,
          resume: resume,
          dealer: widget.dealer,
        ),
      ),
    );
    // Best score and saved game have probably changed.
    if (mounted) setState(() {});
  }

  Future<void> _openStore(Future<bool> Function() link) async {
    widget.feedback.tap();
    final messenger = ScaffoldMessenger.of(context);
    if (await link()) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not open the store.')),
    );
  }

  void _about() {
    widget.feedback.tap();
    showDialog<void>(
      context: context,
      builder: (_) => AboutGameDialog(links: widget.links),
    );
  }

  Widget _menuButton(String label, IconData icon, VoidCallback onPressed) =>
      TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: Palette.text,
          minimumSize: const Size(96, 64),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            Icon(icon, size: 28, color: Palette.accent),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final canContinue = widget.storage.savedGame != null;
    return Scaffold(
      body: Background(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const _Logo(),
                  const SizedBox(height: 20),
                  const Text(
                    'Rakkebha',
                    style: TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.w900,
                      color: Palette.text,
                      shadows: [
                        Shadow(color: Palette.accentDark, offset: Offset(0, 4)),
                      ],
                    ),
                  ),
                  const Text(
                    'Fit the blocks. Clear the lines.',
                    style: TextStyle(fontSize: 16, color: Palette.textDim),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.emoji_events_rounded,
                        color: Palette.accent,
                        size: 30,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Best ${widget.storage.best}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Palette.accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 36),
                  if (canContinue) ...[
                    FilledButton(
                      onPressed: () => _play(resume: true),
                      child: const Text('Continue'),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton(
                      onPressed: () => _play(resume: false),
                      child: const Text('New game'),
                    ),
                  ] else
                    FilledButton(
                      onPressed: () => _play(resume: false),
                      child: const Text('Play'),
                    ),
                  const SizedBox(height: 36),
                  SettingsToggles(storage: widget.storage),
                  const SizedBox(height: 24),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    children: [
                      if (widget.links.canRate)
                        _menuButton(
                          'Rate game',
                          Icons.star_rounded,
                          () => _openStore(widget.links.rate),
                        ),
                      if (widget.links.canShowMoreApps)
                        _menuButton(
                          'More apps',
                          Icons.apps_rounded,
                          () => _openStore(widget.links.moreApps),
                        ),
                      _menuButton('About', Icons.info_rounded, _about),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A little cluster of blocks that bobs gently.
class _Logo extends StatefulWidget {
  const _Logo();

  @override
  State<_Logo> createState() => _LogoState();
}

class _LogoState extends State<_Logo> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: const Size(176, 132),
      painter: _LogoPainter(_controller),
    ),
  );
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  /// (column, row, colour) of each block.
  static const _blocks = [
    (0, 1, 4), (0, 2, 4), (1, 2, 4), //
    (1, 1, 2), (2, 1, 2), (2, 2, 2),
    (3, 2, 0), (3, 1, 0),
    (2, 0, 3), (3, 0, 3),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 4;
    for (final (col, row, color) in _blocks) {
      // Blocks of one colour move together, like a piece.
      final bob = sin((animation.value + color / 7) * 2 * pi) * 3;
      paintBlock(
        canvas,
        Rect.fromLTWH(col * cell, row * cell + bob, cell, cell),
        Palette.blocks[color],
      );
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => false;
}
