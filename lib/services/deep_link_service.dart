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
  
  // Store recovery tokens/code temporarily until password update
  String? _recoveryAccessToken;
  String? _recoveryRefreshToken;
  String? _recoveryCode;
  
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

      // Check if this might be a password reset even without explicit type
      final isLikelyPasswordReset = _isLikelyPasswordReset(uri);
      
      // Handle different types of auth callbacks
      switch (type) {
        case 'signup':
          await _handleSignupConfirmation(uri);
          _authCallback?.call(uri);
          break;
        case 'recovery':
          // Explicit password recovery
          await _handlePasswordRecovery(uri);
          break;
        case 'invite':
          await _handleInviteAcceptance(uri);
          _authCallback?.call(uri);
          break;
        default:
          if (isLikelyPasswordReset) {
            // Treat as password recovery even without explicit type
            if (kDebugMode) {
              print('Detected likely password reset without type parameter');
            }
            await _handlePasswordRecovery(uri);
          } else {
            // Generic auth callback - DO NOT auto-recover session
            await _handleGenericAuth(uri);
            _authCallback?.call(uri);
          }
      }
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
      // Extract recovery data WITHOUT recovering session immediately
      final accessToken = uri.queryParameters['access_token'];
      final refreshToken = uri.queryParameters['refresh_token'];
      final code = uri.queryParameters['code'];
      final error = uri.queryParameters['error'];
      final errorDescription = uri.queryParameters['error_description'];
      
      if (error != null) {
        throw Exception('Password recovery error: $error - $errorDescription');
      }
      
      if (accessToken != null && refreshToken != null) {
        // Store tokens for later use during password update (implicit/PKCE flow)
        _recoveryAccessToken = accessToken;
        _recoveryRefreshToken = refreshToken;
        _recoveryCode = null; // Clear any existing code
        
        if (kDebugMode) {
          print('Password recovery tokens stored successfully (token flow)');
          print('Access token length: ${accessToken.length}');
        }
        
      } else if (code != null) {
        // Store authorization code for later exchange (authorization code flow)
        _recoveryCode = code;
        _recoveryAccessToken = null; // Clear any existing tokens
        _recoveryRefreshToken = null;
        
        if (kDebugMode) {
          print('Password recovery code stored successfully (code flow)');
          print('Code: ${code.substring(0, 8)}...');
        }
        
      } else {
        _errorCallback?.call('Missing recovery tokens or code in password reset link');
        return;
      }
      
      // Notify auth callback to set password recovery mode (but don't authenticate yet)
      _authCallback?.call(uri);
      
    } catch (e) {
      if (kDebugMode) {
        print('Error processing password recovery: $e');
      }
      _errorCallback?.call('Failed to process password recovery: $e');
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

  /// Check if URI is likely a password reset based on patterns
  bool _isLikelyPasswordReset(Uri uri) {
    // Check for common password reset indicators
    final code = uri.queryParameters['code'];
    final accessToken = uri.queryParameters['access_token'];
    final refreshToken = uri.queryParameters['refresh_token'];
    
    // If we have tokens but no explicit type, it might be password reset
    if (accessToken != null && refreshToken != null) {
      return true; // Likely password reset with tokens
    }
    
    // If we have an authorization code, it might be password reset
    if (code != null) {
      return true; // Likely password reset with code
    }
    
    return false;
  }

  /// Handle generic auth callbacks (NON-password reset)
  Future<void> _handleGenericAuth(Uri uri) async {
    try {
      if (kDebugMode) {
        print('Handling generic auth callback - NO automatic session recovery');
      }
      
      // DO NOT automatically recover session for generic callbacks
      // This prevents unwanted auto sign-ins
      
    } catch (e) {
      if (kDebugMode) {
        print('Error processing generic auth: $e');
      }
      _errorCallback?.call('Failed to process auth callback: $e');
    }
  }

  /// Get stored recovery data and clear them
  Map<String, String>? consumeRecoveryData() {
    Map<String, String>? data;
    
    if (_recoveryAccessToken != null && _recoveryRefreshToken != null) {
      data = {
        'access_token': _recoveryAccessToken!,
        'refresh_token': _recoveryRefreshToken!,
        'flow_type': 'tokens',
      };
    } else if (_recoveryCode != null) {
      data = {
        'code': _recoveryCode!,
        'flow_type': 'code',
      };
    }
    
    if (data != null) {
      // Clear stored data after consumption
      _recoveryAccessToken = null;
      _recoveryRefreshToken = null;
      _recoveryCode = null;
      
      return data;
    }
    
    return null;
  }
  
  /// Check if recovery data is available
  bool get hasRecoveryData => 
      (_recoveryAccessToken != null && _recoveryRefreshToken != null) || 
      _recoveryCode != null;

  /// Dispose of the service and clean up resources
  void dispose() {
    _linkSubscription?.cancel();
    _linkSubscription = null;
    _wakaTimeCallback = null;
    _authCallback = null;
    _errorCallback = null;
    _recoveryAccessToken = null;
    _recoveryRefreshToken = null;
    _recoveryCode = null;
  }

  /// Get the redirect URI for WakaTime OAuth
  static String get wakaTimeRedirectUri => 'flow://wakatime-callback';

  /// Get the redirect URI for Supabase auth
  static String get authRedirectUri => 'flow://auth-callback';
}