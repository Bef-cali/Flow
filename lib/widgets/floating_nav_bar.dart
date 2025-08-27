import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../constants/theme_constants.dart';

class FloatingNavBar extends StatefulWidget {
  final int selectedIndex;
  final Function(int) onTap;

  const FloatingNavBar({
    super.key,
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  State<FloatingNavBar> createState() => FloatingNavBarState();
}

class FloatingNavBarState extends State<FloatingNavBar>
    with TickerProviderStateMixin {
  bool _isNavBarVisible = true;
  double _lastScrollOffset = 0.0;
  Timer? _autoShowTimer;
  Timer? _debounceTimer;
  late AnimationController _navBarAnimationController;
  bool _isAnimating = false;

  @override
  void initState() {
    super.initState();
    _navBarAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _navBarAnimationController.forward(); // Start visible
  }

  @override
  void dispose() {
    _navBarAnimationController.dispose();
    _autoShowTimer?.cancel();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void handleScroll(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification) {
      final currentOffset = notification.metrics.pixels;
      final delta = currentOffset - _lastScrollOffset;

      // Only react to significant scroll movements (reduced to 2px)
      if (delta.abs() < 2) return;

      // Debounce rapid scroll events
      _debounceTimer?.cancel();
      _debounceTimer = Timer(const Duration(milliseconds: 50), () {
        if (!mounted) return;

        bool shouldShowNavBar = _isNavBarVisible;

        // Always show at top of page
        if (currentOffset <= 10) {
          shouldShowNavBar = true;
        }
        // Hide when scrolling down, show when scrolling up
        else if (delta > 0 && _isNavBarVisible && !_isAnimating) {
          // Scrolling down - hide navbar
          shouldShowNavBar = false;
        } else if (delta < 0 && !_isNavBarVisible && !_isAnimating) {
          // Scrolling up - show navbar
          shouldShowNavBar = true;
        }

        // Only update if state actually needs to change
        if (shouldShowNavBar != _isNavBarVisible && !_isAnimating) {
          _updateNavBarVisibility(shouldShowNavBar);
        }
      });

      _lastScrollOffset = currentOffset;

      // Auto-show navbar after user stops scrolling (increased to 6 seconds)
      _autoShowTimer?.cancel();
      _autoShowTimer = Timer(const Duration(seconds: 6), () {
        if (!_isNavBarVisible && mounted && !_isAnimating) {
          _updateNavBarVisibility(true);
        }
      });
    }
  }

  void _updateNavBarVisibility(bool shouldShow) {
    if (_isAnimating || _isNavBarVisible == shouldShow) return;

    setState(() {
      _isNavBarVisible = shouldShow;
      _isAnimating = true;
    });

    if (_isNavBarVisible) {
      _navBarAnimationController.forward().then((_) {
        if (mounted) {
          setState(() {
            _isAnimating = false;
          });
        }
      });
    } else {
      _navBarAnimationController.reverse().then((_) {
        if (mounted) {
          setState(() {
            _isAnimating = false;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _navBarAnimationController,
      builder: (context, child) {
        return Positioned(
          bottom: 16 - (80 * (1 - _navBarAnimationController.value)),
          left: 24,
          right: 24,
          child: Opacity(
            opacity: _navBarAnimationController.value,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: ThemeConstants.background,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: ThemeConstants.border.withOpacity(0.2),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: ThemeConstants.foreground.withOpacity(0.12),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                  BoxShadow(
                    color: ThemeConstants.foreground.withOpacity(0.08),
                    blurRadius: 48,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildNavItem(0, LucideIcons.home, "Home"),
                  _buildNavItem(1, LucideIcons.target, "Goals"),
                  _buildNavItem(2, LucideIcons.trophy, "Leaderboard"),
                  _buildNavItem(3, LucideIcons.flame, "Streaks"),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = widget.selectedIndex == index;
    
    return Expanded(
      child: GestureDetector(
        onTap: () => widget.onTap(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected 
                ? ThemeConstants.primary.withOpacity(0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isSelected 
                      ? ThemeConstants.primary.withOpacity(0.1)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: isSelected 
                      ? ThemeConstants.primary
                      : ThemeConstants.mutedForeground,
                  size: 22,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: isSelected 
                      ? ThemeConstants.primary
                      : ThemeConstants.mutedForeground,
                  fontSize: 9,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  fontFamily: ThemeConstants.fontFamily,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}