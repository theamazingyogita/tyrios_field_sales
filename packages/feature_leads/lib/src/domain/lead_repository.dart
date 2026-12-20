import 'lead.dart';
import 'lead_page.dart';
import 'sync_result.dart';

abstract class LeadRepository {
  Future<LeadPage> getLeads({required int page, String query = ''});

  Lead? getLead(String id);

  Future<Lead> createLead({
    required String name,
    required String company,
    required String phone,
    required LeadStatus status,
  });

  Future<Lead> updateLead(Lead lead);

  Future<void> sync();

  Stream<SyncResult> get syncResults;

  Stream<bool> get onlineChanges;
}
