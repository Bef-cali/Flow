import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user_model.dart';
import '../models/register_request.dart';
import '../constants/env_config.dart';
import '../constants/app_constants.dart';
import 'deep_link_service.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  // Initialize Supabase (call this in main.dart)
  static Future<void> initialize() async {
    if (!EnvConfig.isSupabaseConfigured) {
      throw Exception('Supabase is not properly configured. Please check env_config.dart');
    }

    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      anonKey: EnvConfig.supabaseAnonKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
  }

  // Get current user session
  Session? get currentSession => _supabase.auth.currentSession;
  User? get currentUser => _supabase.auth.currentUser;
  bool get isAuthenticated => currentSession != null;
  bool get isSupabaseConfigured => EnvConfig.isSupabaseConfigured;

  // Stream of authentication state changes
  Stream<AuthState> get authStateChanges => 
      _supabase.auth.onAuthStateChange;

  // Register new user
  Future<UserModel> register(RegisterRequest request) async {
    try {
      // Validate request
      if (!request.isValid) {
        throw AuthException(request.validationErrors.join(', '));
      }

      // Sign up user with Supabase Auth with user metadata and redirect URL
      final AuthResponse authResponse = await _supabase.auth.signUp(
        email: request.email,
        password: request.password,
        data: {
          'full_name': request.name,
          'display_name': request.name,
        },
        emailRedirectTo: 'flow://auth-callback',
      );

      if (authResponse.user == null) {
        throw AuthException('Failed to create user account');
      }

      final user = authResponse.user!;

      // Create user profile in our Users table
      final userProfile = {
        'id': user.id,
        'email': request.email,
        'name': request.name,
        'avatar_url': request.avatarUrl,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      try {
        await _supabase.from('users').insert(userProfile);
      } catch (e) {
        try {
          await _supabase.auth.signOut();
        } catch (cleanupError) {
          // Silent cleanup failure
        }
        throw AuthException('Failed to create user profile: ${e.toString()}');
      }

      // Store user data securely
      await _storeUserData(user.id, authResponse.session);

      // Return UserModel
      return UserModel(
        id: user.id,
        email: request.email,
        name: request.name,
        avatarUrl: request.avatarUrl,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    } on AuthException catch (e) {
      throw AuthException(e.message);
    } catch (e) {
      throw AuthException('Registration failed: ${e.toString()}');
    }
  }

  // Login user
  Future<UserModel> login(LoginRequest request) async {
    try {
      // Validate request
      if (!request.isValid) {
        throw AuthException(request.validationErrors.join(', '));
      }

      // Sign in with Supabase Auth
      final AuthResponse authResponse = await _supabase.auth.signInWithPassword(
        email: request.email,
        password: request.password,
      );

      if (authResponse.user == null) {
        throw AuthException('Login failed - invalid credentials');
      }

      final user = authResponse.user!;

      final profileResponse = await _supabase
          .from('users')
          .select()
          .eq('id', user.id)
          .single();

      // Store user data securely
      await _storeUserData(user.id, authResponse.session);

      // Return UserModel
      return UserModel.fromJson(profileResponse);
    } on AuthException catch (e) {
      throw AuthException(e.message);
    } catch (e) {
      throw AuthException('Login failed: ${e.toString()}');
    }
  }

  // Logout user
  Future<void> logout() async {
    try {
      await _supabase.auth.signOut();
      await _clearUserData();
    } catch (e) {
      throw AuthException('Logout failed: ${e.toString()}');
    }
  }

  // Get current user profile
  Future<UserModel?> getCurrentUserProfile() async {
    try {
      final user = currentUser;
      if (user == null) return null;

      final profileResponse = await _supabase
          .from('users')
          .select()
          .eq('id', user.id)
          .single();

      return UserModel.fromJson(profileResponse);
    } catch (e) {
      final user = currentUser;
      if (user != null && user.email != null) {
        try {
          // Prioritize display_name, then full_name, then fallback to email prefix
          final displayName = user.userMetadata?['display_name'] ?? 
                             user.userMetadata?['full_name'] ?? 
                             user.email!.split('@')[0];
          
          final userProfile = {
            'id': user.id,
            'email': user.email!,
            'name': displayName,
            'avatar_url': user.userMetadata?['avatar_url'],
            'created_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          };

          await _supabase.from('users').insert(userProfile);
          
          return UserModel(
            id: user.id,
            email: user.email!,
            name: displayName as String,
            avatarUrl: userProfile['avatar_url'] as String?,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );
        } catch (createError) {
          // Silent failure
        }
      }
      return null;
    }
  }

  // Update user profile
  Future<UserModel> updateProfile({
    String? name,
    String? avatarUrl,
  }) async {
    try {
      final user = currentUser;
      if (user == null) {
        throw AuthException('No authenticated user');
      }

      final updateData = <String, dynamic>{
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (name != null) updateData['name'] = name;
      if (avatarUrl != null) updateData['avatar_url'] = avatarUrl;

      final updatedProfile = await _supabase
          .from('users')
          .update(updateData)
          .eq('id', user.id)
          .select()
          .single();

      // Also update Supabase Auth user metadata if name is being changed
      if (name != null) {
        try {
          await _supabase.auth.updateUser(
            UserAttributes(
              data: {
                'full_name': name,
                'display_name': name,
              },
            ),
          );
        } catch (metadataError) {
          // Continue even if metadata update fails
        }
      }

      return UserModel.fromJson(updatedProfile);
    } catch (e) {
      throw AuthException('Profile update failed: ${e.toString()}');
    }
  }

  // Reset password with custom redirect URL
  Future<void> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(
        email,
        redirectTo: 'flow://auth-callback',
      );
    } catch (e) {
      throw AuthException('Password reset failed: ${e.toString()}');
    }
  }
  
  // Resend email confirmation with custom redirect URL
  Future<void> resendEmailConfirmation(String email) async {
    try {
      await _supabase.auth.resend(
        type: OtpType.signup,
        email: email,
      );
    } catch (e) {
      throw AuthException('Failed to resend email confirmation: ${e.toString()}');
    }
  }

  // Upload avatar image
  Future<String> uploadAvatar(String filePath, String userId) async {
    try {
      final fileName = 'avatar_${userId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      
      await _supabase.storage
          .from('avatars')
          .upload(fileName, File(filePath));

      final publicUrl = _supabase.storage
          .from('avatars')
          .getPublicUrl(fileName);

      return publicUrl;
    } catch (e) {
      throw AuthException('Avatar upload failed: ${e.toString()}');
    }
  }

  // Private helper methods
  Future<void> _storeUserData(String userId, Session? session) async {
    await _secureStorage.write(
      key: AppConstants.userIdKey,
      value: userId,
    );
    
    if (session?.accessToken != null) {
      await _secureStorage.write(
        key: AppConstants.userTokenKey,
        value: session!.accessToken,
      );
    }
  }

  Future<void> _clearUserData() async {
    await _secureStorage.delete(key: AppConstants.userIdKey);
    await _secureStorage.delete(key: AppConstants.userTokenKey);
    await _secureStorage.delete(key: AppConstants.userProfileKey);
  }

  // Check if user session is valid
  Future<bool> isSessionValid() async {
    try {
      final session = currentSession;
      if (session == null) return false;
      
      final expiresAt = session.expiresAt;
      if (expiresAt != null) {
        final expirationTime = DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000);
        if (DateTime.now().isAfter(expirationTime)) {
          return false;
        }
      }
      
      return currentUser != null;
      
    } catch (e) {
      return false;
    }
  }

  // Update password after recovery using stored tokens or code
  Future<void> updatePassword(String newPassword) async {
    try {
      final deepLinkService = DeepLinkService();
      
      // Check if we have recovery data stored
      final recoveryData = deepLinkService.consumeRecoveryData();
      
      if (recoveryData != null) {
        final flowType = recoveryData['flow_type'];
        
        if (flowType == 'tokens') {
          // Handle implicit/PKCE flow with tokens
          await _handleTokenFlow(recoveryData, newPassword);
          
        } else if (flowType == 'code') {
          // Handle authorization code flow
          await _handleCodeFlow(recoveryData, newPassword);
          
        } else {
          throw AuthException('Unknown recovery flow type: $flowType');
        }
        
      } else {
        // Fallback: try updating password if user already has a session
        await _handleFallbackPasswordUpdate(newPassword);
      }
      
    } catch (e) {
      throw AuthException('Password update failed: ${e.toString()}');
    }
  }
  
  // Handle token-based recovery flow
  Future<void> _handleTokenFlow(Map<String, String> recoveryData, String newPassword) async {
    final accessToken = recoveryData['access_token']!;
    final refreshToken = recoveryData['refresh_token']!;
    
    // Construct recovery URL with tokens
    final recoveryUrl = 'flow://auth-callback?access_token=$accessToken&refresh_token=$refreshToken&type=recovery';
    
    // Recover session first
    final sessionResponse = await _supabase.auth.recoverSession(recoveryUrl);
    
    if (sessionResponse.session == null) {
      throw AuthException('Failed to recover session from tokens');
    }
    
    // Update password with recovered session
    await _updatePasswordWithCurrentSession(newPassword);
  }
  
  // Handle authorization code flow - simplified approach
  Future<void> _handleCodeFlow(Map<String, String> recoveryData, String newPassword) async {
    final code = recoveryData['code']!;
    
    if (kDebugMode) {
      print('Processing authorization code flow without session recovery');
      print('Code: ${code.substring(0, 8)}...');
    }
    
    // Don't try to recover session with the code - this causes format errors
    // Instead, just update the password directly since the user is in recovery mode
    // The session will be created when the password is updated
    try {
      final response = await _supabase.auth.updateUser(
        UserAttributes(
          password: newPassword,
        ),
      );
      
      // If successful, store user data
      final session = currentSession;
      if (response.user != null && session != null) {
        await _storeUserData(response.user!.id, session);
      }
      
      if (kDebugMode) {
        print('Password updated successfully without session recovery');
      }
      
    } catch (e) {
      throw AuthException('Failed to update password: $e');
    }
  }
  
  // Handle fallback password update
  Future<void> _handleFallbackPasswordUpdate(String newPassword) async {
    final session = currentSession;
    if (session == null) {
      throw AuthException('No recovery data or valid session available for password update');
    }
    
    await _updatePasswordWithCurrentSession(newPassword);
  }
  
  // Update password with current session
  Future<void> _updatePasswordWithCurrentSession(String newPassword) async {
    final response = await _supabase.auth.updateUser(
      UserAttributes(
        password: newPassword,
      ),
    );
    
    // Store user data with the current session
    final session = currentSession;
    if (response.user != null && session != null) {
      await _storeUserData(response.user!.id, session);
    }
  }

  // Refresh session if needed
  Future<void> refreshSession() async {
    try {
      await _supabase.auth.refreshSession();
    } catch (e) {
      throw AuthException('Session refresh failed: ${e.toString()}');
    }
  }
}