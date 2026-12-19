import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_logger.dart';

class ApiInterceptor extends Interceptor {
  ApiInterceptor({required this.getToken, this.onUnauthorized});

  final Future<String?> Function() getToken;
  final VoidCallback? onUnauthorized;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final token = await getToken();
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    } catch (error, stackTrace) {
      ApiLogger.error(
        'Could not read the token',
        error: error,
        stackTrace: stackTrace,
      );
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
        ),
      );
      return;
    }

    ApiLogger.info('${options.method} ${options.uri}');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    ApiLogger.info('${response.statusCode} - ${response.requestOptions.uri}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final request = err.requestOptions;
    final statusCode = err.response?.statusCode;
    ApiLogger.error(
      '${statusCode ?? err.type.name} - ${request.uri}\n${err.response?.data ?? err.message}',
    );

    if (statusCode == 401 && request.headers.containsKey('Authorization')) {
      onUnauthorized?.call();
    }
    handler.next(err);
  }
}
