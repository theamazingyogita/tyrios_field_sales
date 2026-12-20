import 'package:feature_leads/feature_leads.dart';
import 'package:field_sales/session/user_session.dart';
import 'package:field_sales/ui/login/data/auth_repository.dart';
import 'package:field_sales/ui/login/login_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class AppRoutes {
  static const login = '/login';
  static const leads = '/leads';
  static const newLead = '/leads/new';

  static String editLead(String id) => '/leads/$id';
}

GoRouter createAppRouter(UserSession session) {
  return GoRouter(
    initialLocation: AppRoutes.leads,
    redirect: (context, state) {
      final goingToLogin = state.matchedLocation == AppRoutes.login;
      if (!session.isLoggedIn && !goingToLogin) return AppRoutes.login;
      if (session.isLoggedIn && goingToLogin) return AppRoutes.leads;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.leads,
        builder: (context, state) => LeadListScreen(
          onCreateLead: () async {
            await context.push(AppRoutes.newLead);
          },
          onOpenLead: (leadId) async {
            await context.push(AppRoutes.editLead(leadId));
          },
          onLogout: () async {
            await context.read<AuthRepository>().logout();
            if (context.mounted) context.go(AppRoutes.login);
          },
        ),
        routes: [
          GoRoute(
            path: 'new',
            builder: (context, state) => const LeadFormScreen(),
          ),
          GoRoute(
            path: ':id',
            builder: (context, state) =>
                LeadFormScreen(leadId: state.pathParameters['id']),
          ),
        ],
      ),
    ],
  );
}
