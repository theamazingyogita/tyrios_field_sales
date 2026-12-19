import 'package:dio/dio.dart';

import 'api_error.dart';
import 'api_error_type.dart';
import 'api_logger.dart';
import 'api_result.dart';
import 'auth_interceptor.dart';
import 'logging_interceptor.dart';
import 'token_storage.dart';

class ApiClient {
  ApiClient({
    required String baseUrl,
    required TokenStorage tokenStorage,
    void Function()? onSessionExpired,
    HttpClientAdapter? httpClientAdapter,
  }) : _dio = Dio(_options(baseUrl)) {
    final refreshDio = Dio(_options(baseUrl));
    if (httpClientAdapter != null) {
      _dio.httpClientAdapter = httpClientAdapter;
      refreshDio.httpClientAdapter = httpClientAdapter;
    }
    refreshDio.interceptors.add(LoggingInterceptor());
    _dio.interceptors.addAll([
      AuthInterceptor(
        dio: _dio,
        refreshDio: refreshDio,
        tokenStorage: tokenStorage,
        onSessionExpired: onSessionExpired,
      ),
      LoggingInterceptor(),
    ]);
  }

  final Dio _dio;
  static const _timeout = Duration(seconds: 30);

  static BaseOptions _options(String baseUrl) => BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: _timeout,
    sendTimeout: _timeout,
    receiveTimeout: _timeout,
  );

  Future<ApiResult<T>> get<T>(
    String path, {
    Map<String, dynamic>? query,
    required T Function(dynamic json) parse,
  }) => _send('GET', path, query: query, parse: parse);

  /// Set [authenticated] to false for calls made before there is a session,
  /// such as `/auth/token`.
  Future<ApiResult<T>> post<T>(
    String path, {
    Object? body,
    bool authenticated = true,
    required T Function(dynamic json) parse,
  }) => _send(
    'POST',
    path,
    body: body,
    authenticated: authenticated,
    parse: parse,
  );

  Future<ApiResult<T>> put<T>(
    String path, {
    Object? body,
    required T Function(dynamic json) parse,
  }) => _send('PUT', path, body: body, parse: parse);

  Future<ApiResult<T>> patch<T>(
    String path, {
    Object? body,
    required T Function(dynamic json) parse,
  }) => _send('PATCH', path, body: body, parse: parse);

  Future<ApiResult<T>> delete<T>(
    String path, {
    Object? body,
    required T Function(dynamic json) parse,
  }) => _send('DELETE', path, body: body, parse: parse);

  Future<ApiResult<T>> _send<T>(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? body,
    bool authenticated = true,
    required T Function(dynamic json) parse,
  }) async {
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query,
        options: Options(
          method: method,
          extra: {AuthInterceptor.skipAuthKey: !authenticated},
        ),
      );
      return ApiSuccess(parse(response.data));
    } on DioException catch (exception) {
      return ApiFailure(ApiError.fromDio(exception));
    } catch (error, stackTrace) {
      ApiLogger.error(
        '$method $path failed',
        error: error,
        stackTrace: stackTrace,
      );
      return ApiFailure(ApiError(ApiErrorType.unknown));
    }
  }
}
