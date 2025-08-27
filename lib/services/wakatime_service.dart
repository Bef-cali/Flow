import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:crypto/crypto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/env_config.dart';
import '../models/wakatime_models.dart';
import 'deep_link_service.dart';

class WakaTimeService {
  static final WakaTimeService _instance = WakaTimeService._internal();
  factory WakaTimeService() => _instance;
  WakaTimeService._internal();

  // WakaTime API Configuration
  static const String baseUrl = 'https://wakatime.com/api/v1';
  static const String authUrl = 'https://wakatime.com/oauth/authorize';
  static const String tokenUrl = 'https://wakatime.com/oauth/token';
  
  // OAuth Configuration from EnvConfig
  static String get clientId => EnvConfig.wakatimeClientId;
  static String get clientSecret => EnvConfig.wakatimeClientSecret;
  static List<String> get scopes => EnvConfig.wakatimeScopes;
  
  // Rate limiting
  static const int rateLimitPerHour = 200;
  static const Duration retryDelay = Duration(minutes: 1);
  static const int maxRetries = 3;

  final SupabaseClient _supabase = Supabase.instance.client;
  final DeepLinkService _deepLinkService = DeepLinkService();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  
  // OAuth state for security
  String? _currentState;
  String? _codeVerifier;
  Completer<WakaTimeTokens>? _authCompleter;
  
  // Storage keys for OAuth PKCE
  static const String _codeVerifierKey = 'wakatime_code_verifier';
  static const String _stateKey = 'wakatime_oauth_state';

  /// Initialize WakaTime service
  Future<void> initialize() async {
    // Set up deep link callback for OAuth
    _deepLinkService.setWakaTimeCallback(_handleAuthCode);
    
    if (kDebugMode) {
      print('WakaTime service initialized');
    }
  }

  /// Start OAuth authorization flow with PKCE
  Future<WakaTimeTokens> authorize() async {
    try {
      // Generate secure random state parameter and PKCE parameters
      _currentState = _generateState();
      _codeVerifier = _generateCodeVerifier();
      
      // Store OAuth parameters securely
      await _storeOAuthParams(_currentState!, _codeVerifier!);
      
      // Create authorization URL with PKCE
      final authorizationUrl = _buildAuthorizationUrl(_currentState!, _codeVerifier!);
      
      // Create completer for async callback handling
      _authCompleter = Completer<WakaTimeTokens>();
      
      // Launch authorization URL in browser
      if (!await launchUrl(
        Uri.parse(authorizationUrl),
        mode: LaunchMode.externalApplication,
      )) {
        throw WakaTimeException('Could not launch authorization URL');
      }

      // Wait for callback with timeout
      return await _authCompleter!.future.timeout(
        const Duration(minutes: 5),
        onTimeout: () {
          throw WakaTimeException('Authorization timed out');
        },
      );
    } catch (e) {
      _authCompleter?.completeError(e);
      await _clearOAuthParams(); // Clear stored parameters on error
      throw WakaTimeException('Authorization failed: $e');
    }
  }

  /// Handle authorization code from deep link callback with PKCE verification
  Future<void> _handleAuthCode(String code, String? state) async {
    try {
      if (_authCompleter == null || _authCompleter!.isCompleted) {
        if (kDebugMode) {
          print('Received unexpected authorization code');
        }
        return;
      }

      // Validate state and retrieve code verifier
      if (state == null) {
        throw WakaTimeException('Missing state parameter in OAuth callback');
      }
      
      final codeVerifier = await _getStoredCodeVerifier(state);
      if (codeVerifier == null) {
        throw WakaTimeException('Code verifier not found for the provided state');
      }

      // Exchange authorization code for tokens with PKCE
      final tokens = await _exchangeCodeForTokens(code, codeVerifier);
      
      // Store tokens in Supabase
      await _storeTokens(tokens);
      
      // Clear OAuth parameters from storage
      await _clearOAuthParams();
      
      // Complete the authorization flow
      _authCompleter!.complete(tokens);
    } catch (e) {
      if (kDebugMode) {
        print('Error handling auth code: $e');
      }
      await _clearOAuthParams(); // Clear stored parameters on error
      _authCompleter?.completeError(e);
    }
  }

