import 'package:hive_ce/hive.dart';

import '../domain/lead.dart';

enum SyncOperationType { create, update }

class SyncOperation {
  const SyncOperation({
    required this.type,
    required this.lead,
    required this.queuedAt,
  });

  factory SyncOperation.fromJson(Map<String, dynamic> json) {
    return SyncOperation(
      type: SyncOperationType.values.byName(json['type'] as String),
      lead: Lead.fromJson(Map<String, dynamic>.from(json['lead'] as Map)),
      queuedAt: DateTime.parse(json['queuedAt'] as String),
    );
  }

  final SyncOperationType type;
  final Lead lead;
  final DateTime queuedAt;

  Map<String, dynamic> toJson() {
    return {
      'type': type.name,
      'lead': lead.toJson(),
      'queuedAt': queuedAt.toIso8601String(),
    };
  }
}

class SyncQueue {
  SyncQueue(this._box);

  static const boxName = 'sync_queue';

  final Box<Map> _box;

  bool get isEmpty => _box.isEmpty;

  Set<String> get pendingIds => _box.keys.cast<String>().toSet();

  List<SyncOperation> getAll() {
    return _box.values
        .map((json) => SyncOperation.fromJson(Map<String, dynamic>.from(json)))
        .toList()
      ..sort((a, b) => a.queuedAt.compareTo(b.queuedAt));
  }

  Future<void> addCreate(Lead lead) {
    final operation = SyncOperation(
      type: SyncOperationType.create,
      lead: lead,
      queuedAt: DateTime.now(),
    );
    return _box.put(lead.id, operation.toJson());
  }

  Future<void> addUpdate(Lead lead) {
    final json = _box.get(lead.id);
    final existing = json == null
        ? null
        : SyncOperation.fromJson(Map<String, dynamic>.from(json));

    final operation = SyncOperation(
      type: existing?.type ?? SyncOperationType.update,
      lead: lead,
      queuedAt: existing?.queuedAt ?? DateTime.now(),
    );
    return _box.put(lead.id, operation.toJson());
  }

  Future<void> remove(String leadId) => _box.delete(leadId);
}
