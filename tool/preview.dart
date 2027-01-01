// 그림 미리보기. 브라우저 없이 장면을 PNG로 뽑는다.
//   flutter test tool/preview.dart   →  build/preview/*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frog_world/art/frog_actor.dart';
import 'package:frog_world/art/palette.dart';
import 'package:frog_world/art/pond_painter.dart';
import 'package:frog_world/art/scene.dart';
import 'package:frog_world/art/scenery.dart';
import 'package:frog_world/art/treasure_art.dart';
import 'package:frog_world/game/decor.dart';
import 'package:frog_world/game/economy.dart';
import 'package:frog_world/game/frog_catalog.dart';
import 'package:frog_world/game/incidents.dart';
import 'package:frog_world/game/meetings.dart';
import 'package:frog_world/game/weather.dart';

Future<void> _save(String name, Size size, void Function(Canvas) draw) async {
  final r = ui.PictureRecorder();
  draw(Canvas(r));
  final img =
      await r.endRecording().toImage(size.width.ceil(), size.height.ceil());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('build/preview/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

Future<void> _pond(String name, Size size, double hour, PondMoment m,
    {int page = 0, double slide = 0}) {
  final scene = Scene(size, 1);
  final back = PondBackdrop(scene, PondPalette.at(hour));
  m.openPages = scene.pages.length;
  m.camera = (page + slide) * scene.w;
  return _save(
      name,
      size,
      (c) => PondPainter(
              moment: m, backdrop: back, ratio: 1, repaint: ValueNotifier(0))
          .paint(c, size));
}

void main() {
  const phone = Size(780, 1688);
  PondMoment all(double t) => PondMoment()
    ..t = t
    ..residents = FrogId.values;

  testWidgets('preview', (tester) async {
    await tester.runAsync(() async {
      await _pond(
          'day',
          phone,
          12,
          all(21)
            ..approach = .6
            ..tally = const Tally(32, 80)
            ..bubbles.addAll({FrogId.tree: 18, FrogId.lotus: 15}));
      await _pond('sunset', phone, 18.4, all(8));
      await _pond('night', phone, 23, all(14));
      await _pond('wide', const Size(1600, 900), 12, all(5));
      await _pond(
          'guest',
          phone,
          7,
          PondMoment()
            ..t = 3
            ..approach = 1
            ..residents = [FrogId.tree]
            ..guest = FrogId.sleepy);
      await _pond('zone_night', phone, 23, all(9), page: 5);
      await _pond('seam', phone, 12, all(9), page: 4, slide: .5);
      for (var page = 1; page < 8; page++) {
        await _pond('page$page', phone, page.isEven ? 11 : 12, all(6 + page * 3),
            page: page);
      }
      // 소품: 위는 단골이 쓰는 모습, 아래는 그 소품에서 벌어지는 사건
      {
        const size = Size(390, 844);
        final s = Scene(size, 1);
        await _save('decor', const Size(1600, 1760), (c) {
          for (var k = 0; k < 8; k++) {
            final d = decorCatalog[k];
            final story = incidents.firstWhere((i) => i.decor == d.id);
            for (final live in [false, true]) {
              final page = s.firstPageOf(specOf(d.regular).rarity);
              s
                ..furnish(const {}, (_) => true)
                ..furnish({d.id: s.toSpot(s.freeSpotOn(page)!)}, (_) => true);
              final back = PondBackdrop(s, PondPalette.at(k == 6 ? 22 : 12));
              final m = all(k == 2 ? 22.5 : 13.0 + k)
                ..openPages = s.pages.length
                ..camera = page * s.w + 0.0;
              if (live) {
                m
                  ..begin(story, s)
                  ..incidentAge = const [9.5, 11, 8, 8, 6.8, 9, 6, 9.5][k] + 0.0;
              }
              c.save();
              c.translate(k % 4 * 400.0, k ~/ 4 * 880.0 + (live ? 440 : 0));
              c.clipRect(const Rect.fromLTWH(0, 0, 390, 430));
              c.translate(0, -360);
              PondPainter(
                      moment: m,
                      backdrop: back,
                      ratio: 1,
                      repaint: ValueNotifier(0))
                  .paint(c, size);
              c.restore();
            }
          }
        });
      }
      await _pond('rain', phone, 14, all(9)
        ..weather = Weather.rain
        ..flyBorn = 2
        ..flySeed = 3
        ..gains.add((const Offset(60, 120), 8.6, 12))
        ..tally = const Tally(80, 80)
        ..fed = (FrogId.tree, 8.2, true));
      await _pond('snow', phone, 20, all(9)..weather = Weather.snow);
      // 집어서 옮기기
      {
        const size = Size(390, 844);
        final s = Scene(size, 1);
        final back = PondBackdrop(s, PondPalette.at(12));
        PondMoment at(FrogId other, void Function(PondMoment m, int page) set) {
          final page = s.pageOf(other);
          final m = all(21)
            ..openPages = s.pages.length
            ..camera = page * s.w + 0.0;
          set(m, page);
          return m;
        }

        PondMoment drop(FrogId brought, FrogId other, Incident i, double age) =>
            at(other, (m, page) {
              final to = s.spotOf(other);
              m
                ..begin(i, s,
                    page: page,
                    brought: brought,
                    at: s.besideSpot(
                        to, to + const Offset(20, 4), page, brought))
                ..incidentAge = age;
            });
        final shots = [
          at(
              FrogId.pebble,
              (m, page) => m.held = (
                    id: FrogId.kid,
                    at: s.spotOf(FrogId.pebble) + const Offset(-6, -14),
                    near: FrogId.pebble
                  )),
          drop(FrogId.pebble, FrogId.kid, incidentOf(IncidentId.stoneSeat), 7),
          drop(FrogId.pond, FrogId.guitar, incidentOf(IncidentId.duet), 7),
          drop(FrogId.snowman, FrogId.tangerine,
              incidentOf(IncidentId.hotSpring), 9),
          at(
              FrogId.tree,
              (m, page) => m.held = (
                    id: FrogId.chubby,
                    at: s.spotOf(FrogId.tree) + const Offset(20, 40),
                    near: null
                  )),
          drop(FrogId.galaxy, FrogId.tree, chatOf(FrogId.galaxy, FrogId.tree), 3),
          drop(FrogId.blossom, FrogId.snowman,
              incidentOf(IncidentId.petalVsSnow), 6.8),
          drop(FrogId.umbrella, FrogId.drop, incidentOf(IncidentId.rainShare), 9),
        ];
        await _save('grab', const Size(1600, 1180), (c) {
          for (var k = 0; k < shots.length; k++) {
            c.save();
            c.translate(k % 4 * 400.0, k ~/ 4 * 590.0);
            c.clipRect(const Rect.fromLTWH(0, 0, 390, 580));
            c.translate(0, -230);
            PondPainter(
                    moment: shots[k],
                    backdrop: back,
                    ratio: 1,
                    repaint: ValueNotifier(0))
                .paint(c, size);
            c.restore();
          }
        });
      }
      // 선물 30종
      await _save('treasures', const Size(1320, 1040), (c) {
        c.drawColor(const Color(0xFFFFF9EC), BlendMode.src);
        c.scale(10);
        for (final id in FrogId.values) {
          treasureSprite(id)
              .draw(c, 6 + id.index % 6 * 21, 5 + id.index ~/ 6 * 20);
        }
      });
      await _pond('gifts', phone, 9, all(9)..gifts = [FrogId.tree, FrogId.sleepy]);
      // 고요함의 끝: 지나가는 손님
      for (final p in Passer.values) {
        await _pond(
            'calm_${p.name}',
            phone,
            p == Passer.deer ? 7.2 : p == Passer.heron ? 18.2 : 23,
            all(60)
              ..calm = 3
              ..hush = 1
              ..tally = const Tally(14210, 20300)
              ..passer = (p, 60 - (p == Passer.dragon ? 15 : 10)));
      }
      // 사건마다 가장 볼만한 순간
      const peak = {
        IncidentId.flyDuel: 5.0, IncidentId.leafBlanket: 7.0,
        IncidentId.jumpClass: 11.0, IncidentId.mudBall: 10.0,
        IncidentId.yawnChain: 10.5, IncidentId.stoneSeat: 7.0,
        IncidentId.rainShare: 9.0, IncidentId.honeyMilk: 9.5,
        IncidentId.spoiler: 8.0, IncidentId.hotSpring: 9.0,
        IncidentId.petalVsSnow: 6.8, IncidentId.duet: 7.0,
        IncidentId.mirror: 9.5, IncidentId.leak: 5.6,
        IncidentId.bootOwner: 10.4, IncidentId.wish: 9.0,
      };
      const small = Size(390, 844);
      final scene = Scene(small, 1);
      for (var sheet = 0; sheet < 2; sheet++) {
        final back = PondBackdrop(scene, PondPalette.at(sheet == 0 ? 12 : 13));
        await _save('incidents$sheet', const Size(1600, 1180), (c) {
          for (var k = 0; k < 8; k++) {
            final i = incidents[sheet * 8 + k];
            final m = all(20)
              ..openPages = scene.pages.length
              ..camera = scene.pageOf(i.host) * scene.w + 0.0
              ..begin(i, scene)
              ..incidentAge = peak[i.id]!;
            c.save();
            c.translate(k % 4 * 400.0, k ~/ 4 * 590.0);
            c.clipRect(const Rect.fromLTWH(0, 0, 390, 580));
            c.translate(0, -230);
            PondPainter(
                    moment: m, backdrop: back, ratio: 1, repaint: ValueNotifier(0))
                .paint(c, small);
            c.restore();
          }
        });
      }
      // 개구리별 버릇을 시간순으로 늘어놓은 표 (열다섯 마리씩)
      const times = [0.6, 2.6, 4.4, 5.6, 8.2];
      for (var sheet = 0; sheet < 2; sheet++) {
        await _save('acts$sheet', const Size(2000, 1980), (c) {
          c.drawColor(const Color(0xFF8FD0D2), BlendMode.src);
          c.scale(3);
          for (var i = 0; i < 15; i++) {
            final id = FrogId.values[sheet * 15 + i];
            for (var k = 0; k < times.length; k++) {
              c.save();
              c.translate(32.0 + k * 64 + i % 2 * 335, 60.0 + i ~/ 2 * 80);
              paintFrog(c, id, times[k]);
              c.restore();
            }
          }
        });
      }
    });
  });
}