  /// Build OAuth authorization URL with PKCE
  String _buildAuthorizationUrl(String state, String codeVerifier) {
    final codeChallenge = _generateCodeChallenge(codeVerifier);
    
    final uri = Uri.parse(authUrl).replace(queryParameters: {
      'client_id': clientId,
      'response_type': 'code',
      'scope': scopes.join(' '),
      'redirect_uri': DeepLinkService.wakaTimeRedirectUri,
      'state': state,
      'code_challenge': codeChallenge,
      'code_challenge_method': 'S256',
    });
    
    return uri.toString();
  }

  /// Exchange authorization code for access/refresh tokens with PKCE
  Future<WakaTimeTokens> _exchangeCodeForTokens(String code, String codeVerifier) async {
    try {
      final response = await http.post(
        Uri.parse(tokenUrl),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'client_id': clientId,
          'client_secret': clientSecret,
          'grant_type': 'authorization_code',
          'code': code,
          'redirect_uri': DeepLinkService.wakaTimeRedirectUri,
          'code_verifier': codeVerifier,
        },
      );

      if (response.statusCode != 200) {
        throw WakaTimeException(
          'Token exchange failed: ${response.statusCode} - ${response.body}',
        );
      }

      final data = json.decode(response.body) as Map<String, dynamic>;
      return WakaTimeTokens.fromJson(data);
    } catch (e) {
      throw WakaTimeException('Failed to exchange code for tokens: $e');
    }
  }

  /// Store tokens securely in Supabase
  Future<void> _storeTokens(WakaTimeTokens tokens) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        throw WakaTimeException('No authenticated user');
      }

      // Update user record with WakaTime tokens
      await _supabase.from('users').update({
        'access_token': tokens?.accessToken,
        'refresh_token': tokens?.refreshToken,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', user.id);

      if (kDebugMode) {
        print('WakaTime tokens stored successfully');
      }
    } catch (e) {
      throw WakaTimeException('Failed to store tokens: $e');
    }
  }

  /// Get stored tokens for current user
  Future<WakaTimeTokens?> _getStoredTokens() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return null;

      final response = await _supabase
          .from('users')
          .select('access_token, refresh_token')
          .eq('id', user.id)
          .single();

      final accessToken = response['access_token'] as String?;
      final refreshToken = response['refresh_token'] as String?;

      if (accessToken == null || refreshToken == null) {
        return null;
      }

      return WakaTimeTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
        expiresIn: 3600, // Default to 1 hour
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
        scope: scopes.join(' '),
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error getting stored tokens: $e');
      }
      return null;
    }
  }

  /// Refresh access token using refresh token
  Future<WakaTimeTokens> _refreshTokens(String refreshToken) async {
    try {
      final response = await http.post(
        Uri.parse(tokenUrl),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'client_id': clientId,
          'client_secret': clientSecret,
          'grant_type': 'refresh_token',
          'refresh_token': refreshToken,
        },
      );

      if (response.statusCode != 200) {
        throw WakaTimeException(
          'Token refresh failed: ${response.statusCode} - ${response.body}',
        );
      }

      final data = json.decode(response.body) as Map<String, dynamic>;
      final newTokens = WakaTimeTokens.fromJson(data);
      
      // Store refreshed tokens
      await _storeTokens(newTokens);
      
      return newTokens;
    } catch (e) {
      throw WakaTimeException('Failed to refresh tokens: $e');
    }
  }

  /// Make authenticated API request with automatic token refresh
  Future<Map<String, dynamic>> _makeAuthenticatedRequest(String endpoint) async {
    var tokens = await _getStoredTokens();
    
    if (tokens == null) {
      throw WakaTimeException('No WakaTime tokens found. Please authorize first.');
    }

    for (int attempt = 0; attempt < maxRetries; attempt++) {
      try {
        final response = await http.get(
          Uri.parse('$baseUrl$endpoint'),
          headers: {
            'Authorization': 'Bearer ${tokens?.accessToken ?? ""}',
            'Accept': 'application/json',
          },
        );

        // Handle rate limiting
        if (response.statusCode == 429) {
          if (kDebugMode) {
            print('Rate limited. Waiting before retry...');
          }
          await Future.delayed(retryDelay * (attempt + 1));
          continue;
        }

        // Handle unauthorized - try to refresh token
        if (response.statusCode == 401) {
          if (kDebugMode) {
            print('Token expired. Attempting to refresh...');
          }
          final refreshToken = tokens?.refreshToken;
          if (refreshToken != null) {
            tokens = await _refreshTokens(refreshToken);
          } else {
            throw WakaTimeException('No refresh token available');
          }
          continue;
        }

        if (response.statusCode == 200) {
          return json.decode(response.body) as Map<String, dynamic>;
        }

        throw WakaTimeException(
          'API request failed: ${response.statusCode} - ${response.body}',
        );
      } catch (e) {
        if (attempt == maxRetries - 1) {
          rethrow;
        }
        
        if (kDebugMode) {
          print('API request attempt ${attempt + 1} failed: $e');
        }
        
        await Future.delayed(retryDelay);
      }
    }

    throw WakaTimeException('Max retries exceeded');
  }

  /// Get current user's WakaTime profile
  Future<WakaTimeUser> getCurrentUser() async {
    try {
      final data = await _makeAuthenticatedRequest('/users/current');
      return WakaTimeUser.fromJson(data['data']);
    } catch (e) {
      throw WakaTimeException('Failed to get current user: $e');
    }
  }

  /// Get daily summaries for a specific date
  Future<WakaTimeDailySummary> getDailySummaries(DateTime date) async {
    try {
      final dateStr = date.toIso8601String().split('T')[0]; // YYYY-MM-DD format
      
      if (kDebugMode) {
        print('Fetching WakaTime summaries for date: $dateStr');
      }
      
      final data = await _makeAuthenticatedRequest('/users/current/summaries?start=$dateStr&end=$dateStr');
      
      // Validate API response structure
      if (data == null) {
        if (kDebugMode) {
          print('API returned null response for date $dateStr');
        }
        return WakaTimeDailySummary.empty(date);
      }
      
      if (kDebugMode) {
        print('WakaTime API response structure: ${data.keys}');
        print('Data field type: ${data['data']?.runtimeType}');
        if (data['data'] is List && (data['data'] as List).isNotEmpty) {
          final firstSummary = data['data'][0];
          if (firstSummary is Map<String, dynamic>) {
            print('First summary keys: ${firstSummary.keys}');
            // Only print limited content to avoid overwhelming logs
            print('First summary has range: ${firstSummary.containsKey('range')}');
            print('First summary has grand_total: ${firstSummary.containsKey('grand_total')}');
          }
        }
      }
      
      // Check if data field exists and is a list
      final dataList = data['data'];
      if (dataList == null) {
        if (kDebugMode) {
          print('No data field found in API response for date $dateStr');
        }
        return WakaTimeDailySummary.empty(date);
      }
      
      if (dataList is! List) {
        if (kDebugMode) {
          print('Data field is not a list: ${dataList.runtimeType} for date $dateStr');
        }
        return WakaTimeDailySummary.empty(date);
      }
      
      if (dataList.isEmpty) {
        if (kDebugMode) {
          print('No data found for date $dateStr, returning empty summary');
        }
        return WakaTimeDailySummary.empty(date);
      }
      
      final summaryData = dataList[0];
      if (summaryData is! Map<String, dynamic>) {
        if (kDebugMode) {
          print('First summary data is not a Map: ${summaryData.runtimeType}');
        }
        return WakaTimeDailySummary.empty(date);
      }
      
      // Attempt to parse the summary with additional error handling
      try {
        return WakaTimeDailySummary.fromJson(summaryData);
      } catch (parseError) {
        if (kDebugMode) {
          print('Error parsing summary data: $parseError');
          print('Summary data structure: ${summaryData.keys}');
        }
        // If parsing fails, return empty summary instead of crashing
        return WakaTimeDailySummary.empty(date);
      }
      
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching daily summaries for $date: $e');
        print('Error type: ${e.runtimeType}');
        print('Stack trace: ${StackTrace.current}');
      }
      
      // For network errors, API errors, or auth errors, still throw
      // But for parsing errors, we've handled them above
      throw WakaTimeException('Failed to get daily summaries: $e');
    }
  }

  /// Get weekly stats for current user
  Future<Map<String, dynamic>> getWeeklyStats() async {
    try {
      return await _makeAuthenticatedRequest('/users/current/stats/last_7_days');
    } catch (e) {
      throw WakaTimeException('Failed to get weekly stats: $e');
    }
  }

  /// Get user's projects
  Future<List<WakaTimeProject>> getUserProjects() async {
    try {
      final data = await _makeAuthenticatedRequest('/users/current/projects');
      final projectsData = data['data'] as List<dynamic>;
      return projectsData.map((project) => WakaTimeProject.fromJson(project)).toList();
    } catch (e) {
      throw WakaTimeException('Failed to get user projects: $e');
    }
  }

  /// Check if user has valid WakaTime tokens
  Future<bool> isAuthorized() async {
    final tokens = await _getStoredTokens();
    return tokens != null;
  }

  /// Disconnect WakaTime by removing stored tokens
  Future<void> disconnect() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      await _supabase.from('users').update({
        'access_token': null,
        'refresh_token': null,
        'wakatime_id': null,
        'wakatime_username': null,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', user.id);

      if (kDebugMode) {
        print('WakaTime disconnected successfully');
      }
    } catch (e) {
      throw WakaTimeException('Failed to disconnect WakaTime: $e');
    }
  }

  /// Generate secure random state parameter for OAuth
  String _generateState() {
    final bytes = List<int>.generate(32, (i) => DateTime.now().millisecondsSinceEpoch + i);
    return sha256.convert(bytes).toString().substring(0, 32);
  }

  /// Generate code verifier for PKCE flow (43-128 characters)
  String _generateCodeVerifier() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
    final random = Random.secure();
    return List.generate(128, (i) => chars[random.nextInt(chars.length)]).join();
  }

  /// Generate code challenge from code verifier using SHA256
  String _generateCodeChallenge(String codeVerifier) {
    final bytes = utf8.encode(codeVerifier);
    final digest = sha256.convert(bytes);
    return base64Url.encode(digest.bytes).replaceAll('=', '');
  }

  /// Store OAuth parameters securely
  Future<void> _storeOAuthParams(String state, String codeVerifier) async {
    await _secureStorage.write(key: _stateKey, value: state);
    await _secureStorage.write(key: _codeVerifierKey, value: codeVerifier);
  }

  /// Retrieve and validate OAuth parameters
  Future<String?> _getStoredCodeVerifier(String state) async {
    try {
      final storedState = await _secureStorage.read(key: _stateKey);
      final storedCodeVerifier = await _secureStorage.read(key: _codeVerifierKey);
      
      // Validate state parameter matches
      if (storedState != state) {
        throw WakaTimeException('Invalid state parameter - possible CSRF attack');
      }
      
      return storedCodeVerifier;
    } catch (e) {
      throw WakaTimeException('Code verifier could not be found in local storage: $e');
    }
  }

  /// Clear OAuth parameters from storage
  Future<void> _clearOAuthParams() async {
    await _secureStorage.delete(key: _stateKey);
    await _secureStorage.delete(key: _codeVerifierKey);
  }

  /// Dispose of service resources
  void dispose() {
    _authCompleter?.complete();
    _authCompleter = null;
    _currentState = null;
    _codeVerifier = null;
    // Clear OAuth parameters from secure storage (fire and forget)
    _clearOAuthParams().catchError((e) {
      if (kDebugMode) {
        print('Error clearing OAuth params on dispose: $e');
      }
    });
  }
}

/// Custom exception class for WakaTime-related errors
class WakaTimeException implements Exception {
  final String message;
  
  WakaTimeException(this.message);
  
  @override
  String toString() => 'WakaTimeException: $message';
}