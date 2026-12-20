import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:feature_leads/src/data/leads_api.dart';
import 'package:feature_leads/src/domain/lead.dart';
import 'package:feature_leads/src/domain/lead_failure.dart';
import 'package:feature_leads/src/domain/lead_page.dart';
import 'package:feature_leads/src/domain/lead_repository.dart';
import 'package:feature_leads/src/domain/leads_session.dart';
import 'package:feature_leads/src/domain/sync_result.dart';

Lead testLead(String id, {String? name, int version = 1}) {
  return Lead(
    id: id,
    name: name ?? 'Lead $id',
    company: 'Sri Ganesh Stores',
    phone: '9876543210',
    status: LeadStatus.newLead,
    assignedTo: 'rep1',
    version: version,
    createdAt: DateTime.utc(2026, 12, 5),
    updatedAt: DateTime.utc(2026, 12, 20),
  );
}

class FakeLeadsSession implements LeadsSession {
  FakeLeadsSession({this.userId = 'rep1', this.isManager = false});

  @override
  final String? userId;

  @override
  final bool isManager;
}

class FakeTokenStorage implements TokenStorage {
  @override
  Future<AuthToken?> read() async => null;

  @override
  Future<void> write(AuthToken token) async {}

  @override
  Future<void> delete() async {}
}

class FakeLeadsApi extends LeadsApi {
  FakeLeadsApi()
    : super(
        ApiClient(
          baseUrl: 'https://test.api',
          refreshPath: '/auth/refresh',
          tokenStorage: FakeTokenStorage(),
        ),
      );

  ApiError? error;
  final created = <Lead>[];
  final updated = <Lead>[];

  @override
  Future<ApiResult<Lead>> createLead(Lead lead) async {
    created.add(lead);
    if (error != null) return ApiFailure(error!);
    return ApiSuccess(lead);
  }

  @override
  Future<ApiResult<Lead>> updateLead(Lead lead) async {
    updated.add(lead);
    if (error != null) return ApiFailure(error!);
    return ApiSuccess(lead.copyWith(version: lead.version + 1));
  }

  @override
  Future<ApiResult<RemoteLeadPage>> getLeads({
    required int page,
    required String query,
  }) {
    throw UnimplementedError();
  }
}

class FakeLeadRepository implements LeadRepository {
  FakeLeadRepository(this.leads);

  final List<Lead> leads;
  bool shouldFail = false;
  final onlineController = StreamController<bool>.broadcast();
  final syncController = StreamController<SyncResult>.broadcast();

  @override
  Future<LeadPage> getLeads({required int page, String query = ''}) async {
    if (shouldFail) throw const LeadFailure(LeadFailureType.loadFailed);

    final matching = leads
        .where((lead) => lead.name.toLowerCase().contains(query.toLowerCase()))
        .toList();
    final start = (page - 1) * 20;
    return LeadPage(
      leads: matching.skip(start).take(20).toList(),
      hasMore: start + 20 < matching.length,
      isOffline: false,
      pendingIds: const {},
    );
  }

  @override
  Lead? getLead(String id) => leads.where((lead) => lead.id == id).firstOrNull;

  @override
  Future<Lead> createLead({
    required String name,
    required String company,
    required String phone,
    required LeadStatus status,
  }) async {
    return testLead('new', name: name);
  }

  @override
  Future<Lead> updateLead(Lead lead) async => lead;

  @override
  Future<void> sync() async {}

  @override
  Stream<SyncResult> get syncResults => syncController.stream;

  @override
  Stream<bool> get onlineChanges => onlineController.stream;
}
