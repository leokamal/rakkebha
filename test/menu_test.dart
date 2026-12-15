import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:rakkebha/app.dart';
import 'package:rakkebha/app_info.dart';
import 'package:rakkebha/services/feedback.dart';
import 'package:rakkebha/services/storage.dart';
import 'package:rakkebha/services/store_links.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Shows the home screen; every link it opens is added to [opened] and
/// succeeds only if [handles] says so.
Future<void> _launch(
  WidgetTester tester,
  List<Uri> opened, {
  bool Function(Uri)? handles,
}) async {
  tester.view
    ..physicalSize = const Size(1080, 2340)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({});
  final storage = await Storage.open();
  await tester.pumpWidget(
    RakkebhaApp(
      storage: storage,
      feedback: GameFeedback(storage, audio: false),
      links: StoreLinks(
        open: (uri) async {
          opened.add(uri);
          return handles?.call(uri) ?? true;
        },
      ),
    ),
  );
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('rate game opens the Play Store app', (tester) async {
    final opened = <Uri>[];
    await _launch(tester, opened);
    await _tap(tester, 'Rate game');
    expect(opened.map((u) => '$u'), [
      'market://details?id=com.dev.kamalelmagouri.rakkebha',
    ]);
  });

  testWidgets('without the Play Store app, the website opens', (tester) async {
    final opened = <Uri>[];
    await _launch(tester, opened, handles: (u) => u.scheme == 'https');
    await _tap(tester, 'Rate game');
    expect(
      '${opened.last}',
      'https://play.google.com/store/apps/details'
          '?id=com.dev.kamalelmagouri.rakkebha',
    );
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('more apps searches for the developer', (tester) async {
    final opened = <Uri>[];
    await _launch(tester, opened);
    await _tap(tester, 'More apps');
    final name = Uri.encodeComponent(AppInfo.developer);
    expect('${opened.single}', 'market://search?q=pub:$name');
  });

  testWidgets('says so when no link can be opened', (tester) async {
    final opened = <Uri>[];
    await _launch(tester, opened, handles: (_) => false);
    await _tap(tester, 'More apps');
    expect(opened, hasLength(2));
    expect(find.text('Could not open the store.'), findsOneWidget);
  });

  testWidgets('about shows the version and the author, and emails them', (
    tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'Rakkebha',
      packageName: 'com.dev.kamalelmagouri.rakkebha',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    final opened = <Uri>[];
    await _launch(tester, opened);
    await _tap(tester, 'About');
    expect(find.text('Version 1.0.0'), findsOneWidget);
    expect(find.text('Made by ${AppInfo.developer}'), findsOneWidget);

    await _tap(tester, AppInfo.email);
    expect('${opened.single}', 'mailto:${AppInfo.email}?subject=Rakkebha');
    expect(find.text('Address copied'), findsNothing);
  });

  testWidgets('without a mail app, the address is copied', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await _launch(tester, [], handles: (_) => false);
    await _tap(tester, 'About');
    await _tap(tester, AppInfo.email);
    expect(copied, AppInfo.email);
    expect(find.text('Address copied'), findsOneWidget);
  });
}
