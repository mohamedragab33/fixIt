import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/auth/presentation/auth_notifier.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/jobs/presentation/client/my_jobs_screen.dart';
import '../features/jobs/presentation/client/create_job_screen.dart';
import '../features/jobs/presentation/job_detail_screen.dart';
import '../features/worker/presentation/worker_home_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authNotifierProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final isAuth    = authState.isAuthenticated;
      final isLoading = authState.isLoading && authState.user == null;
      final isAuthRoute = state.matchedLocation == '/login' ||
                          state.matchedLocation == '/register';

      // Still loading stored session — don't redirect yet
      if (isLoading) return null;

      if (!isAuth && !isAuthRoute) return '/login';
      if (isAuth && isAuthRoute) {
        return authState.user!.isWorker ? '/worker/home' : '/client/jobs';
      }
      return null;
    },
    routes: [
      // ── Auth ─────────────────────────────────────────────────────────
      GoRoute(path: '/login',    builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),

      // ── Client ───────────────────────────────────────────────────────
      GoRoute(
        path: '/client/jobs',
        builder: (_, __) => const MyJobsScreen(),
        routes: [
          GoRoute(
            path: 'create',
            builder: (_, __) => const CreateJobScreen(),
          ),
          GoRoute(
            path: ':jobId',
            builder: (_, state) => JobDetailScreen(
              jobId: state.pathParameters['jobId']!,
            ),
          ),
        ],
      ),

      // ── Worker ───────────────────────────────────────────────────────
      GoRoute(
        path: '/worker/home',
        builder: (_, __) => const WorkerHomeScreen(),
        routes: [
          GoRoute(
            path: ':jobId',
            builder: (_, state) => JobDetailScreen(
              jobId: state.pathParameters['jobId']!,
              workerView: true,
            ),
          ),
        ],
      ),
    ],
  );
});
