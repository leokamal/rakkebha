import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import 'storage.dart';

/// Sound effects shipped in `assets/sounds`.
enum Sfx { pickup, place, clear1, clear2, clear3, clear4, allClear, gameOver }

/// Plays sounds and vibrations, honouring the player's settings. A device that
/// cannot play audio stays silent; it never breaks the game.
class GameFeedback {
  GameFeedback(this.storage, {this.audio = true});

  final Storage storage;

  /// False in tests, where there is no audio plugin.
  final bool audio;

  final Map<Sfx, Future<AudioPlayer?>> _players = {};

  /// Loads every sound so the first play is not delayed.
  Future<void> preload() async {
    if (!audio) return;
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
            .build(),
      );
    } on Object {
      // Keep the platform default.
    }
    await Future.wait(Sfx.values.map(_player));
  }

  void play(Sfx sfx) {
    if (!audio || !storage.sound) return;
    unawaited(_play(sfx));
  }

  void tap() {
    if (storage.haptics) unawaited(HapticFeedback.selectionClick());
  }

  void bump() {
    if (storage.haptics) unawaited(HapticFeedback.lightImpact());
  }

  void thud() {
    if (storage.haptics) unawaited(HapticFeedback.heavyImpact());
  }

  Future<void> _play(Sfx sfx) async {
    final player = await _player(sfx);
    if (player == null) return;
    try {
      await player.stop();
      await player.resume();
    } on Object {
      // A missed sound is not worth reporting to the player.
    }
  }

  Future<AudioPlayer?> _player(Sfx sfx) => _players[sfx] ??= _load(sfx);

  Future<AudioPlayer?> _load(Sfx sfx) async {
    try {
      final player = AudioPlayer();
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource('sounds/${sfx.name}.wav'));
      return player;
    } on Object {
      return null;
    }
  }
}
