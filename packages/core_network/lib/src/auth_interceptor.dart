import 'dart:async';

import 'package:dio/dio.dart';

import 'api_logger.dart';
import 'auth_token.dart';
import 'token_storage.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required Dio dio,
    required Dio refreshDio,
    required TokenStorage tokenStorage,
    void Function()? onSessionExpired,
  }) : _dio = dio,
       _refreshDio = refreshDio,
       _tokenStorage = tokenStorage,
       _onSessionExpired = onSessionExpired;

  static const skipAuthKey = 'skipAuth';
  static const _retriedKey = 'authRetried';
  static const refreshPath = '/auth/refresh';

  final Dio _dio;

  /// A Dio without this interceptor, so a failing refresh cannot trigger
  /// another refresh.
  final Dio _refreshDio;
  final TokenStorage _tokenStorage;
  final void Function()? _onSessionExpired;

  Completer<AuthToken?>? _refreshing;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[skipAuthKey] == true) return handler.next(options);

    try {
      final token = await _tokenStorage.read();
      if (token != null) {
        options.headers['Authorization'] = 'Bearer ${token.accessToken}';
      }
    } catch (error, stackTrace) {
      ApiLogger.error(
        'Could not read the token',
        error: error,
        stackTrace: stackTrace,
      );
      return handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
        ),
      );
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    final canRefresh =
        err.response?.statusCode == 401 &&
        request.extra[skipAuthKey] != true &&
        request.extra[_retriedKey] != true;
    if (!canRefresh) return handler.next(err);

    final AuthToken? stored;
    try {
      stored = await _tokenStorage.read();
    } catch (_) {
      return handler.next(err);
    }
    if (stored == null) return handler.next(err);

    final sentHeader = request.headers['Authorization'];
    final isStale = sentHeader != 'Bearer ${stored.accessToken}';
    final fresh = isStale ? stored : await _refreshOnce(stored.refreshToken);
    if (fresh == null) return handler.next(err);

    request.headers['Authorization'] = 'Bearer ${fresh.accessToken}';
    request.extra[_retriedKey] = true;
    try {
      handler.resolve(await _dio.fetch<dynamic>(request));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<AuthToken?> _refreshOnce(String refreshToken) async {
    final inFlight = _refreshing;
    if (inFlight != null) return inFlight.future;

    final completer = Completer<AuthToken?>();
    _refreshing = completer;
    try {
      final token = await _refresh(refreshToken);
      completer.complete(token);
      return token;
    } finally {
      _refreshing = null;
    }
  }

  Future<AuthToken?> _refresh(String refreshToken) async {
    try {
      final response = await _refreshDio.post<Map<String, dynamic>>(
        refreshPath,
        data: {'refreshToken': refreshToken},
      );
      final body = response.data!;
      final token = AuthToken(
        accessToken: body['accessToken'] as String,
        refreshToken: body['refreshToken'] as String,
      );
      await _tokenStorage.write(token);
      ApiLogger.info('Session refreshed');
      return token;
    } on DioException catch (error) {
      final status = error.response?.statusCode;

      if (status == 400 || status == 401 || status == 403) return _expire();
      return null;
    } catch (error, stackTrace) {
      ApiLogger.error(
        'Could not refresh the session',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<AuthToken?> _expire() async {
    ApiLogger.info('Session expired, logging out');
    try {
      await _tokenStorage.delete();
    } finally {
      _onSessionExpired?.call();
    }
    return null;
  }
}
