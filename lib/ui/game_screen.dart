import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../game/board.dart';
import '../game/dealer.dart';
import '../game/game_controller.dart';
import '../services/feedback.dart';
import '../services/storage.dart';
import 'effects.dart';
import 'painting.dart';
import 'settings_toggles.dart';
import 'theme.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.storage,
    required this.feedback,
    this.resume = false,
    this.dealer,
  });

  final Storage storage;
  final GameFeedback feedback;

  /// Continue the saved game instead of starting a new one.
  final bool resume;

  final Dealer? dealer;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

/// A piece picked up from the tray. Positions are relative to the screen stack.
class _Drag {
  _Drag(this.slot, this.pointer, this.finger, this.home);

  final int slot;
  final int pointer;

  /// Centre of the tray slot, where an unplaced piece flies back to.
  final Offset home;

  Offset finger;
  Preview? preview;
  bool returning = false;
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  final _stackKey = GlobalKey();
  final _boardKey = GlobalKey();
  final _slotKeys = List.generate(Dealer.traySize, (_) => GlobalKey());

  late final GameController _game;
  late final _flyBack = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );

  final _effects = <Key, Widget>{};
  _Drag? _drag;
  Timer? _gameOverTimer;
  bool _showGameOver = false;

  /// Side of one board cell, set during layout.
  double _cell = 0;

  @override
  void initState() {
    super.initState();
    _game = GameController(dealer: widget.dealer, best: widget.storage.best);
    if (widget.resume) _game.restore(widget.storage.savedGame);
    _save();
  }

  @override
  void dispose() {
    _gameOverTimer?.cancel();
    _flyBack.dispose();
    _game.dispose();
    super.dispose();
  }

  void _save() {
    widget.storage
      ..best = _game.best
      ..savedGame = _game.isOver ? null : _game.toJson();
  }

  // Dragging.

  Offset _toStack(Offset global) =>
      (_stackKey.currentContext!.findRenderObject()! as RenderBox)
          .globalToLocal(global);

  Rect _rectInStack(GlobalKey key) {
    final box = key.currentContext!.findRenderObject()! as RenderBox;
    return _toStack(box.localToGlobal(Offset.zero)) & box.size;
  }

  /// Where the dragged piece is drawn: above the finger so it stays visible.
  Rect _dragRect(_Drag drag) {
    final shape = _game.tray[drag.slot]!.shape;
    final width = shape.width * _cell;
    final height = shape.height * _cell;
    return Rect.fromLTWH(
      drag.finger.dx - width / 2,
      drag.finger.dy - height - _cell * 1.2,
      width,
      height,
    );
  }

  void _startDrag(int slot, PointerDownEvent event) {
    if (_drag != null || _game.isOver || _game.tray[slot] == null) return;
    widget.feedback
      ..tap()
      ..play(Sfx.pickup);
    setState(() {
      _drag = _Drag(
        slot,
        event.pointer,
        _toStack(event.position),
        _rectInStack(_slotKeys[slot]).center,
      );
    });
  }

  void _moveDrag(PointerMoveEvent event) {
    final drag = _drag;
    if (drag == null || drag.returning || drag.pointer != event.pointer) return;
    setState(() {
      drag.finger = _toStack(event.position);
      drag.preview = _previewFor(drag);
    });
  }

  Preview? _previewFor(_Drag drag) {
    final offset = _dragRect(drag).topLeft - _rectInStack(_boardKey).topLeft;
    final row = (offset.dy / _cell).round();
    final col = (offset.dx / _cell).round();
    if (!_game.canPlace(drag.slot, row, col)) return null;
    final piece = _game.tray[drag.slot]!;
    return Preview(
      piece.shape,
      piece.color,
      row,
      col,
      _game.board.linesCompletedBy(piece.shape, row, col),
    );
  }

  void _endDrag(int pointer, {bool cancelled = false}) {
    final drag = _drag;
    if (drag == null || drag.returning || drag.pointer != pointer) return;
    final preview = drag.preview;

    if (!cancelled && preview != null) {
      final move = _game.place(drag.slot, preview.row, preview.col);
      if (move != null) {
        setState(() => _drag = null);
        _celebrate(move);
        _save();
        return;
      }
    }

    setState(() {
      drag.preview = null;
      drag.returning = true;
    });
    _flyBack.forward(from: 0).whenComplete(() {
      if (mounted) setState(() => _drag = null);
    });
  }

  // Reactions to a move.

  void _celebrate(Move move) {
    final feedback = widget.feedback;
    final board = _rectInStack(_boardKey);
    final shape = move.piece.shape;
    final origin = Offset(
      move.col + shape.width / 2,
      move.row + shape.height / 2,
    );
    final dropped = board.topLeft + origin * _cell;

    if (move.lines.isEmpty) {
      feedback
        ..play(Sfx.place)
        ..bump();
    } else {
      final level = min(move.combo + move.lines.count - 1, 4);
      feedback
        ..play(
          move.allClear
              ? Sfx.allClear
              : Sfx.values[Sfx.clear1.index + level - 1],
        )
        ..thud();

      _addEffect(const Duration(milliseconds: 700), (t) {
        return Positioned.fromRect(
          rect: board,
          child: CustomPaint(painter: ClearPainter(move.cleared, origin, t)),
        );
      });

      final praise = move.allClear
          ? 'All clear!'
          : switch (move.lines.count) {
              1 => 'Nice!',
              2 => 'Great!',
              3 => 'Excellent!',
              _ => 'Unbelievable!',
            };
      _addEffect(const Duration(milliseconds: 1200), (t) {
        return Positioned(
          left: board.left,
          width: board.width,
          top: board.center.dy - _cell,
          child: Column(
            children: [
              FloatingLabel(
                t: t,
                text: praise,
                fontSize: _cell * 0.95,
                color: Palette.accent,
              ),
              if (move.combo > 1)
                FloatingLabel(
                  t: t,
                  text: 'Combo x${move.combo}',
                  fontSize: _cell * 0.7,
                ),
            ],
          ),
        );
      });

      _addEffect(const Duration(milliseconds: 900), (t) {
        return Positioned(
          left: dropped.dx - _cell * 2,
          width: _cell * 4,
          top: dropped.dy - _cell * 2,
          child: FloatingLabel(
            t: t,
            text: '+${move.points}',
            fontSize: _cell * 0.65,
          ),
        );
      });
    }

    if (move.gameOver) {
      _gameOverTimer = Timer(const Duration(milliseconds: 1300), () {
        feedback.play(Sfx.gameOver);
        setState(() => _showGameOver = true);
      });
    }
  }

  void _addEffect(Duration duration, Widget Function(double t) build) {
    final key = UniqueKey();
    setState(() {
      _effects[key] = OneShot(
        key: key,
        duration: duration,
        onDone: () => setState(() => _effects.remove(key)),
        builder: (context, t) => Stack(children: [build(t)]),
      );
    });
  }

  void _restart() {
    _gameOverTimer?.cancel();
    setState(() {
      _showGameOver = false;
      _effects.clear();
      _drag = null;
      _game.newGame();
    });
    _save();
  }

  Future<void> _pause() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Palette.panel,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 14,
            children: [
              const Text(
                'Paused',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
              ),
              SettingsToggles(storage: widget.storage),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Resume'),
              ),
              OutlinedButton(
                onPressed: () => Navigator.pop(context, 'restart'),
                child: const Text('Restart'),
              ),
              OutlinedButton(
                onPressed: () => Navigator.pop(context, 'home'),
                child: const Text('Home'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'restart') _restart();
    if (choice == 'home') Navigator.pop(context);
  }

  // Layout.

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Background(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              const headerHeight = 150.0;
              final boardSide = max(
                160.0,
                [
                  constraints.maxWidth - 24,
                  (constraints.maxHeight - headerHeight - 24) / 1.4,
                  520.0,
                ].reduce(min),
              );
              const frame = 6.0;
              _cell = (boardSide - frame * 2) / kBoardSize;

              return Stack(
                key: _stackKey,
                children: [
                  Column(
                    children: [
                      SizedBox(height: headerHeight, child: _header()),
                      Container(
                        padding: const EdgeInsets.all(frame),
                        decoration: BoxDecoration(
                          color: Palette.board,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [
                            BoxShadow(color: Colors.black45, blurRadius: 18),
                          ],
                        ),
                        child: RepaintBoundary(
                          child: CustomPaint(
                            key: _boardKey,
                            size: Size.square(_cell * kBoardSize),
                            painter: BoardPainter(
                              _game.board.cells,
                              _drag?.preview,
                            ),
                          ),
                        ),
                      ),
                      Expanded(child: _tray(boardSide)),
                    ],
                  ),
                  if (_drag != null) _draggedPiece(_drag!),
                  for (final effect in _effects.entries)
                    Positioned.fill(
                      key: effect.key,
                      child: IgnorePointer(child: effect.value),
                    ),
                  if (_showGameOver) _gameOver(),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Pause',
                onPressed: _pause,
                icon: const Icon(Icons.pause_rounded, size: 30),
              ),
              const Spacer(),
              const Icon(Icons.emoji_events_rounded, color: Palette.accent),
              const SizedBox(width: 6),
              Text(
                '${_game.best}',
                key: const Key('best'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Palette.accent,
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(end: _game.score.toDouble()),
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
            builder: (context, value, _) => Text(
              '${value.round()}',
              key: const Key('score'),
              style: const TextStyle(
                fontSize: 52,
                height: 1.1,
                fontWeight: FontWeight.w900,
                color: Palette.text,
              ),
            ),
          ),
          Text(
            _game.combo > 1 ? 'Combo x${_game.combo}' : '',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Palette.accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tray(double width) {
    return Center(
      child: SizedBox(
        width: width,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final slotWidth = constraints.maxWidth / Dealer.traySize;
            final height = min(constraints.maxHeight, slotWidth * 1.4);
            // Small enough for the longest piece (5 cells) to fit its slot.
            final cell = [
              _cell * 0.55,
              slotWidth * 0.92 / 5,
              height / 5.2,
            ].reduce(min);
            return Row(
              children: [
                for (var slot = 0; slot < Dealer.traySize; slot++)
                  _slot(slot, Size(slotWidth, height), cell),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _slot(int slot, Size size, double cell) {
    final piece = _game.tray[slot];
    final hidden = piece == null || _drag?.slot == slot;
    return Listener(
      key: Key('slot$slot'),
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) => _startDrag(slot, event),
      onPointerMove: _moveDrag,
      onPointerUp: (event) => _endDrag(event.pointer),
      onPointerCancel: (event) => _endDrag(event.pointer, cancelled: true),
      child: SizedBox.fromSize(
        key: _slotKeys[slot],
        size: size,
        child: hidden
            ? null
            : Center(
                // A piece with nowhere to go is faded out.
                child: Opacity(
                  opacity: _game.board.fitsAnywhere(piece.shape) ? 1 : 0.3,
                  child: CustomPaint(
                    size: Size(
                      piece.shape.width * cell,
                      piece.shape.height * cell,
                    ),
                    painter: ShapePainter(
                      piece.shape,
                      Palette.blocks[piece.color],
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _draggedPiece(_Drag drag) {
    final piece = _game.tray[drag.slot]!;
    return AnimatedBuilder(
      animation: _flyBack,
      builder: (context, child) {
        var rect = _dragRect(drag);
        if (drag.returning) {
          final t = Curves.easeOut.transform(_flyBack.value);
          rect = Rect.lerp(
            rect,
            Rect.fromCenter(
              center: drag.home,
              width: rect.width * 0.55,
              height: rect.height * 0.55,
            ),
            t,
          )!;
        }
        return Positioned.fromRect(rect: rect, child: child!);
      },
      child: IgnorePointer(
        child: CustomPaint(
          painter: ShapePainter(piece.shape, Palette.blocks[piece.color]),
        ),
      ),
    );
  }

  Widget _gameOver() {
    return Positioned.fill(
      child: ColoredBox(
        color: const Color(0xD9061219),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'No more moves',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 24),
              if (_game.isNewBest)
                const Text(
                  'NEW BEST!',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                    color: Palette.accent,
                  ),
                ),
              Text(
                '${_game.score}',
                style: const TextStyle(
                  fontSize: 72,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                'Best ${_game.best}',
                style: const TextStyle(fontSize: 18, color: Palette.textDim),
              ),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: _restart,
                child: const Text('Play again'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
