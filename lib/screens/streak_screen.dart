import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../services/streak_provider.dart';
import '../constants/theme_constants.dart';
import '../constants/app_constants.dart';

class StreakScreen extends StatelessWidget {
  const StreakScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeConstants.background,
      body: SafeArea(
        child: Consumer<StreakProvider>(
          builder: (context, streakProvider, child) {
            if (streakProvider.isLoading && !streakProvider.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (streakProvider.error != null) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      LucideIcons.alertCircle,
                      size: 48,
                      color: ThemeConstants.mutedForeground,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Error loading streaks',
                      style: ThemeConstants.titleMedium.copyWith(
                        color: ThemeConstants.mutedForeground,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      streakProvider.error!,
                      style: ThemeConstants.bodyMedium.copyWith(
                        color: ThemeConstants.mutedForeground,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => streakProvider.refreshStreak(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.defaultPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Text(
                    'Your Streaks',
                    style: ThemeConstants.headlineMedium.copyWith(
                      color: ThemeConstants.foreground,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
              
              // Main Streak Card
              _buildMainStreakCard(streakProvider),
              
              const SizedBox(height: 20),
              
              // Streak Stats Cards
              Row(
                children: [
                  Expanded(
                    child: _buildStreakStatCard(
                      'Current Streak',
                      '${streakProvider.currentStreakDays} days',
                      LucideIcons.flame,
                      ThemeConstants.primary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildStreakStatCard(
                      'Longest Streak',
                      '${streakProvider.longestStreakDays} days',
                      LucideIcons.trophy,
                      Colors.amber,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // Activity Calendar
              _buildActivityCalendar(streakProvider),
              
              const SizedBox(height: 20),
              
              // Refresh Button
              Center(
                child: TextButton.icon(
                  onPressed: streakProvider.isLoading 
                      ? null 
                      : () => streakProvider.refreshStreak(),
                  icon: streakProvider.isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(LucideIcons.refreshCw),
                  label: Text(streakProvider.isLoading ? 'Refreshing...' : 'Refresh Streaks'),
                ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildMainStreakCard(StreakProvider streakProvider) {
    final currentStreak = streakProvider.currentStreakDays;
    
    // Determine challenge based on current streak
    int challengeTarget;
    String challengeTitle;
    Color challengeColor;
    
    if (currentStreak < 7) {
      challengeTarget = 7;
      challengeTitle = '7 Day Challenge';
      challengeColor = ThemeConstants.primary;
    } else if (currentStreak < 14) {
      challengeTarget = 14;
      challengeTitle = '14 Day Challenge';
      challengeColor = Colors.orange;
    } else if (currentStreak < 30) {
      challengeTarget = 30;
      challengeTitle = '30 Day Challenge';
      challengeColor = Colors.purple;
    } else {
      challengeTarget = ((currentStreak ~/ 30) + 1) * 30;
      challengeTitle = '$challengeTarget Day Challenge';
      challengeColor = Colors.green;
    }
    
    final progress = (currentStreak / challengeTarget).clamp(0.0, 1.0);
    final isCompleted = currentStreak >= challengeTarget;
    
    // Encouragement messages based on progress
    String encouragementMessage;
    if (isCompleted) {
      encouragementMessage = 'Challenge Complete! 🎉';
    } else if (progress >= 0.8) {
      encouragementMessage = 'Almost there! Keep pushing!';
    } else if (progress >= 0.5) {
      encouragementMessage = 'You\'re halfway there!';
    } else if (progress >= 0.2) {
      encouragementMessage = 'Great start! Keep going!';
    } else {
      encouragementMessage = 'Begin your streak journey!';
    }
    
    return Card(
      color: ThemeConstants.background,
      elevation: ThemeConstants.cardElevation * 0.5, // Reduced shadow by 50%
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
        side: const BorderSide(color: ThemeConstants.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Challenge Title and Progress
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  challengeTitle,
                  style: ThemeConstants.titleLarge.copyWith(
                    color: ThemeConstants.foreground,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Day $currentStreak of $challengeTarget',
                  style: ThemeConstants.bodyMedium.copyWith(
                    color: ThemeConstants.mutedForeground,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 20),
            
            // Progress Bar with Day Indicators
            Row(
              children: [
                // Current Day Indicator (left side)
                _buildDayIndicator(currentStreak, currentStreak > 0, challengeColor),
                
                // Progress Bar
                Expanded(
                  child: Container(
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: ThemeConstants.mutedForeground.withOpacity(0.2),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: progress,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: challengeColor,
                        ),
                      ),
                    ),
                  ),
                ),
                
                // Target Day Indicator (right side)
                _buildDayIndicator(challengeTarget, isCompleted, 
                    isCompleted ? challengeColor : ThemeConstants.mutedForeground),
              ],
            ),
            
            const SizedBox(height: 20),
            
            // Encouragement Message
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: challengeColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: challengeColor.withOpacity(0.3),
                ),
              ),
              child: Text(
                encouragementMessage,
                style: ThemeConstants.bodyMedium.copyWith(
                  color: challengeColor,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            
            // Streak Status
            if (streakProvider.currentStreak?.isStreakActive == false && currentStreak > 0) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Streak paused - start coding today to continue!',
                  style: ThemeConstants.bodySmall.copyWith(
                    color: Colors.orange,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDayIndicator(int day, bool isActive, Color color) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: isActive ? color : ThemeConstants.mutedForeground.withOpacity(0.2),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isActive ? color : ThemeConstants.mutedForeground.withOpacity(0.4),
          width: 1.5,
        ),
      ),
      child: Center(
        child: Text(
          '$day',
          style: ThemeConstants.bodySmall.copyWith(
            color: isActive ? ThemeConstants.primaryForeground : ThemeConstants.mutedForeground,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildStreakStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      color: ThemeConstants.background,
      elevation: ThemeConstants.cardElevation * 0.5, // Reduced shadow by 50%
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
        side: const BorderSide(color: ThemeConstants.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(
              icon,
              color: color,
              size: 32,
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: ThemeConstants.headlineSmall.copyWith(
                color: ThemeConstants.foreground,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: ThemeConstants.bodyMedium.copyWith(
                color: ThemeConstants.mutedForeground,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityCalendar(StreakProvider streakProvider) {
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
                  LucideIcons.calendar,
                  color: ThemeConstants.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Recent Activity',
                  style: ThemeConstants.titleMedium.copyWith(
                    color: ThemeConstants.foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Calendar Grid (last 30 days)
            _buildActivityGrid(streakProvider),
            
            const SizedBox(height: 12),
            
            // Legend
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildLegendItem('No activity', ThemeConstants.mutedForeground.withOpacity(0.2)),
                const SizedBox(width: 16),
                _buildLegendItem('Active day', ThemeConstants.primary),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityGrid(StreakProvider streakProvider) {
    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(const Duration(days: 29));
    
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        childAspectRatio: 1,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      itemCount: 30,
      itemBuilder: (context, index) {
        final date = thirtyDaysAgo.add(Duration(days: index));
        final hasActivity = streakProvider.hasActivityOnDate(date);
        final minutes = streakProvider.getActivityMinutesForDate(date);
        final isToday = date.day == now.day && date.month == now.month && date.year == now.year;
        
        return Container(
          decoration: BoxDecoration(
            color: hasActivity 
                ? ThemeConstants.primary
                : ThemeConstants.mutedForeground.withOpacity(0.2),
            borderRadius: BorderRadius.circular(4),
            border: isToday 
                ? Border.all(color: ThemeConstants.foreground, width: 2)
                : null,
          ),
          child: Center(
            child: Text(
              '${date.day}',
              style: TextStyle(
                color: hasActivity 
                    ? ThemeConstants.primaryForeground
                    : ThemeConstants.mutedForeground,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: ThemeConstants.bodySmall.copyWith(
            color: ThemeConstants.mutedForeground,
          ),
        ),
      ],
    );
  }
}