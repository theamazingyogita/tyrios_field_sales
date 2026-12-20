import 'package:hive_ce_flutter/hive_flutter.dart';

class LocalDatabase {
  final _boxes = <String, BoxBase<dynamic>>{};

  Future<void> init({String? path}) async {
    if (path != null) {
      Hive.init(path);
    } else {
      await Hive.initFlutter();
    }
  }

  Future<Box<T>> openBox<T>(String name) async {
    final existing = _boxes[name];
    if (existing is Box<T>) return existing;

    final box = await Hive.openBox<T>(name);
    _boxes[name] = box;
    return box;
  }

  Future<void> clearAll() async {
    for (final box in _boxes.values) {
      await box.clear();
    }
  }

  /// Closes all boxes, for example in tests.
  Future<void> close() async {
    await Hive.close();
    _boxes.clear();
  }
}
