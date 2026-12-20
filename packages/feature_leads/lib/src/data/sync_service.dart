import 'dart:async';

import 'package:core_network/core_network.dart';

import '../domain/lead.dart';
import '../domain/sync_result.dart';
import 'leads_api.dart';
import 'leads_cache.dart';
import 'sync_queue.dart';

class SyncService {
  SyncService({
    required LeadsApi api,
    required LeadsCache cache,
    required SyncQueue queue,
  }) : _api = api,
       _cache = cache,
       _queue = queue;

  final LeadsApi _api;
  final LeadsCache _cache;
  final SyncQueue _queue;
  final _results = StreamController<SyncResult>.broadcast();
  StreamSubscription<bool>? _connectivitySubscription;
  Timer? _retryTimer;
  bool _isSyncing = false;

  static const _retryDelay = Duration(seconds: 15);

  Stream<SyncResult> get results => _results.stream;

  void start(ConnectivityService connectivity) {
    _connectivitySubscription = connectivity.onStatusChanged.listen((online) {
      if (online) sync();
    });
    sync();
  }

  Future<void> sync() async {
    if (_isSyncing) return;
    _isSyncing = true;
    _retryTimer?.cancel();

    var syncedCount = 0;
    final conflictedLeads = <String>[];
    try {
      while (!_queue.isEmpty) {
        for (final operation in _queue.getAll()) {
          final result = operation.type == SyncOperationType.create
              ? await _api.createLead(operation.lead)
              : await _api.updateLead(operation.lead);

          if (result is ApiSuccess<Lead>) {
            await _cache.put(result.data);
            await _queue.remove(operation.lead.id);
            syncedCount++;
          } else if (result is ApiFailure<Lead>) {
            if (_shouldRetryLater(result.error)) {
              _retryTimer = Timer(_retryDelay, sync);
              return;
            }

            if (result.error.type == ApiErrorType.conflict) {
              final serverLead = _leadFromConflict(result.error);
              if (serverLead != null) await _cache.put(serverLead);
              conflictedLeads.add(operation.lead.name);
            }
            await _queue.remove(operation.lead.id);
          }
        }
      }
    } finally {
      _isSyncing = false;
      if (syncedCount > 0 || conflictedLeads.isNotEmpty) {
        _results.add(
          SyncResult(
            syncedCount: syncedCount,
            conflictedLeads: conflictedLeads,
          ),
        );
      }
    }
  }

  bool _shouldRetryLater(ApiError error) {
    return switch (error.type) {
      ApiErrorType.connection ||
      ApiErrorType.timeout ||
      ApiErrorType.server ||
      ApiErrorType.unauthorized ||
      ApiErrorType.unknown => true,
      _ => false,
    };
  }

  Lead? _leadFromConflict(ApiError error) {
    final body = error.body;
    if (body is Map && body['lead'] is Map) {
      return Lead.fromJson(Map<String, dynamic>.from(body['lead'] as Map));
    }
    return null;
  }

  Future<void> dispose() async {
    _retryTimer?.cancel();
    await _connectivitySubscription?.cancel();
    await _results.close();
  }
}
