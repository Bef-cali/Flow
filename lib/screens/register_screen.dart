import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../services/auth_provider.dart';
import '../utils/validators.dart';
import '../constants/theme_constants.dart';
import '../constants/app_constants.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _agreeToTerms = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _handleRegister() {
    if (_formKey.currentState!.validate()) {
      if (!_agreeToTerms) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please agree to the terms and conditions'),
            backgroundColor: ThemeConstants.destructive,
          ),
        );
        return;
      }

      context.read<AuthProvider>().register(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        name: _nameController.text.trim(),
      );
    }
  }

  void _navigateBack() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeConstants.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            LucideIcons.arrowLeft,
            color: ThemeConstants.foreground,
          ),
          onPressed: _navigateBack,
        ),
      ),
      body: SafeArea(
        child: Consumer<AuthProvider>(
          builder: (context, authProvider, child) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.defaultPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  _buildHeader(),
                  
                  const SizedBox(height: 32),
                  
                  // Registration Form
                  _buildRegistrationForm(),
                  
                  const SizedBox(height: 24),
                  
                  // Error Message
                  if (authProvider.state.hasError)
                    _buildErrorMessage(authProvider.errorMessage!),
                  
                  const SizedBox(height: 24),
                  
                  // Terms and Conditions
                  _buildTermsCheckbox(),
                  
                  const SizedBox(height: 24),
                  
                  // Register Button
                  _buildRegisterButton(authProvider.isLoading),
                  
                  const SizedBox(height: 32),
                  
                  // Login Link
                  _buildLoginLink(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Text(
          'Create Account',
          style: ThemeConstants.headlineLarge.copyWith(
            color: ThemeConstants.foreground,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Join Flow to start tracking your coding progress',
          style: ThemeConstants.bodyLarge.copyWith(
            color: ThemeConstants.mutedForeground,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildRegistrationForm() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          // Name Field
          TextFormField(
            controller: _nameController,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            validator: Validators.validateName,
            decoration: InputDecoration(
              labelText: 'Full Name',
              hintText: 'Enter your full name',
              prefixIcon: const Icon(LucideIcons.user),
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
              filled: true,
              fillColor: ThemeConstants.background,
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Email Field
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: Validators.validateEmail,
            decoration: InputDecoration(
              labelText: 'Email',
              hintText: 'Enter your email address',
              prefixIcon: const Icon(LucideIcons.mail),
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
              filled: true,
              fillColor: ThemeConstants.background,
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Password Field
          TextFormField(
            controller: _passwordController,
            obscureText: !_isPasswordVisible,
            textInputAction: TextInputAction.next,
            validator: Validators.validatePassword,
            decoration: InputDecoration(
              labelText: 'Password',
              hintText: 'Create a strong password',
              prefixIcon: const Icon(LucideIcons.lock),
              suffixIcon: IconButton(
                icon: Icon(
                  _isPasswordVisible ? LucideIcons.eyeOff : LucideIcons.eye,
                ),
                onPressed: () {
                  setState(() {
                    _isPasswordVisible = !_isPasswordVisible;
                  });
                },
              ),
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
              filled: true,
              fillColor: ThemeConstants.background,
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Confirm Password Field
          TextFormField(
            controller: _confirmPasswordController,
            obscureText: !_isConfirmPasswordVisible,
            textInputAction: TextInputAction.done,
            validator: (value) => Validators.validateConfirmPassword(
              value,
              _passwordController.text,
            ),
            onFieldSubmitted: (_) => _handleRegister(),
            decoration: InputDecoration(
              labelText: 'Confirm Password',
              hintText: 'Re-enter your password',
              prefixIcon: const Icon(LucideIcons.lock),
              suffixIcon: IconButton(
                icon: Icon(
                  _isConfirmPasswordVisible ? LucideIcons.eyeOff : LucideIcons.eye,
                ),
                onPressed: () {
                  setState(() {
                    _isConfirmPasswordVisible = !_isConfirmPasswordVisible;
                  });
                },
              ),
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
              filled: true,
              fillColor: ThemeConstants.background,
            ),
          ),
          
          const SizedBox(height: 8),
          
          // Password Strength Indicator
          _buildPasswordStrengthIndicator(),
        ],
      ),
    );
  }

  Widget _buildPasswordStrengthIndicator() {
    final password = _passwordController.text;
    final strength = Validators.getPasswordStrength(password);
    final strengthText = Validators.getPasswordStrengthText(strength);
    
    Color strengthColor;
    switch (strength) {
      case 0:
      case 1:
        strengthColor = ThemeConstants.destructive;
        break;
      case 2:
        strengthColor = Colors.orange;
        break;
      case 3:
        strengthColor = Colors.blue;
        break;
      case 4:
        strengthColor = Colors.green;
        break;
      default:
        strengthColor = ThemeConstants.mutedForeground;
    }

    return password.isEmpty
        ? const SizedBox.shrink()
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    'Password strength: ',
                    style: ThemeConstants.bodyMedium.copyWith(
                      color: ThemeConstants.mutedForeground,
                    ),
                  ),
                  Text(
                    strengthText,
                    style: ThemeConstants.bodyMedium.copyWith(
                      color: strengthColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: strength / 4,
                backgroundColor: ThemeConstants.muted,
                valueColor: AlwaysStoppedAnimation<Color>(strengthColor),
              ),
            ],
          );
  }

  Widget _buildErrorMessage(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ThemeConstants.destructive.withOpacity(0.1),
        borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
        border: Border.all(color: ThemeConstants.destructive.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(
            LucideIcons.alertCircle,
            color: ThemeConstants.destructive,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: ThemeConstants.bodyMedium.copyWith(
                color: ThemeConstants.destructive,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTermsCheckbox() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: _agreeToTerms,
          onChanged: (value) {
            setState(() {
              _agreeToTerms = value ?? false;
            });
          },
          activeColor: ThemeConstants.primary,
        ),
        Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _agreeToTerms = !_agreeToTerms;
              });
            },
            child: Text.rich(
              TextSpan(
                text: 'I agree to the ',
                style: ThemeConstants.bodyMedium.copyWith(
                  color: ThemeConstants.foreground,
                ),
                children: [
                  TextSpan(
                    text: 'Terms of Service',
                    style: TextStyle(
                      color: ThemeConstants.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const TextSpan(text: ' and '),
                  TextSpan(
                    text: 'Privacy Policy',
                    style: TextStyle(
                      color: ThemeConstants.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRegisterButton(bool isLoading) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: isLoading ? null : _handleRegister,
        style: ElevatedButton.styleFrom(
          backgroundColor: ThemeConstants.primary,
          foregroundColor: ThemeConstants.primaryForeground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
          ),
          elevation: 0,
          disabledBackgroundColor: ThemeConstants.muted,
        ),
        child: isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    ThemeConstants.primaryForeground,
                  ),
                ),
              )
            : Text(
                'Create Account',
                style: ThemeConstants.titleMedium.copyWith(
                  color: ThemeConstants.primaryForeground,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }

  Widget _buildLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Already have an account? ',
          style: ThemeConstants.bodyMedium.copyWith(
            color: ThemeConstants.mutedForeground,
          ),
        ),
        TextButton(
          onPressed: _navigateBack,
          child: Text(
            'Sign In',
            style: ThemeConstants.bodyMedium.copyWith(
              color: ThemeConstants.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}