import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../services/leaderboard_provider.dart';
import '../models/leaderboard_models.dart';
import '../constants/theme_constants.dart';
import '../constants/app_constants.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LeaderboardProvider>().initialize();
    });
  }

  Future<void> _handleRefresh() async {
    await context.read<LeaderboardProvider>().forceRefresh();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    
    return Scaffold(
      backgroundColor: ThemeConstants.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Leaderboard',
          style: ThemeConstants.titleLarge.copyWith(
            color: ThemeConstants.foreground,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(
              LucideIcons.refreshCw,
              color: ThemeConstants.primary,
            ),
            onPressed: _handleRefresh,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Consumer<LeaderboardProvider>(
        builder: (context, provider, child) {
          return RefreshIndicator(
            onRefresh: _handleRefresh,
            color: ThemeConstants.primary,
            child: CustomScrollView(
              slivers: [
                // Mode Toggle and Week Navigation
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.defaultPadding),
                    child: Column(
                      children: [
                        _buildModeToggle(provider),
                        const SizedBox(height: 16),
                        _buildWeekNavigation(provider),
                        if (provider.stats != null) ...[
                          const SizedBox(height: 16),
                          _buildStatsCard(provider.stats!),
                        ],
                      ],
                    ),
                  ),
                ),

                // User's Rank Card (if not in top 10)
                if (provider.userRank != null && 
                    provider.userRank!.rank > 10 && 
                    provider.userRank!.isActive)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.defaultPadding,
                      ),
                      child: Column(
                        children: [
                          _buildUserRankCard(provider.userRank!),
                          const SizedBox(height: 16),
                          _buildSectionDivider('Top Performers'),
                        ],
                      ),
                    ),
                  ),

                // Loading State
                if (provider.isLoading && !provider.hasData)
                  const SliverFillRemaining(
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),

                // Error State
                if (provider.error != null && !provider.hasData)
                  SliverFillRemaining(
                    child: _buildErrorState(provider.error!),
                  ),

                // Empty State
                if (provider.isEmpty)
                  SliverFillRemaining(
                    child: _buildEmptyState(provider),
                  ),

                // Mini Podium (Top 3)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.defaultPadding,
                    ),
                    child: Consumer<LeaderboardProvider>(
                      builder: (context, podiumProvider, child) {
                        if (kDebugMode) {
                          print('DEBUG: Podium Consumer - entries: ${podiumProvider.entries.length}, topPerformers: ${podiumProvider.topPerformers.length}');
                          print('DEBUG: Podium Consumer - isLoading: ${podiumProvider.isLoading}, hasData: ${podiumProvider.hasData}');
                        }
                        return _buildMiniPodium(podiumProvider.topPerformers);
                      },
                    ),
                  ),
                ),

                // Remaining entries (Rank 4+)
                if (provider.entries.length > 3) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppConstants.defaultPadding,
                        16,
                        AppConstants.defaultPadding,
                        8,
                      ),
                      child: _buildSectionDivider('Other Participants'),
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final entry = provider.entries[index + 3]; // Skip top 3
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.defaultPadding,
                            vertical: 4,
                          ),
                          child: _buildLeaderboardTile(entry),
                        );
                      },
                      childCount: provider.entries.length - 3,
                    ),
                  ),
                ],

                // Bottom spacing
                const SliverToBoxAdapter(
                  child: SizedBox(height: 100),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildModeToggle(LeaderboardProvider provider) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
        color: ThemeConstants.muted.withOpacity(0.3),
        border: Border.all(color: ThemeConstants.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildModeButton(
              mode: LeaderboardMode.combined,
              label: 'All Sources',
              icon: LucideIcons.users,
              isSelected: provider.filter.mode == LeaderboardMode.combined,
              onTap: () => provider.switchMode(LeaderboardMode.combined),
            ),
          ),
          Expanded(
            child: _buildModeButton(
              mode: LeaderboardMode.wakatimeOnly,
              label: 'WakaTime Only',
              icon: LucideIcons.activity,
              isSelected: provider.filter.mode == LeaderboardMode.wakatimeOnly,
              onTap: () => provider.switchMode(LeaderboardMode.wakatimeOnly),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeButton({
    required LeaderboardMode mode,
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
          color: isSelected ? ThemeConstants.primary : Colors.transparent,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected 
                  ? ThemeConstants.primaryForeground 
                  : ThemeConstants.mutedForeground,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: ThemeConstants.bodyMedium.copyWith(
                color: isSelected 
                    ? ThemeConstants.primaryForeground 
                    : ThemeConstants.mutedForeground,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeekNavigation(LeaderboardProvider provider) {
    return Row(
      children: [
        IconButton(
          onPressed: () => provider.goToPreviousWeek(),
          icon: const Icon(LucideIcons.chevronLeft),
          style: IconButton.styleFrom(
            backgroundColor: ThemeConstants.secondary.withOpacity(0.5),
            foregroundColor: ThemeConstants.foreground,
          ),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: provider.isCurrentWeek
                  ? ThemeConstants.primary.withOpacity(0.1)
                  : ThemeConstants.muted.withOpacity(0.3),
              borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
              border: Border.all(
                color: provider.isCurrentWeek
                    ? ThemeConstants.primary.withOpacity(0.3)
                    : ThemeConstants.border,
              ),
            ),
            child: Column(
              children: [
                Text(
                  provider.weekRangeString,
                  style: ThemeConstants.titleMedium.copyWith(
                    color: ThemeConstants.foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (provider.isCurrentWeek)
                  Text(
                    'Current Week',
                    style: ThemeConstants.bodySmall.copyWith(
                      color: ThemeConstants.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
        ),
        IconButton(
          onPressed: provider.canGoToNextWeek ? () => provider.goToNextWeek() : null,
          icon: const Icon(LucideIcons.chevronRight),
          style: IconButton.styleFrom(
            backgroundColor: provider.canGoToNextWeek
                ? ThemeConstants.secondary.withOpacity(0.5)
                : ThemeConstants.muted,
            foregroundColor: provider.canGoToNextWeek
                ? ThemeConstants.foreground
                : ThemeConstants.mutedForeground,
          ),
        ),
      ],
    );
  }

  Widget _buildStatsCard(LeaderboardStats stats) {
    return Card(
      elevation: ThemeConstants.cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem(
              icon: LucideIcons.users,
              value: '${stats.totalParticipants}',
              label: 'Participants',
            ),
            _buildStatItem(
              icon: LucideIcons.clock,
              value: stats.formattedTotalTime,
              label: 'Total Time',
            ),
            _buildStatItem(
              icon: LucideIcons.trendingUp,
              value: stats.formattedAverageTime,
              label: 'Average',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Column(
      children: [
        Icon(
          icon,
          color: ThemeConstants.primary,
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: ThemeConstants.titleSmall.copyWith(
            color: ThemeConstants.foreground,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: ThemeConstants.bodySmall.copyWith(
            color: ThemeConstants.mutedForeground,
          ),
        ),
      ],
    );
  }

  Widget _buildUserRankCard(UserRankInfo userRank) {
    return Card(
      elevation: ThemeConstants.cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
        side: BorderSide(
          color: ThemeConstants.primary.withOpacity(0.3),
          width: 2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ThemeConstants.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.user,
                color: ThemeConstants.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your Rank',
                    style: ThemeConstants.bodyMedium.copyWith(
                      color: ThemeConstants.mutedForeground,
                    ),
                  ),
                  Row(
                    children: [
                      Text(
                        userRank.formattedRank,
                        style: ThemeConstants.headlineSmall.copyWith(
                          color: ThemeConstants.foreground,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '• ${userRank.totalTime.inHours}h ${userRank.totalTime.inMinutes % 60}m',
                        style: ThemeConstants.bodyMedium.copyWith(
                          color: ThemeConstants.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Text(
              'Top ${userRank.percentile.toStringAsFixed(0)}%',
              style: ThemeConstants.bodySmall.copyWith(
                color: ThemeConstants.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionDivider(String title) {
    return Row(
      children: [
        Text(
          title,
          style: ThemeConstants.titleMedium.copyWith(
            color: ThemeConstants.foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Divider(
            color: ThemeConstants.border,
            height: 1,
          ),
        ),
      ],
    );
  }

  Widget _buildMiniPodium(List<LeaderboardEntry> topPerformers) {
    if (kDebugMode) {
      print('DEBUG: Podium widget received ${topPerformers.length} performers');
      for (int i = 0; i < topPerformers.length; i++) {
        final entry = topPerformers[i];
        print('  Position ${i + 1}: ${entry.displayName} - ${entry.formattedTime} (${entry.totalMinutes}min)');
      }
    }
    
    if (topPerformers.isEmpty) {
      if (kDebugMode) {
        print('DEBUG: Podium is empty, showing placeholder');
      }
      return _buildEmptyPodium();
    }

    return Container(
      height: 140, // Compact vs current 280px
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Crown row above podium
          _buildCrownRow(topPerformers),
          const SizedBox(height: 8),
          
          // Custom mini podium
          Expanded(
            child: _buildPodiumBases(topPerformers),
          ),
        ],
      ),
    );
  }

  Widget _buildCrownRow(List<LeaderboardEntry> topPerformers) {
    if (kDebugMode) {
      print('DEBUG: Building crown row for ${topPerformers.length} performers');
    }
    
    return Container(
      height: 30,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // 2nd place crown (left)
          Expanded(
            child: Center(
              child: topPerformers.length > 1
                  ? Icon(
                      LucideIcons.crown,
                      color: Colors.grey.shade400,
                      size: 18,
                    )
                  : const SizedBox(width: 18),
            ),
          ),
          
          // 1st place crown (center) - larger
          Expanded(
            child: Center(
              child: topPerformers.isNotEmpty
                  ? Icon(
                      LucideIcons.crown,
                      color: Colors.amber.shade600,
                      size: 24,
                    )
                  : const SizedBox(width: 24),
            ),
          ),
          
          // 3rd place crown (right)
          Expanded(
            child: Center(
              child: topPerformers.length > 2
                  ? Icon(
                      LucideIcons.crown,
                      color: Colors.orange.shade400,
                      size: 16,
                    )
                  : const SizedBox(width: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPodiumBases(List<LeaderboardEntry> topPerformers) {
    const double maxPodiumHeight = 60.0; // Tallest podium (1st place)
    
    return Column(
      children: [
        // User info section (fixed height for consistent layout)
        Container(
          height: 40,
          child: Row(
            children: [
              // 2nd place user info
              Expanded(
                child: _buildUserInfo(
                  topPerformers.length > 1 ? topPerformers[1] : null,
                  position: 2,
                ),
              ),
              const SizedBox(width: 8),
              
              // 1st place user info
              Expanded(
                child: _buildUserInfo(
                  topPerformers.isNotEmpty ? topPerformers[0] : null,
                  position: 1,
                ),
              ),
              const SizedBox(width: 8),
              
              // 3rd place user info
              Expanded(
                child: _buildUserInfo(
                  topPerformers.length > 2 ? topPerformers[2] : null,
                  position: 3,
                ),
              ),
            ],
          ),
        ),
        
        const SizedBox(height: 8),
        
        // Podium bases section (common baseline)
        Container(
          height: maxPodiumHeight,
          child: Row(
            children: [
              // 2nd place base
              Expanded(
                child: _buildPodiumBase(
                  position: 2,
                  height: 45,
                  color: Colors.grey.shade300,
                  textColor: Colors.grey.shade600,
                ),
              ),
              const SizedBox(width: 8),
              
              // 1st place base
              Expanded(
                child: _buildPodiumBase(
                  position: 1,
                  height: 60,
                  color: Colors.amber.shade400,
                  textColor: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              
              // 3rd place base
              Expanded(
                child: _buildPodiumBase(
                  position: 3,
                  height: 35,
                  color: Colors.orange.shade300,
                  textColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUserInfo(LeaderboardEntry? entry, {required int position}) {
    if (kDebugMode) {
      print('DEBUG: Building user info for position $position: ${entry?.displayName ?? 'null'}');
    }
    
    if (entry == null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '---', 
            style: TextStyle(
              fontSize: 9, 
              color: ThemeConstants.mutedForeground.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '---', 
            style: TextStyle(
              fontSize: 8, 
              color: ThemeConstants.mutedForeground.withOpacity(0.5),
            ),
          ),
        ],
      );
    }
    
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // User name
        Text(
          entry.displayName,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w600,
            color: ThemeConstants.foreground,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        
        // Time stat
        Text(
          entry.formattedTime,
          style: TextStyle(
            fontSize: 8,
            color: ThemeConstants.primary,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
  
  Widget _buildEmptyPodium() {
    return Container(
      height: 140,
      padding: const EdgeInsets.all(16),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.trophy,
              size: 48,
              color: ThemeConstants.mutedForeground.withOpacity(0.3),
            ),
            const SizedBox(height: 12),
            Text(
              'No participants yet',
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
  
  Widget _buildPodiumBase({
    required int position,
    required double height,
    required Color color,
    required Color textColor,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(6),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: Text(
              position.toString(),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLeaderboardTile(LeaderboardEntry entry) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: ThemeConstants.muted.withOpacity(0.3),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: Text(
                  '${entry.rank}',
                  style: ThemeConstants.titleSmall.copyWith(
                    color: ThemeConstants.foreground,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            CircleAvatar(
              radius: 20,
              backgroundColor: ThemeConstants.primary.withOpacity(0.1),
              backgroundImage: entry.avatarUrl != null
                  ? NetworkImage(entry.avatarUrl!)
                  : null,
              child: entry.avatarUrl == null
                  ? Text(
                      entry.initials,
                      style: ThemeConstants.bodyMedium.copyWith(
                        color: ThemeConstants.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
          ],
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                entry.displayName,
                style: ThemeConstants.bodyLarge.copyWith(
                  color: ThemeConstants.foreground,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (entry.hasWakaTime)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Icon(
                  LucideIcons.activity,
                  size: 12,
                  color: Colors.green,
                ),
              ),
          ],
        ),
        subtitle: Text(
          '${entry.activeDays} active days',
          style: ThemeConstants.bodySmall.copyWith(
            color: ThemeConstants.mutedForeground,
          ),
        ),
        trailing: Text(
          entry.formattedTime,
          style: ThemeConstants.titleSmall.copyWith(
            color: ThemeConstants.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.alertCircle,
              size: 64,
              color: ThemeConstants.destructive,
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load leaderboard',
              style: ThemeConstants.titleMedium.copyWith(
                color: ThemeConstants.foreground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: ThemeConstants.bodyMedium.copyWith(
                color: ThemeConstants.mutedForeground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _handleRefresh,
              icon: const Icon(LucideIcons.refreshCw),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(LeaderboardProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.trophy,
              size: 64,
              color: ThemeConstants.mutedForeground,
            ),
            const SizedBox(height: 16),
            Text(
              'No activity this week',
              style: ThemeConstants.titleMedium.copyWith(
                color: ThemeConstants.foreground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              provider.isCurrentWeek
                  ? 'Be the first to start tracking your coding time!'
                  : 'No one tracked coding time during this week.',
              style: ThemeConstants.bodyMedium.copyWith(
                color: ThemeConstants.mutedForeground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (provider.isCurrentWeek)
              ElevatedButton.icon(
                onPressed: () {
                  // Navigate to timer or dashboard
                  DefaultTabController.of(context)?.animateTo(0); // Dashboard tab
                },
                icon: const Icon(LucideIcons.play),
                label: const Text('Start Tracking'),
              ),
          ],
        ),
      ),
    );
  }
}