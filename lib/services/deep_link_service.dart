import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:app_links/app_links.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';
import 'wakatime_service.dart';

class DeepLinkService {
  static final DeepLinkService _instance = DeepLinkService._internal();
  factory DeepLinkService() => _instance;
  DeepLinkService._internal();

  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;
  
  // Callback functions for different link types
  Function(String code, String? state)? _wakaTimeCallback;
  Function(Uri uri)? _authCallback;
  Function(String error)? _errorCallback;

  /// Initialize deep link service and start listening for incoming links
  Future<void> initialize() async {
    try {
      // Handle initial link if app was launched from a deep link
      final initialLink = await _appLinks.getInitialLink();
      if (initialLink != null) {
        await _handleDeepLink(initialLink);
      }

      // Listen to ongoing link changes
      _linkSubscription = _appLinks.uriLinkStream.listen(
        (uri) async {
          await _handleDeepLink(uri);
        },
        onError: (err) {
          if (kDebugMode) {
            print('Deep link error: $err');
          }
          _errorCallback?.call('Deep link error: $err');
        },
      );
    } catch (e) {
      if (kDebugMode) {
        print('Failed to initialize deep links: $e');
      }
      _errorCallback?.call('Failed to initialize deep links: $e');
    }
  }

  /// Set callback for WakaTime OAuth flow
  void setWakaTimeCallback(Function(String code, String? state) callback) {
    _wakaTimeCallback = callback;
  }

  /// Set callback for Supabase auth flow
  void setAuthCallback(Function(Uri uri) callback) {
    _authCallback = callback;
  }

  /// Set callback for errors
  void setErrorCallback(Function(String error) callback) {
    _errorCallback = callback;
  }

  /// Handle incoming deep link based on path
  Future<void> _handleDeepLink(Uri uri) async {
    try {
      if (kDebugMode) {
        print('Received deep link: $uri');
      }

      // Parse the URI scheme and path
      if (uri.scheme != 'flow') {
        throw Exception('Invalid URL scheme: ${uri.scheme}');
      }

      switch (uri.host) {
        case 'wakatime-callback':
          await _handleWakaTimeCallback(uri);
          break;
        case 'auth-callback':
          await _handleAuthCallback(uri);
          break;
        default:
          throw Exception('Unknown callback type: ${uri.host}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error handling deep link: $e');
      }
      _errorCallback?.call('Error handling deep link: $e');
    }
  }

  /// Handle WakaTime OAuth callback
  Future<void> _handleWakaTimeCallback(Uri uri) async {
    try {
      // Extract authorization code from query parameters
      final code = uri.queryParameters['code'];
      final error = uri.queryParameters['error'];
      final state = uri.queryParameters['state'];

      if (error != null) {
        throw Exception('WakaTime OAuth error: $error');
      }

      if (code == null) {
        throw Exception('No authorization code received from WakaTime');
      }

      if (kDebugMode) {
        print('WakaTime authorization code received: $code');
        print('State parameter: $state');
      }

      // Call the registered callback with the authorization code and state
      _wakaTimeCallback?.call(code, state);
    } catch (e) {
      if (kDebugMode) {
        print('Error handling WakaTime callback: $e');
      }
      _errorCallback?.call('WakaTime OAuth error: $e');
    }
  }

  /// Handle Supabase auth callback (email confirmation, password reset, etc.)
  Future<void> _handleAuthCallback(Uri uri) async {
    try {
      // Extract relevant parameters
      final accessToken = uri.queryParameters['access_token'];
      final refreshToken = uri.queryParameters['refresh_token'];
      final expiresIn = uri.queryParameters['expires_in'];
      final tokenType = uri.queryParameters['token_type'];
      final type = uri.queryParameters['type'];
      final error = uri.queryParameters['error'];
      final errorDescription = uri.queryParameters['error_description'];

      if (error != null) {
        throw Exception('Supabase auth error: $error - $errorDescription');
      }

      if (kDebugMode) {
        print('Supabase auth callback type: $type');
        print('Access token present: ${accessToken != null}');
        print('Refresh token present: ${refreshToken != null}');
      }

      // Handle different types of auth callbacks
      switch (type) {
        case 'signup':
          await _handleSignupConfirmation(uri);
          break;
        case 'recovery':
          await _handlePasswordRecovery(uri);
          break;
        case 'invite':
          await _handleInviteAcceptance(uri);
          break;
        default:
          // Generic auth callback handling
          await _handleGenericAuth(uri);
      }

      // Call the registered callback
      _authCallback?.call(uri);
    } catch (e) {
      if (kDebugMode) {
        print('Error handling auth callback: $e');
      }
      _errorCallback?.call('Auth callback error: $e');
    }
  }

  /// Handle email signup confirmation
  Future<void> _handleSignupConfirmation(Uri uri) async {
    try {
      // For signup confirmations, Supabase typically handles the session automatically
      // We just need to refresh the current session
      await Supabase.instance.client.auth.refreshSession();
      
      if (kDebugMode) {
        print('Email confirmation processed successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error processing email confirmation: $e');
      }
      throw Exception('Failed to confirm email: $e');
    }
  }

  /// Handle password recovery callback
  Future<void> _handlePasswordRecovery(Uri uri) async {
    try {
      // Extract session data and set it in Supabase
      final accessToken = uri.queryParameters['access_token'];
      final refreshToken = uri.queryParameters['refresh_token'];
      
      if (accessToken != null && refreshToken != null) {
        // Recover the session for password recovery
        await Supabase.instance.client.auth.recoverSession(uri.toString());
        
        if (kDebugMode) {
          print('Password recovery session recovered successfully');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error processing password recovery: $e');
      }
      throw Exception('Failed to process password recovery: $e');
    }
  }

  /// Handle invite acceptance
  Future<void> _handleInviteAcceptance(Uri uri) async {
    try {
      // Similar to password recovery, set the session
      final accessToken = uri.queryParameters['access_token'];
      final refreshToken = uri.queryParameters['refresh_token'];
      
      if (accessToken != null && refreshToken != null) {
        await Supabase.instance.client.auth.recoverSession(uri.toString());
        
        if (kDebugMode) {
          print('Invite acceptance processed successfully');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error processing invite acceptance: $e');
      }
      throw Exception('Failed to process invite: $e');
    }
  }

  /// Handle generic auth callbacks
  Future<void> _handleGenericAuth(Uri uri) async {
    try {
      // For generic auth callbacks, try to set session if tokens are present
      final accessToken = uri.queryParameters['access_token'];
      final refreshToken = uri.queryParameters['refresh_token'];
      
      if (accessToken != null && refreshToken != null) {
        await Supabase.instance.client.auth.recoverSession(uri.toString());
        
        if (kDebugMode) {
          print('Generic auth session recovered successfully');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error processing generic auth: $e');
      }
      throw Exception('Failed to process auth callback: $e');
    }
  }

  /// Dispose of the service and clean up resources
  void dispose() {
    _linkSubscription?.cancel();
    _linkSubscription = null;
    _wakaTimeCallback = null;
    _authCallback = null;
    _errorCallback = null;
  }

  /// Get the redirect URI for WakaTime OAuth
  static String get wakaTimeRedirectUri => 'flow://wakatime-callback';

  /// Get the redirect URI for Supabase auth
  static String get authRedirectUri => 'flow://auth-callback';
}