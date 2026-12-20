import 'lead.dart';
import 'leads_session.dart';

class LeadPermissions {
  static bool canView(LeadsSession session, Lead lead) {
    return session.isManager || lead.assignedTo == session.userId;
  }

  static bool canSetStatus(
    LeadsSession session, {
    LeadStatus? from,
    required LeadStatus to,
  }) {
    if (session.isManager || from == to) return true;
    return !to.isClosed;
  }
}
