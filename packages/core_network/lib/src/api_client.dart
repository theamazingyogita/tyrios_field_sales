import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_error.dart';
import 'api_error_type.dart';
import 'api_result.dart';

class ApiClient {
  ApiClient({
    required String baseUrl,
    required this.getToken,
    this.onUnauthorized,
    Dio? dio,
  }) : _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = baseUrl
      ..connectTimeout = _timeout
      ..sendTimeout = _timeout
      ..receiveTimeout = _timeout;
    if (kDebugMode) {
      _dio.interceptors.add(
        LogInterceptor(requestHeader: false, responseHeader: false),
      );
    }
  }

  final Dio _dio;
  static const _timeout = Duration(seconds: 30);
  final Future<String?> Function() getToken;
  final VoidCallback? onUnauthorized;

  Future<ApiResult<T>> get<T>(
    String path, {
    Map<String, dynamic>? query,
    required T Function(dynamic json) parse,
  }) => _send('GET', path, query: query, parse: parse);

  Future<ApiResult<T>> post<T>(
    String path, {
    Object? body,
    required T Function(dynamic json) parse,
  }) => _send('POST', path, body: body, parse: parse);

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
    required T Function(dynamic json) parse,
  }) async {
    String? token;
    try {
      token = await getToken();
      final response = await _dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query,
        options: Options(
          method: method,
          headers: {if (token != null) 'Authorization': 'Bearer $token'},
        ),
      );
      return ApiSuccess(parse(response.data));
    } on DioException catch (exception) {
      final error = ApiError.fromDio(exception);

      if (error.type == ApiErrorType.unauthorized && token != null) {
        onUnauthorized?.call();
      }
      return ApiFailure(error);
    } catch (error, stackTrace) {
      debugPrint('$method $path failed: $error\n$stackTrace');
      return ApiFailure(ApiError(ApiErrorType.unknown));
    }
  }
}
