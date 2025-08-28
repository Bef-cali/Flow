import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../services/auth_provider.dart';
import '../utils/validators.dart';
import '../constants/theme_constants.dart';
import '../constants/app_constants.dart';
import '../utils/app_router.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _emailSent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _handleSendResetEmail() async {
    if (_formKey.currentState!.validate()) {
      final authProvider = context.read<AuthProvider>();
      await authProvider.resetPassword(_emailController.text.trim());
      
      if (!authProvider.state.hasError && mounted) {
        setState(() {
          _emailSent = true;
        });
      }
    }
  }

  void _navigateToLogin() {
    AppRouter.goToLogin(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeConstants.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: _navigateToLogin,
        ),
        title: Text(
          'Forgot Password',
          style: ThemeConstants.titleLarge.copyWith(
            color: ThemeConstants.foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: Consumer<AuthProvider>(
          builder: (context, authProvider, child) {
            if (_emailSent && !authProvider.state.hasError) {
              return _buildSuccessView();
            }
            
            return _buildFormView(authProvider);
          },
        ),
      ),
    );
  }

  Widget _buildFormView(AuthProvider authProvider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.defaultPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 32),
          
          // Header
          _buildHeader(),
          
          const SizedBox(height: 48),
          
          // Email Form
          _buildEmailForm(),
          
          const SizedBox(height: 24),
          
          // Error Message
          if (authProvider.state.hasError)
            _buildErrorMessage(authProvider.errorMessage!),
          
          const SizedBox(height: 24),
          
          // Send Reset Email Button
          _buildSendButton(authProvider.isLoading),
          
          const SizedBox(height: 32),
          
          // Back to Login Link
          _buildBackToLoginLink(),
        ],
      ),
    );
  }

  Widget _buildSuccessView() {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.defaultPadding),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Success Icon
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: ThemeConstants.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              LucideIcons.mail,
              size: 50,
              color: ThemeConstants.primary,
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Success Title
          Text(
            'Check Your Email',
            style: ThemeConstants.headlineMedium.copyWith(
              color: ThemeConstants.foreground,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 16),
          
          // Success Message
          Text(
            'We\'ve sent a password reset link to:\n${_emailController.text.trim()}',
            style: ThemeConstants.bodyLarge.copyWith(
              color: ThemeConstants.mutedForeground,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 24),
          
          // Instructions
          Container(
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
                      'Next Steps',
                      style: ThemeConstants.titleSmall.copyWith(
                        color: ThemeConstants.foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '1. Check your email inbox (and spam folder)\n'
                  '2. Click the reset link in the email\n'
                  '3. Set your new password\n'
                  '4. Return to login with your new password',
                  style: ThemeConstants.bodyMedium.copyWith(
                    color: ThemeConstants.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Resend Email Button
          OutlinedButton.icon(
            onPressed: () {
              setState(() {
                _emailSent = false;
              });
            },
            icon: const Icon(LucideIcons.rotateCcw),
            label: const Text('Send Another Email'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Back to Login Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _navigateToLogin,
              style: ElevatedButton.styleFrom(
                backgroundColor: ThemeConstants.primary,
                foregroundColor: ThemeConstants.primaryForeground,
              ),
              child: const Text('Back to Login'),
            ),
          ),
        ],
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
            LucideIcons.keyRound,
            size: 40,
            color: ThemeConstants.primaryForeground,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Reset Your Password',
          style: ThemeConstants.headlineLarge.copyWith(
            color: ThemeConstants.foreground,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Enter your email address and we\'ll send you a link to reset your password',
          style: ThemeConstants.bodyLarge.copyWith(
            color: ThemeConstants.mutedForeground,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildEmailForm() {
    return Form(
      key: _formKey,
      child: TextFormField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        validator: Validators.validateEmail,
        onFieldSubmitted: (_) => _handleSendResetEmail(),
        decoration: InputDecoration(
          labelText: 'Email Address',
          hintText: 'Enter your registered email address',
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

  Widget _buildSendButton(bool isLoading) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: isLoading ? null : _handleSendResetEmail,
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
            : const Icon(LucideIcons.send),
        label: Text(
          isLoading ? 'Sending...' : 'Send Reset Email',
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

  Widget _buildBackToLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Remember your password? ',
          style: ThemeConstants.bodyMedium.copyWith(
            color: ThemeConstants.mutedForeground,
          ),
        ),
        TextButton(
          onPressed: _navigateToLogin,
          child: Text(
            'Back to Login',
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