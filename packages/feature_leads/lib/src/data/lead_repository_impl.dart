import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:core_storage/core_storage.dart';
import 'package:uuid/uuid.dart';

import '../domain/lead.dart';
import '../domain/lead_failure.dart';
import '../domain/lead_page.dart';
import '../domain/lead_permissions.dart';
import '../domain/lead_repository.dart';
import '../domain/leads_session.dart';
import '../domain/sync_result.dart';
import 'leads_api.dart';
import 'leads_cache.dart';
import 'sync_queue.dart';
import 'sync_service.dart';

class LeadRepositoryImpl implements LeadRepository {
  LeadRepositoryImpl({
    required LeadsApi api,
    required LeadsCache cache,
    required SyncQueue queue,
    required SyncService syncService,
    required ConnectivityService connectivity,
    required LeadsSession session,
  }) : _api = api,
       _cache = cache,
       _queue = queue,
       _syncService = syncService,
       _connectivity = connectivity,
       _session = session;

  static const pageSize = 20;

  final LeadsApi _api;
  final LeadsCache _cache;
  final SyncQueue _queue;
  final SyncService _syncService;
  final ConnectivityService _connectivity;
  final LeadsSession _session;

  static Future<LeadRepositoryImpl> create({
    required ApiClient apiClient,
    required LocalDatabase localDatabase,
    required ConnectivityService connectivity,
    required LeadsSession session,
  }) async {
    final api = LeadsApi(apiClient);
    final cache = LeadsCache(
      await localDatabase.openBox<Map>(LeadsCache.boxName),
    );
    final queue = SyncQueue(
      await localDatabase.openBox<Map>(SyncQueue.boxName),
    );
    final syncService = SyncService(api: api, cache: cache, queue: queue)
      ..start(connectivity);
    return LeadRepositoryImpl(
      api: api,
      cache: cache,
      queue: queue,
      syncService: syncService,
      connectivity: connectivity,
      session: session,
    );
  }

  @override
  Stream<SyncResult> get syncResults => _syncService.results;

  @override
  Stream<bool> get onlineChanges => _connectivity.onStatusChanged;

  @override
  Future<void> sync() => _syncService.sync();

  @override
  Future<LeadPage> getLeads({required int page, String query = ''}) async {
    final isOnline = await _connectivity.isOnline();
    var serverHasMore = false;

    if (isOnline) {
      if (page == 1) await _syncService.sync();

      final result = await _api.getLeads(page: page, query: query);
      if (result is ApiSuccess<RemoteLeadPage>) {
        final pendingIds = _queue.pendingIds;
        await _cache.putAll(
          result.data.leads.where((lead) => !pendingIds.contains(lead.id)),
        );
        serverHasMore = result.data.hasMore;
      } else if (_cache.getAll().isEmpty) {
        throw const LeadFailure(LeadFailureType.loadFailed);
      }
    }

    final search = query.trim().toLowerCase();
    final leads =
        _cache
            .getAll()
            .where((lead) => LeadPermissions.canView(_session, lead))
            .where((lead) => lead.name.toLowerCase().contains(search))
            .toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    final start = (page - 1) * pageSize;
    return LeadPage(
      leads: leads.skip(start).take(pageSize).toList(),
      hasMore: serverHasMore || start + pageSize < leads.length,
      isOffline: !isOnline,
      pendingIds: _queue.pendingIds,
    );
  }

  @override
  Lead? getLead(String id) {
    final lead = _cache.get(id);
    if (lead == null || !LeadPermissions.canView(_session, lead)) return null;
    return lead;
  }

  @override
  Future<Lead> createLead({
    required String name,
    required String company,
    required String phone,
    required LeadStatus status,
  }) async {
    if (!LeadPermissions.canSetStatus(_session, to: status)) {
      throw const LeadFailure(LeadFailureType.permissionDenied);
    }

    final now = DateTime.now().toUtc();
    final lead = Lead(
      id: const Uuid().v4(),
      name: name,
      company: company,
      phone: phone,
      status: status,
      assignedTo: _session.userId!,
      version: 1,
      createdAt: now,
      updatedAt: now,
    );
    await _cache.put(lead);
    await _queue.addCreate(lead);
    unawaited(_syncService.sync());
    return lead;
  }

  @override
  Future<Lead> updateLead(Lead lead) async {
    final existing = _cache.get(lead.id);
    if (existing == null) throw const LeadFailure(LeadFailureType.notFound);

    final allowed =
        LeadPermissions.canView(_session, existing) &&
        LeadPermissions.canSetStatus(
          _session,
          from: existing.status,
          to: lead.status,
        );
    if (!allowed) throw const LeadFailure(LeadFailureType.permissionDenied);

    final updated = lead.copyWith(
      version: existing.version,
      updatedAt: DateTime.now().toUtc(),
    );
    await _cache.put(updated);
    await _queue.addUpdate(updated);
    unawaited(_syncService.sync());
    return updated;
  }
}
