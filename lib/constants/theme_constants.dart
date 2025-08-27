import 'package:flutter/material.dart';

class ThemeConstants {
  // Primary Colors (from appTheme.css)
  static const Color primary = Color(0xFFc96442);
  static const Color primaryForeground = Color(0xFFffffff);
  static const Color background = Color(0xFFfaf9f5);
  static const Color foreground = Color(0xFF3d3929);
  
  // Supporting Colors
  static const Color secondary = Color(0xFFe9e6dc);
  static const Color secondaryForeground = Color(0xFF535146);
  static const Color muted = Color(0xFFede9de);
  static const Color mutedForeground = Color(0xFF83827d);
  static const Color accent = Color(0xFFe9e6dc);
  static const Color accentForeground = Color(0xFF28261b);
  static const Color destructive = Color(0xFF141413);
  static const Color destructiveForeground = Color(0xFFffffff);
  static const Color border = Color(0xFFdad9d4);
  static const Color input = Color(0xFFb4b2a7);
  static const Color ring = Color(0xFFc96442);
  
  // Dark Mode Colors
  static const Color darkBackground = Color(0xFF262624);
  static const Color darkForeground = Color(0xFFc3c0b6);
  static const Color darkCard = Color(0xFF262624);
  static const Color darkCardForeground = Color(0xFFfaf9f5);
  static const Color darkPrimary = Color(0xFFd97757);
  static const Color darkSecondary = Color(0xFFfaf9f5);
  static const Color darkMuted = Color(0xFF1b1b19);
  static const Color darkBorder = Color(0xFF3e3e38);
  static const Color darkInput = Color(0xFF52514a);
  
  // Chart Colors
  static const Color chart1 = Color(0xFFb05730);
  static const Color chart2 = Color(0xFF9c87f5);
  static const Color chart3 = Color(0xFFded8c4);
  static const Color chart4 = Color(0xFFdbd3f0);
  static const Color chart5 = Color(0xFFb4552d);
  
  // Typography
  static const String fontFamily = 'Belanosima';
  static const String fallbackFont = 'sans-serif';
  
  // Spacing & Sizing
  static const double baseSpacing = 4.0; // 0.25rem equivalent
  static const double defaultRadius = 8.0; // 0.5rem
  static const double radiusSm = 4.0;
  static const double radiusMd = 6.0;
  static const double radiusLg = 8.0;
  static const double radiusXl = 12.0;
  
  // Card & Component Properties
  static const double cardElevation = 2.0;
  
  // Text Styles
  static const TextStyle headlineLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.bold,
    color: foreground,
  );
  
  static const TextStyle headlineMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: foreground,
  );
  
  static const TextStyle headlineSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: foreground,
  );
  
  static const TextStyle titleLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: foreground,
  );
  
  static const TextStyle titleMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: foreground,
  );
  
  static const TextStyle titleSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: foreground,
  );
  
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: foreground,
  );
  
  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: foreground,
  );
  
  static const TextStyle bodySmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: foreground,
  );
  
  static const TextStyle labelLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: foreground,
  );
  
  static const TextStyle labelMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: foreground,
  );
  
  static const TextStyle labelSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 10,
    fontWeight: FontWeight.w500,
    color: foreground,
  );
}