import 'package:flutter/material.dart';

import 'game/dealer.dart';
import 'services/feedback.dart';
import 'services/storage.dart';
import 'services/store_links.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';

class RakkebhaApp extends StatelessWidget {
  const RakkebhaApp({
    super.key,
    required this.storage,
    required this.feedback,
    this.dealer,
    this.links = const StoreLinks(),
  });

  final Storage storage;
  final GameFeedback feedback;

  /// Lets tests choose the pieces.
  final Dealer? dealer;

  /// Lets tests watch which links are opened.
  final StoreLinks links;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Rakkebha',
    debugShowCheckedModeBanner: false,
    theme: rakkebhaTheme(),
    home: HomeScreen(
      storage: storage,
      feedback: feedback,
      dealer: dealer,
      links: links,
    ),
  );
}
