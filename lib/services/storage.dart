import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Everything kept between launches.
class Storage {
  Storage(this._prefs);

  static Future<Storage> open() async =>
      Storage(await SharedPreferences.getInstance());

  static const _bestKey = 'best';
  static const _gameKey = 'game';
  static const _soundKey = 'sound';
  static const _hapticsKey = 'haptics';

  final SharedPreferences _prefs;

  int get best => _prefs.getInt(_bestKey) ?? 0;
  set best(int value) => _prefs.setInt(_bestKey, value);

  bool get sound => _prefs.getBool(_soundKey) ?? true;
  set sound(bool value) => _prefs.setBool(_soundKey, value);

  bool get haptics => _prefs.getBool(_hapticsKey) ?? true;
  set haptics(bool value) => _prefs.setBool(_hapticsKey, value);

  /// The game in progress, or null.
  Object? get savedGame {
    final text = _prefs.getString(_gameKey);
    if (text == null) return null;
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }

  set savedGame(Object? game) {
    if (game == null) {
      _prefs.remove(_gameKey);
    } else {
      _prefs.setString(_gameKey, jsonEncode(game));
    }
  }
}
