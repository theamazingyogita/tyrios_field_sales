import 'package:feature_leads/feature_leads.dart';
import 'package:field_sales/ui/login/model/user.dart';

class UserSession implements LeadsSession {
  User? currentUser;

  bool get isLoggedIn => currentUser != null;

  @override
  String? get userId => currentUser?.id;

  @override
  bool get isManager => currentUser?.isManager ?? false;

  void clear() {
    currentUser = null;
  }
}
