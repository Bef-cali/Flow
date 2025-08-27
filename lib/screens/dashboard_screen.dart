import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_provider.dart';
import '../services/leaderboard_provider.dart';
import '../services/streak_provider.dart';
import '../constants/theme_constants.dart';
import '../constants/app_constants.dart';
import '../utils/app_router.dart';
import '../widgets/timer_widget.dart';
import '../widgets/floating_nav_bar.dart';
import '../screens/goals_screen.dart';
import '../screens/leaderboard_screen.dart';
import '../screens/streak_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with TickerProviderStateMixin {
  int _selectedIndex = 0;
  final GlobalKey<FloatingNavBarState> _navBarKey = GlobalKey<FloatingNavBarState>();

  final List<Widget> _pages = [
    const DashboardHomeTab(),
    const GoalsScreen(),
    const LeaderboardScreen(),
    const StreakScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeConstants.background,
      extendBody: true,
      body: Stack(
        children: [
          // Main content with scroll detection
          NotificationListener<ScrollNotification>(
            onNotification: (scrollNotification) {
              _navBarKey.currentState?.handleScroll(scrollNotification);
              return false;
            },
            child: _buildCurrentScreen(),
          ),
          // Floating navigation bar
          FloatingNavBar(
            key: _navBarKey,
            selectedIndex: _selectedIndex,
            onTap: (index) => setState(() => _selectedIndex = index),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentScreen() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20), // Minimal space for floating nav bar
      child: _pages[_selectedIndex],
    );
  }

}

class DashboardHomeTab extends StatefulWidget {
  const DashboardHomeTab({super.key});

  @override
  State<DashboardHomeTab> createState() => _DashboardHomeTabState();
}

