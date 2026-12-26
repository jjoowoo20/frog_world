// 앱 아이콘을 게임과 같은 도트로 그려 각 플랫폼 파일에 덮어쓴다.
//   flutter test tool/make_icons.dart
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frog_world/art/dots.dart';
import 'package:frog_world/art/frog_actor.dart';
import 'package:frog_world/art/scenery.dart';
import 'package:frog_world/game/frog_catalog.dart';

/// 가로 [cells]칸짜리 그림을 [size]픽셀로. 적응형 앞그림은 배경을 비운다.
Future<Uint8List> _icon(int size, int cells, {bool backdrop = true}) async {
  final r = ui.PictureRecorder();
  final c = Canvas(r)..scale(size / cells);
  if (backdrop) {
    box(c, 0, 0, cells, cells, 0x8FD0D2);
    for (final (x, y, w) in const [(3, 7, 7), (29, 5, 6), (31, 13, 5), (2, 33, 6)]) {
      box(c, x, y, w, 1, 0xC3EAE4);
    }
  }
  final mid = cells ~/ 2;
  paintPad(c, mid, mid + 9, 18, 6);
  c.translate(mid.toDouble(), mid + 11);
  paintFrog(c, FrogId.tree, 0.95);
  final image = await r.endRecording().toImage(size, size);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

int _widthOf(File png) =>
    ByteData.sublistView(png.readAsBytesSync(), 16, 20).getUint32(0);

void main() {
  testWidgets('icons', (tester) async {
    await tester.runAsync(() async {
      final files = [
        for (final dir in const [
          'android/app/src/main/res',
          'ios/Runner/Assets.xcassets/AppIcon.appiconset',
          'web',
        ])
          ...Directory(dir).listSync(recursive: true).whereType<File>().where(
              (f) =>
                  f.path.endsWith('.png') &&
                  !f.path.contains('ic_launcher_foreground')),
      ];
      for (final f in files) {
        final maskable = f.path.contains('maskable');
        f.writeAsBytesSync(await _icon(_widthOf(f), maskable ? 50 : 40));
      }

      // 안드로이드 8 이상의 적응형 아이콘
      const res = 'android/app/src/main/res';
      File('$res/drawable-xxxhdpi/ic_launcher_foreground.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(await _icon(432, 54, backdrop: false));
      File('$res/mipmap-anydpi-v26/ic_launcher.xml')
        ..createSync(recursive: true)
        ..writeAsStringSync('<?xml version="1.0" encoding="utf-8"?>\n'
            '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '    <background android:drawable="@color/ic_launcher_background" />\n'
            '    <foreground android:drawable="@drawable/ic_launcher_foreground" />\n'
            '</adaptive-icon>\n');
      File('$res/values/ic_launcher_background.xml').writeAsStringSync(
          '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
          '    <color name="ic_launcher_background">#8FD0D2</color>\n</resources>\n');

      // 윈도우 .ico: 256픽셀 PNG 한 장을 담는다.
      final png = await _icon(256, 40);
      final head = ByteData(22)
        ..setUint16(2, 1, Endian.little)
        ..setUint16(4, 1, Endian.little)
        ..setUint16(10, 1, Endian.little)
        ..setUint16(12, 32, Endian.little)
        ..setUint32(14, png.length, Endian.little)
        ..setUint32(18, 22, Endian.little);
      File('windows/runner/resources/app_icon.ico')
          .writeAsBytesSync([...head.buffer.asUint8List(), ...png]);
      File('build/preview/icon.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(await _icon(512, 40));
    });
  });
}
