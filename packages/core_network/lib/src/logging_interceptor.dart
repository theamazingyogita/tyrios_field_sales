import 'package:dio/dio.dart';

import 'api_logger.dart';

/// Logs every request, response and error.
class LoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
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
    final isAuthPath = request.path.startsWith('/auth/');
    final details = isAuthPath ? '' : '\n${err.response?.data ?? err.message}';
    ApiLogger.error('${statusCode ?? err.type.name} - ${request.uri}$details');
    handler.next(err);
  }
}
