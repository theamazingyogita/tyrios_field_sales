import 'package:core_network/core_network.dart';
import 'package:core_storage/core_storage.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:field_sales/api/api_urls.dart';
import 'package:field_sales/config/app_config.dart';
import 'package:field_sales/constants/app_string.dart';
import 'package:field_sales/route/app_router.dart';
import 'package:field_sales/session/user_session.dart';
import 'package:field_sales/ui/connectivity/bloc/connectivity_bloc.dart';
import 'package:field_sales/ui/connectivity/connectivity_banner.dart';
import 'package:field_sales/ui/login/data/auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mock_api/mock_api.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final session = UserSession();
  final router = createAppRouter(session);
  final connectivity = ConnectivityService();
  final tokenStorage = SecureTokenStorage();
  final localDatabase = LocalDatabase();
  await localDatabase.init();

  final apiClient = ApiClient(
    baseUrl: AppConfig.baseUrl,
    refreshPath: ApiUrls.refreshTokenApi,
    tokenStorage: tokenStorage,
    httpClientAdapter: MockApiAdapter(isOnline: connectivity.isOnline),
    onSessionExpired: () async {
      session.clear();
      await localDatabase.clearAll();
      router.go(AppRoutes.login);
    },
  );

  final authRepository = AuthRepository(
    apiClient: apiClient,
    tokenStorage: tokenStorage,
    localDatabase: localDatabase,
    session: session,
  );
  await authRepository.restoreSession();

  final leadRepository = await LeadRepositoryImpl.create(
    apiClient: apiClient,
    localDatabase: localDatabase,
    connectivity: connectivity,
    session: session,
  );

  final app = FieldSalesApp(
    session: session,
    connectivity: connectivity,
    authRepository: authRepository,
    leadRepository: leadRepository,
    router: router,
  );

  var appStarted = false;
  void startApp() {
    if (appStarted) return;
    appStarted = true;
    runApp(app);
  }

  if (AppConfig.sentryDsn.isEmpty) {
    startApp();
    return;
  }

  try {
    await SentryFlutter.init((options) {
      options.dsn = AppConfig.sentryDsn;
      options.environment = AppConfig.isProd ? 'prod' : 'dev';
      options.sendDefaultPii = false;
    }, appRunner: startApp);
  } catch (error) {
    debugPrint('Sentry could not start: $error');
    startApp();
  }
}

class FieldSalesApp extends StatelessWidget {
  const FieldSalesApp({
    super.key,
    required this.session,
    required this.connectivity,
    required this.authRepository,
    required this.leadRepository,
    required this.router,
  });

  final UserSession session;
  final ConnectivityService connectivity;
  final AuthRepository authRepository;
  final LeadRepository leadRepository;
  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<UserSession>.value(value: session),
        RepositoryProvider<LeadsSession>.value(value: session),
        RepositoryProvider<AuthRepository>.value(value: authRepository),
        RepositoryProvider<LeadRepository>.value(value: leadRepository),
      ],
      child: BlocProvider(
        create: (_) =>
            ConnectivityBloc(connectivity: connectivity)
              ..add(const CheckConnectivityEvent()),
        child: MaterialApp.router(
          title: AppStrings.appTitle,
          debugShowCheckedModeBanner: false,
          theme: ThemeData(colorSchemeSeed: Colors.indigo),
          routerConfig: router,
          builder: (context, child) => GestureDetector(
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            excludeFromSemantics: true,
            child: ConnectivityBanner(child: child ?? const SizedBox()),
          ),
        ),
      ),
    );
  }
}
