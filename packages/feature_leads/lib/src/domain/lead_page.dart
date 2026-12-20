import 'lead.dart';

class LeadPage {
  const LeadPage({
    required this.leads,
    required this.hasMore,
    required this.isOffline,
    required this.pendingIds,
  });

  final List<Lead> leads;
  final bool hasMore;
  final bool isOffline;
  final Set<String> pendingIds;
}
