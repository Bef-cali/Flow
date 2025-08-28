import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../services/auth_provider.dart';
import '../utils/validators.dart';
import '../constants/theme_constants.dart';
import '../constants/app_constants.dart';
import '../utils/app_router.dart';

class UpdatePasswordScreen extends StatefulWidget {
  const UpdatePasswordScreen({super.key});

  @override
  State<UpdatePasswordScreen> createState() => _UpdatePasswordScreenState();
}

class _UpdatePasswordScreenState extends State<UpdatePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _handleUpdatePassword() async {
    if (_formKey.currentState!.validate()) {
      final authProvider = context.read<AuthProvider>();
      await authProvider.updatePassword(_passwordController.text);
      
      if (!authProvider.state.hasError && mounted) {
        // Clear password recovery mode first
        authProvider.clearPasswordRecovery();
        
        // Navigate to dashboard after successful password update
        AppRouter.goToDashboard(context);
      }
    }
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != _passwordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeConstants.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false, // No back button since this is from deep link
        title: Text(
          'Update Password',
          style: ThemeConstants.titleLarge.copyWith(
            color: ThemeConstants.foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Consumer<AuthProvider>(
          builder: (context, authProvider, child) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.defaultPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 32),
                  
                  // Header
                  _buildHeader(),
                  
                  const SizedBox(height: 48),
                  
                  // Password Form
                  _buildPasswordForm(),
                  
                  const SizedBox(height: 24),
                  
                  // Error Message
                  if (authProvider.state.hasError)
                    _buildErrorMessage(authProvider.errorMessage!),
                  
                  const SizedBox(height: 24),
                  
                  // Update Password Button
                  _buildUpdateButton(authProvider.isLoading),
                  
                  const SizedBox(height: 32),
                  
                  // Info Message
                  _buildInfoMessage(),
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
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: ThemeConstants.primary,
            borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
          ),
          child: const Icon(
            LucideIcons.lock,
            size: 40,
            color: ThemeConstants.primaryForeground,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Create New Password',
          style: ThemeConstants.headlineLarge.copyWith(
            color: ThemeConstants.foreground,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Consumer<AuthProvider>(
          builder: (context, authProvider, child) {
            String subtitle;
            if (authProvider.isAuthenticated) {
              subtitle = 'Your email has been verified. Please create a new password for your account.';
            } else {
              subtitle = 'Please create a new password. You will be signed in automatically after updating your password.';
            }
            
            return Text(
              subtitle,
              style: ThemeConstants.bodyLarge.copyWith(
                color: ThemeConstants.mutedForeground,
              ),
              textAlign: TextAlign.center,
            );
          },
        ),
      ],
    );
  }

  Widget _buildPasswordForm() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          // New Password Field
          TextFormField(
            controller: _passwordController,
            obscureText: !_isPasswordVisible,
            textInputAction: TextInputAction.next,
            validator: Validators.validatePassword,
            decoration: InputDecoration(
              labelText: 'New Password',
              hintText: 'Enter your new password',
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
            validator: _validateConfirmPassword,
            onFieldSubmitted: (_) => _handleUpdatePassword(),
            decoration: InputDecoration(
              labelText: 'Confirm Password',
              hintText: 'Confirm your new password',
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
        ],
      ),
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

  Widget _buildUpdateButton(bool isLoading) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: isLoading ? null : _handleUpdatePassword,
        icon: isLoading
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
            : const Icon(LucideIcons.check),
        label: Text(
          isLoading ? 'Updating...' : 'Update Password',
          style: ThemeConstants.titleMedium.copyWith(
            color: ThemeConstants.primaryForeground,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: ThemeConstants.primary,
          foregroundColor: ThemeConstants.primaryForeground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
          ),
          elevation: 0,
          disabledBackgroundColor: ThemeConstants.muted,
        ),
      ),
    );
  }

  Widget _buildInfoMessage() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ThemeConstants.muted.withOpacity(0.3),
        borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
        border: Border.all(color: ThemeConstants.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.info,
                color: ThemeConstants.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Password Requirements',
                style: ThemeConstants.titleSmall.copyWith(
                  color: ThemeConstants.foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '• At least 8 characters long\n'
            '• Mix of uppercase and lowercase letters\n'
            '• At least one number\n'
            '• At least one special character',
            style: ThemeConstants.bodyMedium.copyWith(
              color: ThemeConstants.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}