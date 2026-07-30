import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/signup_screen.dart';
import '../features/groups/groups_list_screen.dart';
import '../features/groups/group_detail_screen.dart';
import '../features/groups/invite_screen.dart';
import '../features/expenses/add_expense_screen.dart';
import '../features/profile/profile_screen.dart';
import 'providers/auth_provider.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/login',
    refreshListenable: _AuthListenable(ref),
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final loggingIn = state.matchedLocation == '/login' || state.matchedLocation == '/signup';

      if (auth.status == AuthStatus.unknown) return null;
      if (auth.status == AuthStatus.unauthenticated && !loggingIn) return '/login';
      if (auth.status == AuthStatus.authenticated && loggingIn) return '/groups';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (context, state) => const SignupScreen()),
      GoRoute(path: '/groups', builder: (context, state) => const GroupsListScreen()),
      GoRoute(
        path: '/groups/:id',
        builder: (context, state) => GroupDetailScreen(groupId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/groups/:id/invite',
        builder: (context, state) => InviteScreen(groupId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/groups/:id/add-expense',
        builder: (context, state) => AddExpenseScreen(groupId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/profile', builder: (context, state) => const ProfileScreen()),
    ],
  );
});

/// Bridges Riverpod's [AuthState] changes into a [Listenable] go_router can
/// use to trigger redirects whenever auth status flips.
class _AuthListenable extends ChangeNotifier {
  _AuthListenable(Ref ref) {
    ref.listen(authControllerProvider, (previous, next) {
      if (previous?.status != next.status) notifyListeners();
    });
  }
}
