import 'package:hive_ce/hive.dart';

import '../domain/lead.dart';

class LeadsCache {
  LeadsCache(this._box);

  static const boxName = 'leads';

  final Box<Map> _box;

  List<Lead> getAll() {
    return _box.values.map(_toLead).toList();
  }

  Lead? get(String id) {
    final json = _box.get(id);
    return json == null ? null : _toLead(json);
  }

  Future<void> put(Lead lead) => _box.put(lead.id, lead.toJson());

  Future<void> putAll(Iterable<Lead> leads) {
    return _box.putAll({for (final lead in leads) lead.id: lead.toJson()});
  }

  Lead _toLead(Map json) => Lead.fromJson(Map<String, dynamic>.from(json));
}
