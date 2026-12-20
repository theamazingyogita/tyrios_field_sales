import 'package:field_sales/constants/app_string.dart';
import 'package:field_sales/constants/constants.dart';

class Validators {
  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (!RegExp(regExpEmail).hasMatch(email)) {
      return AppStrings.emailInvalidError;
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return AppStrings.passwordEmptyError;
    return null;
  }
}