class _DashboardHomeTabState extends State<DashboardHomeTab> {
  @override
  void initState() {
    super.initState();
    // Initialize leaderboard data
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final leaderboardProvider = context.read<LeaderboardProvider>();
      if (!leaderboardProvider.hasData) {
        leaderboardProvider.refreshLeaderboard();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final user = authProvider.currentUser;
        
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.defaultPadding,
            AppConstants.defaultPadding + 20, // Add extra top padding since no app bar
            AppConstants.defaultPadding,
            AppConstants.defaultPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome Section
              _buildWelcomeSection(user?.displayName ?? 'User', context),
              
              const SizedBox(height: 24),
              
              // Today's Stats Card
              _buildTodayStatsCard(),
              
              const SizedBox(height: 20),
              
              // Timer Widget
              const TimerWidget(),
              
              const SizedBox(height: 20),
              
              // Recent Activity
              _buildRecentActivity(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWelcomeSection(String userName, BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome back,',
                style: ThemeConstants.bodyLarge.copyWith(
                  color: ThemeConstants.mutedForeground,
                ),
              ),
              Text(
                userName,
                style: ThemeConstants.headlineMedium.copyWith(
                  color: ThemeConstants.foreground,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(
            LucideIcons.user,
            color: ThemeConstants.primary,
            size: 28,
          ),
          onPressed: () => AppRouter.goToProfile(context),
        ),
      ],
    );
  }

  Widget _buildTodayStatsCard() {
    return Card(
      color: ThemeConstants.background,
      elevation: ThemeConstants.cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
        side: const BorderSide(color: ThemeConstants.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  LucideIcons.clock,
                  color: ThemeConstants.primary,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'Today\'s Progress',
                  style: ThemeConstants.titleMedium.copyWith(
                    color: ThemeConstants.foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            Row(
              children: [
                // Combined coding time (WakaTime + Manual)
                Expanded(
                  child: _buildTodaysCodingTime(),
                ),
                Container(
                  width: 1,
                  height: 40,
                  color: ThemeConstants.border,
                ),
                // Current Streak
                Expanded(
                  child: Consumer<StreakProvider>(
                    builder: (context, streakProvider, child) {
                      if (streakProvider.isLoading && !streakProvider.hasData) {
                        return _buildStatColumn('--', 'Current Streak');
                      }
                      
                      final streakDays = streakProvider.currentStreakDays;
                      final streakText = streakDays == 0 
                          ? '0 days'
                          : streakDays == 1
                              ? '1 day'
                              : '$streakDays days';
                      
                      return _buildStatColumn(streakText, 'Current Streak');
                    },
                  ),
                ),
                Container(
                  width: 1,
                  height: 40,
                  color: ThemeConstants.border,
                ),
                // User Rank from Leaderboard
                Expanded(
                  child: Consumer<LeaderboardProvider>(
                    builder: (context, leaderboardProvider, child) {
                      // Get current user ID
                      final authProvider = context.read<AuthProvider>();
                      final userId = authProvider.currentUser?.id;
                      
                      if (userId == null) {
                        return _buildStatColumn('#--', 'Your Rank');
                      }
                      
                      // Get user's rank from provider
                      final userRank = leaderboardProvider.userRank;
                      final rankText = userRank != null && userRank.rank > 0 
                          ? '#${userRank.rank}'
                          : '#--';
                      
                      return _buildStatColumn(rankText, 'Your Rank');
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatColumn(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: ThemeConstants.headlineSmall.copyWith(
            color: ThemeConstants.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: ThemeConstants.bodyMedium.copyWith(
            color: ThemeConstants.mutedForeground,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  /// Build today's coding time widget with real-time database query
  Widget _buildTodaysCodingTime() {
    return FutureBuilder<int>(
      future: _getTodaysCodingMinutes(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildStatColumn('--', 'Coded Today');
        }
        
        if (snapshot.hasError) {
          if (kDebugMode) {
            print('Error fetching today\'s coding time: ${snapshot.error}');
          }
          return _buildStatColumn('Error', 'Coded Today');
        }
        
        final totalMinutes = snapshot.data ?? 0;
        final hours = totalMinutes ~/ 60;
        final minutes = totalMinutes % 60;
        
        final displayText = totalMinutes == 0 
            ? '0m'
            : hours > 0 
                ? '${hours}h ${minutes}m' 
                : '${minutes}m';
        
        return _buildStatColumn(displayText, 'Coded Today');
      },
    );
  }

  /// Get today's total coding minutes from database (all sources)
  Future<int> _getTodaysCodingMinutes() async {
    try {
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.currentUser?.id;
      
      if (userId == null) {
        return 0;
      }
      
      final today = DateTime.now().toIso8601String().split('T')[0];
      
      final result = await Supabase.instance.client
          .from('daily_stats')
          .select('minutes_coded')
          .eq('user_id', userId)
          .eq('date', today);
      
      if (result.isEmpty) {
        return 0;
      }
      
      // Sum all minutes from different sources for today
      int totalMinutes = 0;
      for (final row in result) {
        totalMinutes += (row['minutes_coded'] as int? ?? 0);
      }
      
      return totalMinutes;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting today\'s coding minutes: $e');
      }
      return 0;
    }
  }

  Widget _buildRecentActivity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Activity',
          style: ThemeConstants.titleMedium.copyWith(
            color: ThemeConstants.foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        
        Card(
          color: ThemeConstants.background,
          elevation: ThemeConstants.cardElevation,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
            side: const BorderSide(color: ThemeConstants.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: Column(
                children: [
                  Icon(
                    LucideIcons.calendar,
                    color: ThemeConstants.mutedForeground,
                    size: 48,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No activity yet',
                    style: ThemeConstants.titleMedium.copyWith(
                      color: ThemeConstants.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Start your first coding session to see activity here',
                    style: ThemeConstants.bodyMedium.copyWith(
                      color: ThemeConstants.mutedForeground,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Placeholder tabs for other navigation items
// LeaderboardTab removed - now using actual LeaderboardScreen
// StreaksTab moved to separate streak_screen.dart file
// BadgesTab removed - badges feature removed from navigation