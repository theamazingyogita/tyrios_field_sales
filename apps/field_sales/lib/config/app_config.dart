import 'package:flutter/services.dart';

class AppConfig {
  static const isProd = appFlavor == 'prod';

  static const baseUrl = isProd
      ? 'https://api.tyrios.test'
      : 'https://dev.api.tyrios.test';

  static const sentryDsn = String.fromEnvironment('SENTRY_DSN');
}
