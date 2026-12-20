import '../domain/lead.dart';

class LeadStrings {
  static const leads = 'Leads';
  static const searchByName = 'Search by name';
  static const noLeads = 'No leads found';
  static const loadLeadsError = 'Could not load leads';
  static const retry = 'Retry';
  static const logOut = 'Log out';
  static const roleRep = 'Sales Rep';
  static const roleManager = 'Sales Manager';
  static const pendingSync = 'Waiting to sync';
  static const addedOn = 'Added';

  static const newLead = 'New lead';
  static const editLead = 'Edit lead';
  static const name = 'Name';
  static const nameEmptyError = 'Enter the name';
  static const company = 'Company';
  static const companyEmptyError = 'Enter the company';
  static const phone = 'Phone';
  static const phoneHint = '10-digit mobile number';
  static const phoneEmptyError = 'Enter the phone number';
  static const phoneInvalidError = 'Enter a valid Indian mobile number';
  static const status = 'Status';
  static const save = 'Save';
  static const managerOnlyStatusError =
      'Only managers can mark a lead Won or Lost';
  static const saveLeadError = 'Could not save the lead';
  static const leadNotFound = 'Lead not found';

  static const statusNew = 'New';
  static const statusContacted = 'Contacted';
  static const statusQualified = 'Qualified';
  static const statusWon = 'Won';
  static const statusLost = 'Lost';

  static String conflictMessage(List<String> names) {
    return '${names.join(', ')} changed on the server. '
        'Your edit was replaced by the latest version.';
  }

  static String statusLabel(LeadStatus status) {
    return switch (status) {
      LeadStatus.newLead => statusNew,
      LeadStatus.contacted => statusContacted,
      LeadStatus.qualified => statusQualified,
      LeadStatus.won => statusWon,
      LeadStatus.lost => statusLost,
    };
  }
}
