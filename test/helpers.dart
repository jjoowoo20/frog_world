import 'package:frog_world/game/frog_catalog.dart';
import 'package:frog_world/game/pond_controller.dart';

class MemoryStore implements PondStore {
  String? data;
  @override
  Future<String?> read() async => data;
  @override
  Future<void> write(String d) async => data = d;
}

/// 물방울이 찰 때까지 기다렸다가 초대하고, 도착하면 맞이한다.
FrogSpec? bringOne(PondController pond, void Function(Duration) pass) {
  pass(const Duration(days: 40));
  pond.tick();
  pond.invite();
  pass(const Duration(seconds: 9));
  pond.tick();
  return pond.welcome();
}

void bringUntil(PondController pond, int count, void Function(Duration) pass) {
  while (pond.residents.length < count) {
    bringOne(pond, pass);
  }
}
