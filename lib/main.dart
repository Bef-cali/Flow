import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'services/auth_service.dart';
import 'services/auth_provider.dart';
import 'services/timer_provider.dart';
import 'services/goal_provider.dart';
import 'services/deep_link_service.dart';
import 'services/wakatime_service.dart';
import 'services/wakatime_provider.dart';
import 'services/wakatime_sync_service.dart';
import 'services/leaderboard_provider.dart';
import 'services/streak_provider.dart';
import 'services/notification_service.dart';
import 'models/goal_model.dart';
import 'models/local_session_model.dart';
import 'utils/app_router.dart';
import 'constants/theme_constants.dart';
import 'constants/app_constants.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    // Initialize Hive
    await Hive.initFlutter();
    
    // Register Hive adapters
    Hive.registerAdapter(GoalPriorityAdapter());
    Hive.registerAdapter(GoalTimeframeAdapter());
    Hive.registerAdapter(GoalModelAdapter());
    Hive.registerAdapter(LocalSessionModelAdapter());
    
    // Initialize Supabase
    await AuthService.initialize();
    
    // Initialize Deep Link Service
    await DeepLinkService().initialize();
    
    // Initialize WakaTime Service
    await WakaTimeService().initialize();
    
    // Initialize WakaTime Sync Service
    await WakaTimeSyncService().initialize();
    
    // Initialize Notification Service
    await NotificationService().initialize();
    
    runApp(const FlowApp());
  } catch (e) {
    runApp(const FlowApp());
  }
}

class FlowApp extends StatefulWidget {
  const FlowApp({super.key});

  @override
  State<FlowApp> createState() => _FlowAppState();
}

class _FlowAppState extends State<FlowApp> {
  bool _providersConnected = false;

  void _connectProviders(BuildContext context) {
    if (_providersConnected) return;
    
    try {
      final timerProvider = context.read<TimerProvider>();
      final streakProvider = context.read<StreakProvider>();
      
      // Connect timer provider to streak provider for session completion notifications
      timerProvider.setStreakProvider(streakProvider);
      
      // Connect WakaTime sync service to streak provider for sync completion notifications
      WakaTimeSyncService().setStreakProvider(streakProvider);
      
      _providersConnected = true;
      
      if (kDebugMode) {
        print('FlowApp: Provider connections established');
      }
    } catch (e) {
      if (kDebugMode) {
        print('FlowApp: Error connecting providers: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) => AuthProvider(),
        ),
        ChangeNotifierProvider(
          create: (context) => TimerProvider(),
        ),
        ChangeNotifierProvider(
          create: (context) => GoalProvider(),
        ),
        ChangeNotifierProvider(
          create: (context) => WakaTimeProvider(),
        ),
        ChangeNotifierProvider(
          create: (context) => LeaderboardProvider(),
        ),
        ChangeNotifierProvider(
          create: (context) => StreakProvider(),
        ),
      ],
      child: Consumer3<AuthProvider, WakaTimeProvider, StreakProvider>(
        builder: (context, authProvider, wakaTimeProvider, streakProvider, child) {
          // Initialize providers when user is authenticated
          if (authProvider.isAuthenticated) {
            if (!wakaTimeProvider.isConnected) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                wakaTimeProvider.initialize();
              });
            }
            if (!streakProvider.hasData) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                streakProvider.initialize();
              });
            }
            
            // Connect providers once when authenticated
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _connectProviders(context);
            });
          }
          
          return MaterialApp.router(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        
        // Theme Configuration
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: ThemeConstants.fontFamily,
          
          // Color Scheme
          colorScheme: ColorScheme.light(
            primary: ThemeConstants.primary,
            onPrimary: ThemeConstants.primaryForeground,
            secondary: ThemeConstants.secondary,
            onSecondary: ThemeConstants.secondaryForeground,
            surface: ThemeConstants.background,
            onSurface: ThemeConstants.foreground,
            background: ThemeConstants.background,
            onBackground: ThemeConstants.foreground,
            error: ThemeConstants.destructive,
            onError: ThemeConstants.destructiveForeground,
          ),
          
          // App Bar Theme
          appBarTheme: AppBarTheme(
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: const IconThemeData(
              color: ThemeConstants.foreground,
            ),
            titleTextStyle: ThemeConstants.titleLarge.copyWith(
              color: ThemeConstants.foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
          
          // Card Theme
          cardTheme: CardTheme(
            color: ThemeConstants.background,
            elevation: ThemeConstants.cardElevation,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
              side: const BorderSide(color: ThemeConstants.border),
            ),
          ),
          
          // Elevated Button Theme
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: ThemeConstants.primary,
              foregroundColor: ThemeConstants.primaryForeground,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
              ),
              textStyle: ThemeConstants.titleMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          
          // Outlined Button Theme
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: ThemeConstants.foreground,
              side: const BorderSide(color: ThemeConstants.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
              ),
            ),
          ),
          
          // Text Button Theme
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: ThemeConstants.primary,
              textStyle: ThemeConstants.bodyMedium.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          
          // Input Decoration Theme
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: ThemeConstants.background,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
              borderSide: const BorderSide(color: ThemeConstants.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
              borderSide: const BorderSide(color: ThemeConstants.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
              borderSide: const BorderSide(color: ThemeConstants.primary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
              borderSide: const BorderSide(color: ThemeConstants.destructive),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
              borderSide: const BorderSide(color: ThemeConstants.destructive, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            labelStyle: ThemeConstants.bodyMedium.copyWith(
              color: ThemeConstants.mutedForeground,
            ),
            hintStyle: ThemeConstants.bodyMedium.copyWith(
              color: ThemeConstants.mutedForeground,
            ),
          ),
          
          // Checkbox Theme
          checkboxTheme: CheckboxThemeData(
            fillColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return ThemeConstants.primary;
              }
              return Colors.transparent;
            }),
            checkColor: WidgetStateProperty.all(ThemeConstants.primaryForeground),
            side: const BorderSide(color: ThemeConstants.border, width: 2),
          ),
          
          // Bottom Navigation Bar Theme
          bottomNavigationBarTheme: const BottomNavigationBarThemeData(
            backgroundColor: ThemeConstants.background,
            selectedItemColor: ThemeConstants.primary,
            unselectedItemColor: ThemeConstants.mutedForeground,
            type: BottomNavigationBarType.fixed,
            elevation: 0,
          ),
          
          // Scaffold Background Color
          scaffoldBackgroundColor: ThemeConstants.background,
        ),
        
        // Dark Theme (Optional - you can implement this later)
        darkTheme: ThemeData(
          useMaterial3: true,
          fontFamily: ThemeConstants.fontFamily,
          colorScheme: ColorScheme.dark(
            primary: ThemeConstants.darkPrimary,
            onPrimary: ThemeConstants.primaryForeground,
            secondary: ThemeConstants.darkSecondary,
            surface: ThemeConstants.darkBackground,
            onSurface: ThemeConstants.darkForeground,
            background: ThemeConstants.darkBackground,
            onBackground: ThemeConstants.darkForeground,
          ),
          scaffoldBackgroundColor: ThemeConstants.darkBackground,
        ),
        
        // Router Configuration
        routerConfig: AppRouter.createRouter(authProvider),
          );
        },
      ),
    );
  }
}