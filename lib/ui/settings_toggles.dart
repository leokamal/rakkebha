import 'package:flutter/material.dart';

import '../services/storage.dart';
import 'theme.dart';

/// Sound and vibration switches.
class SettingsToggles extends StatefulWidget {
  const SettingsToggles({super.key, required this.storage});

  final Storage storage;

  @override
  State<SettingsToggles> createState() => _SettingsTogglesState();
}

class _SettingsTogglesState extends State<SettingsToggles> {
  @override
  Widget build(BuildContext context) {
    final storage = widget.storage;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        _toggle(
          label: 'Sound',
          on: storage.sound,
          icon: storage.sound
              ? Icons.volume_up_rounded
              : Icons.volume_off_rounded,
          onPressed: () => storage.sound = !storage.sound,
        ),
        const SizedBox(width: 16),
        _toggle(
          label: 'Vibration',
          on: storage.haptics,
          icon: storage.haptics
              ? Icons.vibration_rounded
              : Icons.phone_android_rounded,
          onPressed: () => storage.haptics = !storage.haptics,
        ),
      ],
    );
  }

  Widget _toggle({
    required String label,
    required bool on,
    required IconData icon,
    required VoidCallback onPressed,
  }) => IconButton.filled(
    tooltip: '$label ${on ? 'on' : 'off'}',
    onPressed: () => setState(onPressed),
    iconSize: 26,
    style: IconButton.styleFrom(
      backgroundColor: Palette.panel,
      foregroundColor: on ? Palette.accent : Palette.textDim,
    ),
    icon: Icon(icon),
  );
}
