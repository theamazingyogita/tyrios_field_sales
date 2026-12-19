import 'package:dio/dio.dart';

import 'api_error_type.dart';

class ApiError {
  const ApiError(this.type, {this.message, this.statusCode, this.body});

  factory ApiError.fromDio(DioException exception) {
    final response = exception.response;
    final body = response?.data;

    return ApiError(
      _typeOf(exception),
      message: body is Map && body['message'] != null
          ? body['message'].toString()
          : null,
      statusCode: response?.statusCode,
      body: body,
    );
  }

  final ApiErrorType type;
  final String? message;
  final int? statusCode;
  final dynamic body;

  static ApiErrorType _typeOf(DioException exception) {
    return switch (exception.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => ApiErrorType.timeout,
      DioExceptionType.connectionError => ApiErrorType.connection,
      DioExceptionType.badResponse => _typeOfStatus(
        exception.response?.statusCode,
      ),
      DioExceptionType.badCertificate ||
      DioExceptionType.cancel ||
      DioExceptionType.unknown => ApiErrorType.unknown,
      DioExceptionType.transformTimeout => throw UnimplementedError(),
    };
  }

  static ApiErrorType _typeOfStatus(int? status) {
    return switch (status) {
      401 => ApiErrorType.unauthorized,
      403 => ApiErrorType.forbidden,
      404 => ApiErrorType.notFound,
      409 => ApiErrorType.conflict,
      426 => ApiErrorType.updateRequired,
      final code? when code >= 500 => ApiErrorType.server,
      _ => ApiErrorType.badResponse,
    };
  }

  @override
  String toString() => 'ApiError($type, $statusCode, $message)';
}
