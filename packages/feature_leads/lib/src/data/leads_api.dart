import 'package:core_network/core_network.dart';

import '../domain/lead.dart';

class RemoteLeadPage {
  const RemoteLeadPage({required this.leads, required this.hasMore});

  factory RemoteLeadPage.fromJson(Map<String, dynamic> json) {
    final items = json['items'] as List<dynamic>;
    return RemoteLeadPage(
      leads: items
          .map((item) => Lead.fromJson(item as Map<String, dynamic>))
          .toList(),
      hasMore: json['hasMore'] as bool,
    );
  }

  final List<Lead> leads;
  final bool hasMore;
}

class LeadsApi {
  LeadsApi(this._client);

  final ApiClient _client;

  static const _leadsPath = '/leads';

  Future<ApiResult<RemoteLeadPage>> getLeads({
    required int page,
    required String query,
  }) {
    return _client.get(
      _leadsPath,
      query: {'page': page, 'q': query},
      parse: (json) => RemoteLeadPage.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResult<Lead>> createLead(Lead lead) {
    return _client.post(_leadsPath, body: lead.toJson(), parse: _parseLead);
  }

  Future<ApiResult<Lead>> updateLead(Lead lead) {
    return _client.patch(
      '$_leadsPath/${lead.id}',
      body: lead.toJson(),
      parse: _parseLead,
    );
  }

  static Lead _parseLead(dynamic json) {
    return Lead.fromJson(json as Map<String, dynamic>);
  }
}
