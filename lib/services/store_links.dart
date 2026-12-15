import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_info.dart';

/// The links that leave the game: its store page, the developer's other apps
/// and an email to the developer.
///
/// On Android the Play Store app is tried first, then the Play website.
class StoreLinks {
  const StoreLinks({this.open = _openOutside});

  /// Opens a link outside the game; false if nothing could handle it.
  final Future<bool> Function(Uri uri) open;

  static bool get _isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get canRate => !_isIOS || AppInfo.appStoreId.isNotEmpty;

  bool get canShowMoreApps => !_isIOS || AppInfo.appStoreDeveloperId.isNotEmpty;

  /// Opens the page where the player can rate the game.
  Future<bool> rate() {
    if (_isIOS) {
      return _openFirst([
        Uri.https('apps.apple.com', '/app/id${AppInfo.appStoreId}', {
          'action': 'write-review',
        }),
      ]);
    }
    return _openFirst([
      if (_isAndroid)
        Uri.parse('market://details?id=${AppInfo.androidPackage}'),
      Uri.https('play.google.com', '/store/apps/details', {
        'id': AppInfo.androidPackage,
      }),
    ]);
  }

  /// Opens the developer's list of apps.
  Future<bool> moreApps() {
    if (_isIOS) {
      return _openFirst([
        Uri.https(
          'apps.apple.com',
          '/developer/id${AppInfo.appStoreDeveloperId}',
        ),
      ]);
    }
    const publisher = 'pub:${AppInfo.developer}';
    return _openFirst([
      if (_isAndroid)
        Uri.parse(
          'market://search?q=pub:'
          '${Uri.encodeComponent(AppInfo.developer)}',
        ),
      Uri.https('play.google.com', '/store/search', {
        'q': publisher,
        'c': 'apps',
      }),
    ]);
  }

  /// Starts an email to the developer.
  Future<bool> email() => _openFirst([
    Uri(
      scheme: 'mailto',
      path: AppInfo.email,
      query: 'subject=${Uri.encodeComponent(AppInfo.name)}',
    ),
  ]);

  Future<bool> _openFirst(List<Uri> uris) async {
    for (final uri in uris) {
      try {
        if (await open(uri)) return true;
      } on Object {
        // No app for this kind of link: try the next one.
      }
    }
    return false;
  }

  static Future<bool> _openOutside(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);
}
