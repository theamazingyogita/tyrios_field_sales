import 'package:logger/logger.dart';

class ApiLogger {
  static final _logger = Logger(printer: PrettyPrinter(methodCount: 0));

  static void info(String message) => _logger.i(message);

  static void error(String message, {Object? error, StackTrace? stackTrace}) =>
      _logger.e(message, error: error, stackTrace: stackTrace);
}
