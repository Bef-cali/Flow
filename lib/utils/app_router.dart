import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../services/auth_provider.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../screens/forgot_password_screen.dart';
import '../screens/update_password_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/leaderboard_screen.dart';
import '../constants/app_constants.dart';

class AppRouter {
  static GoRouter createRouter(AuthProvider authProvider) {
    return GoRouter(
      initialLocation: '/',
      debugLogDiagnostics: false,
      redirect: (context, state) => _handleRedirect(context, state, authProvider),
      refreshListenable: authProvider,
      routes: [
      // Splash/Loading Route
      GoRoute(
        path: '/',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),

      // Onboarding Route
      GoRoute(
        path: AppConstants.onboardingRoute,
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),

      // Authentication Routes
      GoRoute(
        path: AppConstants.loginRoute,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),

      GoRoute(
        path: AppConstants.registerRoute,
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),

      GoRoute(
        path: AppConstants.forgotPasswordRoute,
        name: 'forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),

      GoRoute(
        path: AppConstants.updatePasswordRoute,
        name: 'update-password',
        builder: (context, state) => const UpdatePasswordScreen(),
      ),

      // Protected Routes (require authentication)
      GoRoute(
        path: AppConstants.dashboardRoute,
        name: 'dashboard',
        builder: (context, state) => const DashboardScreen(),
      ),

      GoRoute(
        path: AppConstants.profileRoute,
        name: 'profile',
        builder: (context, state) => const ProfileScreen(),
      ),

      GoRoute(
        path: AppConstants.leaderboardRoute,
        name: 'leaderboard',
        builder: (context, state) => const LeaderboardScreen(),
      ),

      // Catch-all redirect to login
      GoRoute(
        path: '/404',
        name: '404',
        builder: (context, state) => const Scaffold(
          body: Center(
            child: Text('Page not found'),
          ),
        ),
      ),
    ],
    
    // Error handling
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            Text(
              'Navigation Error',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              state.error?.toString() ?? 'Unknown error',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => context.go(AppConstants.loginRoute),
              child: const Text('Go to Login'),
            ),
          ],
        ),
      ),
    ),
  );
}

  // Handle route redirection based on auth state
  static String? _handleRedirect(BuildContext context, GoRouterState state, AuthProvider authProvider) {
    final authState = authProvider.state;
    final currentPath = state.matchedLocation;

    if (authState.isLoading) {
      return null;
    }

    // Check if user is in password recovery mode
    if (authProvider.isPasswordRecovery && currentPath != AppConstants.updatePasswordRoute) {
      // Allow password recovery regardless of authentication state
      // This handles both successful and failed session recovery scenarios
      return AppConstants.updatePasswordRoute;
    }

    // Define protected routes that require authentication
    final protectedRoutes = [
      AppConstants.dashboardRoute,
      AppConstants.profileRoute,
      AppConstants.leaderboardRoute,
    ];

    final isAuthenticated = authState.isAuthenticated;
    final isOnProtectedRoute = protectedRoutes.contains(currentPath);

    // Don't redirect to login if we're in password recovery mode
    if (!isAuthenticated && isOnProtectedRoute && !authProvider.isPasswordRecovery) {
      return AppConstants.loginRoute;
    }

    if (isAuthenticated && !authProvider.isPasswordRecovery) {
      if (currentPath == '/' || 
          currentPath == AppConstants.loginRoute || 
          currentPath == AppConstants.registerRoute) {
        return AppConstants.dashboardRoute;
      }
    }

    if (!isAuthenticated && currentPath == '/') {
      return AppConstants.loginRoute;
    }

    return null;
  }

  // Navigation helper methods
  static void goToLogin(BuildContext context) {
    context.go(AppConstants.loginRoute);
  }

  static void goToRegister(BuildContext context) {
    context.go(AppConstants.registerRoute);
  }

  static void goToForgotPassword(BuildContext context) {
    context.go(AppConstants.forgotPasswordRoute);
  }

  static void goToUpdatePassword(BuildContext context) {
    context.go(AppConstants.updatePasswordRoute);
  }

  static void goToDashboard(BuildContext context) {
    context.go(AppConstants.dashboardRoute);
  }

  static void goToProfile(BuildContext context) {
    context.go(AppConstants.profileRoute);
  }

  static void goToOnboarding(BuildContext context) {
    context.go(AppConstants.onboardingRoute);
  }

  // Get current route name
  static String? getCurrentRouteName(BuildContext context) {
    final GoRouter router = GoRouter.of(context);
    final RouteMatch lastMatch = router.routerDelegate.currentConfiguration.last;
    return lastMatch.matchedLocation;
  }

  // Check if current route requires authentication
  static bool isProtectedRoute(String path) {
    final protectedRoutes = [
      AppConstants.dashboardRoute,
      AppConstants.profileRoute,
      AppConstants.leaderboardRoute,
    ];
    return protectedRoutes.contains(path);
  }

  // Check if user can access route
  static bool canAccessRoute(BuildContext context, String path) {
    final authProvider = context.read<AuthProvider>();
    final isAuthenticated = authProvider.isAuthenticated;
    
    if (isProtectedRoute(path)) {
      return isAuthenticated;
    }
    
    return true; // Public routes are always accessible
  }
}