import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../app_info.dart';
import '../game/scoring.dart';
import '../services/store_links.dart';
import 'theme.dart';

/// Version, how to play, author and contact address.
class AboutGameDialog extends StatefulWidget {
  const AboutGameDialog({super.key, required this.links});

  final StoreLinks links;

  @override
  State<AboutGameDialog> createState() => _AboutGameDialogState();
}

class _AboutGameDialogState extends State<AboutGameDialog> {
  final Future<PackageInfo> _info = PackageInfo.fromPlatform();

  /// Set when there is no mail app, so the address was copied instead.
  bool _copied = false;

  Future<void> _writeEmail() async {
    if (await widget.links.email()) return;
    await Clipboard.setData(const ClipboardData(text: AppInfo.email));
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Palette.panel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                AppInfo.name,
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900),
              ),
              FutureBuilder(
                future: _info,
                builder: (context, snapshot) => Text(
                  snapshot.hasData ? 'Version ${snapshot.data!.version}' : '',
                  style: const TextStyle(color: Palette.textDim),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Drag the blocks onto the board. Fill a row or a column to '
                'clear it. Clear several at once, or keep clearing, to score '
                'more. Empty the whole board for '
                '${Scoring.allClear} bonus points. The game ends when no '
                'piece fits.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, height: 1.4),
              ),
              const SizedBox(height: 20),
              const Text(
                'Made by ${AppInfo.developer}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Palette.accent,
                ),
              ),
              const SizedBox(height: 4),
              // Shrinks rather than breaking the address over two lines.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: TextButton.icon(
                  onPressed: _writeEmail,
                  style: TextButton.styleFrom(foregroundColor: Palette.text),
                  icon: const Icon(Icons.mail_rounded, size: 18),
                  label: const Text(AppInfo.email),
                ),
              ),
              if (_copied)
                const Text(
                  'Address copied',
                  style: TextStyle(color: Palette.textDim),
                ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
