import 'package:core_network/core_network.dart';
import 'package:core_storage/core_storage.dart';
import 'package:field_sales/api/api_urls.dart';
import 'package:field_sales/session/user_session.dart';
import 'package:field_sales/ui/login/model/user.dart';
import 'package:field_sales/utils/jwt_decoder.dart';

class InvalidCredentialsException implements Exception {}

class AuthRepository {
  AuthRepository({
    required ApiClient apiClient,
    required TokenStorage tokenStorage,
    required LocalDatabase localDatabase,
    required UserSession session,
  }) : _apiClient = apiClient,
       _tokenStorage = tokenStorage,
       _localDatabase = localDatabase,
       _session = session;

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;
  final LocalDatabase _localDatabase;
  final UserSession _session;

  Future<User> login({required String email, required String password}) async {
    final result = await _apiClient.post(
      ApiUrls.loginApi,
      body: {'email': email.toLowerCase(), 'password': password},
      authenticated: false,
      parse: (json) => AuthToken(
        accessToken: json['accessToken'] as String,
        refreshToken: json['refreshToken'] as String,
      ),
    );

    if (result is ApiFailure<AuthToken>) {
      if (result.error.type == ApiErrorType.unauthorized) {
        throw InvalidCredentialsException();
      }
      throw result.error;
    }

    final token = (result as ApiSuccess<AuthToken>).data;
    final user = _userFromToken(token.accessToken);
    if (user == null) throw Exception('Invalid token');

    await _tokenStorage.write(token);
    _session.currentUser = user;
    return user;
  }

  Future<void> restoreSession() async {
    final token = await _tokenStorage.read();
    if (token == null) return;
    _session.currentUser = _userFromToken(token.refreshToken);
  }

  Future<void> logout() async {
    await _tokenStorage.delete();
    await _localDatabase.clearAll();
    _session.clear();
  }

  User? _userFromToken(String token) {
    final claims = JwtDecoder.decode(token);
    return claims == null ? null : User.fromClaims(claims);
  }
}
