class RegisterRequest {
  final String email;
  final String password;
  final String name;
  final String? avatarUrl;

  RegisterRequest({
    required this.email,
    required this.password,
    required this.name,
    this.avatarUrl,
  });

  // Convert to JSON for API requests
  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'password': password,
      'name': name,
      'avatar_url': avatarUrl,
    };
  }

  // Validation methods
  bool get isEmailValid {
    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
    return emailRegex.hasMatch(email);
  }

  bool get isPasswordValid => password.length >= 8;

  bool get isNameValid => name.trim().isNotEmpty;

  bool get isValid => isEmailValid && isPasswordValid && isNameValid;

  List<String> get validationErrors {
    List<String> errors = [];
    
    if (!isEmailValid) {
      errors.add('Please enter a valid email address');
    }
    
    if (!isPasswordValid) {
      errors.add('Password must be at least 8 characters long');
    }
    
    if (!isNameValid) {
      errors.add('Name cannot be empty');
    }
    
    return errors;
  }

  @override
  String toString() {
    return 'RegisterRequest(email: $email, name: $name)';
  }
}

class LoginRequest {
  final String email;
  final String password;

  LoginRequest({
    required this.email,
    required this.password,
  });

  // Convert to JSON for API requests
  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'password': password,
    };
  }

  // Validation methods
  bool get isEmailValid {
    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
    return emailRegex.hasMatch(email);
  }

  bool get isPasswordValid => password.isNotEmpty;

  bool get isValid => isEmailValid && isPasswordValid;

  List<String> get validationErrors {
    List<String> errors = [];
    
    if (!isEmailValid) {
      errors.add('Please enter a valid email address');
    }
    
    if (!isPasswordValid) {
      errors.add('Password cannot be empty');
    }
    
    return errors;
  }

  @override
  String toString() {
    return 'LoginRequest(email: $email)';
  }
}