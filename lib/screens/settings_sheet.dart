import 'package:flutter/material.dart';

import '../game/settings.dart';
import 'pixel_panel.dart';

Future<void> showSettings(BuildContext context, Settings settings) =>
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: paperColor,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const PixelBorder(step: 4),
      builder: (_) => SafeArea(
        child: ListenableBuilder(
          listenable: settings,
          builder: (_, _) => Padding(
            padding: const EdgeInsets.fromLTRB(12, 18, 12, 18),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _row('소리', '개굴 소리와 밤 풀벌레', settings.sound,
                  (v) => settings.sound = v),
              _row('화면 켜 두기', '보고 있는 동안 화면이 꺼지지 않아요', settings.awake,
                  (v) => settings.awake = v),
            ]),
          ),
        ),
      ),
    );

Widget _row(
        String title, String note, bool value, ValueChanged<bool> onChanged) =>
    Material(
      type: MaterialType.transparency,
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        activeTrackColor: const Color(0xFF6BAA5C),
        title: Text(title,
            style: const TextStyle(
                color: inkColor, fontSize: 16, fontWeight: FontWeight.w800)),
        subtitle: Text(note,
            style: TextStyle(
                color: inkColor.withValues(alpha: .8), fontSize: 13)),
      ),
    );
