import 'lead_strings.dart';

class LeadValidators {
  static final _indianMobile = RegExp(r'^(?:\+91|91|0)?[6-9]\d{9}$');

  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) {
      return LeadStrings.nameEmptyError;
    }
    return null;
  }

  static String? company(String? value) {
    if (value == null || value.trim().isEmpty) {
      return LeadStrings.companyEmptyError;
    }
    return null;
  }

  static String? phone(String? value) {
    final phone = value?.replaceAll(' ', '') ?? '';
    if (phone.isEmpty) return LeadStrings.phoneEmptyError;
    if (!_indianMobile.hasMatch(phone)) return LeadStrings.phoneInvalidError;
    return null;
  }
}
