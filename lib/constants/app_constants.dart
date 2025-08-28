class AppConstants {
  // App Information
  static const String appName = 'Flow';
  static const String appVersion = '1.0.0';
  
  // Routes
  static const String loginRoute = '/login';
  static const String registerRoute = '/register';
  static const String forgotPasswordRoute = '/forgot-password';
  static const String updatePasswordRoute = '/update-password';
  static const String dashboardRoute = '/dashboard';
  static const String profileRoute = '/profile';
  static const String leaderboardRoute = '/leaderboard';
  static const String onboardingRoute = '/onboarding';
  
  // Validation
  static const int minPasswordLength = 8;
  static const int maxSessionDuration = 12 * 60; // 12 hours in minutes
  
  // UI Constants
  static const double defaultPadding = 16.0;
  static const double defaultRadius = 8.0;
  static const double cardElevation = 2.0;
  
  // Timer Constants
  static const int defaultPomodoroWork = 25;
  static const int defaultPomodoroBreak = 5;
  static const int defaultPomodoroLongBreak = 15;
  static const int defaultPomodoroCycles = 4;
  
  // Storage Keys
  static const String userTokenKey = 'user_token';
  static const String userIdKey = 'user_id';
  static const String userProfileKey = 'user_profile';
  static const String onboardingCompleteKey = 'onboarding_complete';
  static const String currentSessionKey = 'current_session';
  
  // Badge Names
  static const String firstSessionBadge = 'first_session';
  static const String fiveHoursBadge = 'five_hours';
  static const String sevenDayStreakBadge = 'seven_day_streak';
  static const String firstPomodoroBadge = 'first_pomodoro';
  static const String top3LeaderboardBadge = 'top_3_leaderboard';
}