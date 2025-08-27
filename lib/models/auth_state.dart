import 'user_model.dart';

enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  error,
}

class AppAuthState {
  final AuthStatus status;
  final UserModel? user;
  final String? errorMessage;
  final bool isLoading;

  const AppAuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.errorMessage,
    this.isLoading = false,
  });

  // Factory constructors for different states
  const AppAuthState.initial() : this(status: AuthStatus.initial);

  const AppAuthState.loading() : this(
    status: AuthStatus.loading,
    isLoading: true,
  );

  const AppAuthState.authenticated(UserModel user) : this(
    status: AuthStatus.authenticated,
    user: user,
  );

  const AppAuthState.unauthenticated() : this(
    status: AuthStatus.unauthenticated,
  );

  const AppAuthState.error(String message) : this(
    status: AuthStatus.error,
    errorMessage: message,
  );

  // Convenience getters
  bool get isAuthenticated => status == AuthStatus.authenticated && user != null;
  bool get isUnauthenticated => status == AuthStatus.unauthenticated;
  bool get hasError => status == AuthStatus.error;
  bool get isInitial => status == AuthStatus.initial;

  // Copy with new values
  AppAuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? errorMessage,
    bool? isLoading,
  }) {
    return AppAuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: errorMessage ?? this.errorMessage,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  String toString() {
    return 'AppAuthState(status: $status, user: $user, error: $errorMessage, loading: $isLoading)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppAuthState &&
        other.status == status &&
        other.user == user &&
        other.errorMessage == errorMessage &&
        other.isLoading == isLoading;
  }

  @override
  int get hashCode {
    return status.hashCode ^
        user.hashCode ^
        errorMessage.hashCode ^
        isLoading.hashCode;
  }
}