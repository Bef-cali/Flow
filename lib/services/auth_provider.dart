import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/auth_state.dart';
import '../models/user_model.dart';
import '../models/register_request.dart';
import 'auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  AppAuthState _state = const AppAuthState.initial();

  AppAuthState get state => _state;
  UserModel? get currentUser => _state.user;
  bool get isAuthenticated => _state.isAuthenticated;
  bool get isLoading => _state.isLoading;
  String? get errorMessage => _state.errorMessage;

  AuthProvider() {
    _initializeAuth();
  }

  // Initialize authentication state
  Future<void> _initializeAuth() async {
    try {
      _updateState(const AppAuthState.loading());

      // Check if Supabase is configured
      if (!_authService.isSupabaseConfigured) {
        _updateState(const AppAuthState.unauthenticated());
        return;
      }

      // Check if user is already authenticated
      final isValidSession = await _authService.isSessionValid();
      
      if (isValidSession) {
        final userProfile = await _authService.getCurrentUserProfile();
        if (userProfile != null) {
          _updateState(AppAuthState.authenticated(userProfile));
        } else {
          _updateState(const AppAuthState.unauthenticated());
        }
      } else {
        _updateState(const AppAuthState.unauthenticated());
      }

      // Listen to auth state changes from Supabase
      _authService.authStateChanges.listen(
        _handleAuthStateChange,
        onError: (error) {
          _updateState(AppAuthState.error('Auth stream error: ${error.toString()}'));
        },
      );

    } catch (e) {
      _updateState(AppAuthState.error('Authentication initialization failed: ${e.toString()}'));
    }
  }

  // Handle Supabase auth state changes
  void _handleAuthStateChange(AuthState authState) async {
    try {
      if (authState.session != null) {
        // User signed in
        final userProfile = await _authService.getCurrentUserProfile();
        if (userProfile != null) {
          _updateState(AppAuthState.authenticated(userProfile));
        } else {
          _updateState(const AppAuthState.unauthenticated());
        }
      } else {
        // User signed out
        _updateState(const AppAuthState.unauthenticated());
      }
    } catch (e) {
      _updateState(AppAuthState.error('Auth state change error: ${e.toString()}'));
    }
  }

  // Register new user
  Future<void> register({
    required String email,
    required String password,
    required String name,
    String? avatarUrl,
  }) async {
    try {
      _updateState(const AppAuthState.loading());

      final request = RegisterRequest(
        email: email,
        password: password,
        name: name,
        avatarUrl: avatarUrl,
      );

      final user = await _authService.register(request);
      _updateState(AppAuthState.authenticated(user));

    } on AuthException catch (e) {
      _updateState(AppAuthState.error(e.message));
    } catch (e) {
      _updateState(AppAuthState.error('Registration failed: ${e.toString()}'));
    }
  }

  // Login user
  Future<void> login({
    required String email,
    required String password,
  }) async {
    try {
      _updateState(const AppAuthState.loading());

      final request = LoginRequest(
        email: email,
        password: password,
      );

      final user = await _authService.login(request);
      _updateState(AppAuthState.authenticated(user));

    } on AuthException catch (e) {
      _updateState(AppAuthState.error(e.message));
    } catch (e) {
      _updateState(AppAuthState.error('Login failed: ${e.toString()}'));
    }
  }

  // Logout user
  Future<void> logout() async {
    try {
      _updateState(const AppAuthState.loading());
      await _authService.logout();
      _updateState(const AppAuthState.unauthenticated());
    } catch (e) {
      _updateState(AppAuthState.error('Logout failed: ${e.toString()}'));
    }
  }

  // Update user profile
  Future<void> updateProfile({
    String? name,
    String? avatarUrl,
  }) async {
    try {
      if (!isAuthenticated) {
        throw Exception('User not authenticated');
      }

      _updateState(_state.copyWith(isLoading: true));

      final updatedUser = await _authService.updateProfile(
        name: name,
        avatarUrl: avatarUrl,
      );

      _updateState(AppAuthState.authenticated(updatedUser));

    } catch (e) {
      _updateState(AppAuthState.error('Profile update failed: ${e.toString()}'));
    }
  }

  // Reset password
  Future<void> resetPassword(String email) async {
    try {
      _updateState(const AppAuthState.loading());
      await _authService.resetPassword(email);
      _updateState(const AppAuthState.unauthenticated());
      
      // You might want to show a success message here
      // This could be handled with a separate state or callback
      
    } catch (e) {
      _updateState(AppAuthState.error('Password reset failed: ${e.toString()}'));
    }
  }

  // Upload and update avatar
  Future<void> uploadAvatar(String filePath) async {
    try {
      if (!isAuthenticated || currentUser == null) {
        throw Exception('User not authenticated');
      }

      _updateState(_state.copyWith(isLoading: true));

      final avatarUrl = await _authService.uploadAvatar(filePath, currentUser!.id);
      await updateProfile(avatarUrl: avatarUrl);

    } catch (e) {
      _updateState(AppAuthState.error('Avatar upload failed: ${e.toString()}'));
    }
  }

  // Refresh user session
  Future<void> refreshSession() async {
    try {
      await _authService.refreshSession();
      final userProfile = await _authService.getCurrentUserProfile();
      
      if (userProfile != null) {
        _updateState(AppAuthState.authenticated(userProfile));
      } else {
        _updateState(const AppAuthState.unauthenticated());
      }
      
    } catch (e) {
      _updateState(AppAuthState.error('Session refresh failed: ${e.toString()}'));
    }
  }

  // Clear error state
  void clearError() {
    if (_state.hasError) {
      _updateState(const AppAuthState.unauthenticated());
    }
  }

  // Update state and notify listeners
  void _updateState(AppAuthState newState) {
    _state = newState;
    notifyListeners();
  }

}