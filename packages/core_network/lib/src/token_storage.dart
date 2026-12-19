import 'auth_token.dart';

abstract interface class TokenStorage {
  Future<AuthToken?> read();

  Future<void> write(AuthToken token);

  Future<void> delete();
}
