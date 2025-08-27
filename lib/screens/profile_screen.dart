import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../services/auth_provider.dart';
import '../services/wakatime_provider.dart';
import '../models/user_model.dart';
import '../utils/validators.dart';
import '../constants/theme_constants.dart';
import '../constants/app_constants.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  
  bool _isEditing = false;
  File? _selectedImage;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _initializeProfile();
  }

  void _initializeProfile() {
    final user = context.read<AuthProvider>().currentUser;
    if (user != null) {
      _nameController.text = user.name;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 70,
      );

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to pick image: $e'),
          backgroundColor: ThemeConstants.destructive,
        ),
      );
    }
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final authProvider = context.read<AuthProvider>();
      
      // Upload avatar if selected
      if (_selectedImage != null) {
        await authProvider.uploadAvatar(_selectedImage!.path);
      }

      // Update profile name if changed
      final currentUser = authProvider.currentUser;
      if (currentUser != null && _nameController.text.trim() != currentUser.name) {
        await authProvider.updateProfile(name: _nameController.text.trim());
      }

      setState(() {
        _isEditing = false;
        _selectedImage = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update profile: $e'),
          backgroundColor: ThemeConstants.destructive,
        ),
      );
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: ThemeConstants.destructive,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      context.read<AuthProvider>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeConstants.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Profile',
          style: ThemeConstants.titleLarge.copyWith(
            color: ThemeConstants.foreground,
          ),
        ),
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(
                LucideIcons.edit,
                color: ThemeConstants.primary,
              ),
              onPressed: () {
                setState(() {
                  _isEditing = true;
                });
              },
            ),
        ],
      ),
      body: Consumer<AuthProvider>(
        builder: (context, authProvider, child) {
          final user = authProvider.currentUser;
          
          if (user == null) {
            return const Center(
              child: Text('No user data available'),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppConstants.defaultPadding),
            child: Column(
              children: [
                // Profile Avatar Section
                _buildAvatarSection(user),
                
                const SizedBox(height: 32),
                
                // Profile Form
                _buildProfileForm(user),
                
                const SizedBox(height: 32),
                
                // Account Stats
                _buildAccountStats(user),
                
                const SizedBox(height: 32),
                
                // Settings Section
                _buildSettingsSection(),
                
                const SizedBox(height: 32),
                
                // Action Buttons
                if (_isEditing) _buildEditActions() else _buildProfileActions(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAvatarSection(UserModel user) {
    return Column(
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: 60,
              backgroundColor: ThemeConstants.primary.withOpacity(0.1),
              backgroundImage: _selectedImage != null
                  ? FileImage(_selectedImage!)
                  : (user.avatarUrl != null
                      ? NetworkImage(user.avatarUrl!)
                      : null) as ImageProvider?,
              child: _selectedImage == null && user.avatarUrl == null
                  ? Text(
                      user.initials,
                      style: ThemeConstants.headlineMedium.copyWith(
                        color: ThemeConstants.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
            if (_isEditing)
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: ThemeConstants.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ThemeConstants.background,
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      LucideIcons.camera,
                      color: ThemeConstants.primaryForeground,
                      size: 20,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          user.displayName,
          style: ThemeConstants.headlineMedium.copyWith(
            color: ThemeConstants.foreground,
          ),
        ),
        Text(
          user.email,
          style: ThemeConstants.bodyLarge.copyWith(
            color: ThemeConstants.mutedForeground,
          ),
        ),
      ],
    );
  }

  Widget _buildProfileForm(UserModel user) {
    return Card(
      color: ThemeConstants.background,
      elevation: ThemeConstants.cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
        side: const BorderSide(color: ThemeConstants.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Personal Information',
                style: ThemeConstants.titleMedium.copyWith(
                  color: ThemeConstants.foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              
              // Name Field
              TextFormField(
                controller: _nameController,
                enabled: _isEditing,
                validator: Validators.validateName,
                decoration: InputDecoration(
                  labelText: 'Full Name',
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
                  disabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
                    borderSide: BorderSide(color: ThemeConstants.muted),
                  ),
                  filled: true,
                  fillColor: _isEditing ? ThemeConstants.background : ThemeConstants.muted.withOpacity(0.3),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Email Field (Read-only)
              TextFormField(
                initialValue: user.email,
                enabled: false,
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: const Icon(LucideIcons.mail),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
                    borderSide: const BorderSide(color: ThemeConstants.border),
                  ),
                  disabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
                    borderSide: BorderSide(color: ThemeConstants.muted),
                  ),
                  filled: true,
                  fillColor: ThemeConstants.muted.withOpacity(0.3),
                ),
              ),
              
              const SizedBox(height: 8),
              Text(
                'Email cannot be changed',
                style: ThemeConstants.bodyMedium.copyWith(
                  color: ThemeConstants.mutedForeground,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccountStats(UserModel user) {
    return Card(
      color: ThemeConstants.background,
      elevation: ThemeConstants.cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
        side: const BorderSide(color: ThemeConstants.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Account Information',
              style: ThemeConstants.titleMedium.copyWith(
                color: ThemeConstants.foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            
            _buildStatRow('Member since', _formatDate(user.createdAt)),
            const SizedBox(height: 12),
            _buildStatRow('Last updated', _formatDate(user.updatedAt)),
            const SizedBox(height: 12),
            Consumer<WakaTimeProvider>(
              builder: (context, wakaTimeProvider, child) {
                return _buildStatRow(
                  'WakaTime Integration',
                  wakaTimeProvider.isConnected ? 'Connected' : 'Not connected',
                  valueColor: wakaTimeProvider.isConnected ? Colors.green : ThemeConstants.mutedForeground,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: ThemeConstants.bodyMedium.copyWith(
            color: ThemeConstants.mutedForeground,
          ),
        ),
        Text(
          value,
          style: ThemeConstants.bodyMedium.copyWith(
            color: valueColor ?? ThemeConstants.foreground,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsSection() {
    return Card(
      color: ThemeConstants.background,
      elevation: ThemeConstants.cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
        side: const BorderSide(color: ThemeConstants.border),
      ),
      child: Column(
        children: [
          Consumer<WakaTimeProvider>(
            builder: (context, wakaTimeProvider, child) {
              return _buildWakaTimeSettingsTile(wakaTimeProvider);
            },
          ),
          _buildDivider(),
          _buildSettingsTile(
            icon: LucideIcons.shield,
            title: 'Privacy Settings',
            subtitle: 'Manage your privacy preferences',
            onTap: () {
              // TODO: Implement privacy settings
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Privacy settings coming soon'),
                ),
              );
            },
          ),
          _buildDivider(),
          _buildSettingsTile(
            icon: LucideIcons.bell,
            title: 'Notifications',
            subtitle: 'Configure notification preferences',
            onTap: () {
              // TODO: Implement notification settings
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Notification settings coming soon'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: ThemeConstants.primary,
        size: 24,
      ),
      title: Text(
        title,
        style: ThemeConstants.bodyLarge.copyWith(
          color: ThemeConstants.foreground,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: ThemeConstants.bodyMedium.copyWith(
          color: ThemeConstants.mutedForeground,
        ),
      ),
      trailing: const Icon(
        LucideIcons.chevronRight,
        color: ThemeConstants.mutedForeground,
        size: 20,
      ),
      onTap: onTap,
    );
  }

  Widget _buildWakaTimeSettingsTile(WakaTimeProvider wakaTimeProvider) {
    if (wakaTimeProvider.isConnected) {
      // Show connected state with options
      return Column(
        children: [
          ListTile(
            leading: Icon(
              LucideIcons.activity,
              color: Colors.green,
              size: 24,
            ),
            title: Text(
              'WakaTime Connected',
              style: ThemeConstants.bodyLarge.copyWith(
                color: ThemeConstants.foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (wakaTimeProvider.wakaTimeUser != null)
                  Text(
                    '@${wakaTimeProvider.wakaTimeUser!.username}',
                    style: ThemeConstants.bodyMedium.copyWith(
                      color: Colors.green,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                if (wakaTimeProvider.lastSyncTime != null)
                  Text(
                    'Last sync: ${_formatSyncTime(wakaTimeProvider.lastSyncTime!)}',
                    style: ThemeConstants.bodySmall.copyWith(
                      color: ThemeConstants.mutedForeground,
                    ),
                  ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (wakaTimeProvider.isSyncing)
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(ThemeConstants.primary),
                    ),
                  )
                else
                  IconButton(
                    icon: Icon(
                      LucideIcons.refreshCw,
                      color: ThemeConstants.primary,
                      size: 20,
                    ),
                    onPressed: () => wakaTimeProvider.sync(),
                    tooltip: 'Sync now',
                  ),
                Icon(
                  LucideIcons.chevronRight,
                  color: ThemeConstants.mutedForeground,
                  size: 20,
                ),
              ],
            ),
            onTap: () => _showWakaTimeManagementDialog(wakaTimeProvider),
          ),
          if (wakaTimeProvider.syncError != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ThemeConstants.destructive.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: ThemeConstants.destructive.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.alertCircle,
                    color: ThemeConstants.destructive,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      wakaTimeProvider.syncError!,
                      style: ThemeConstants.bodySmall.copyWith(
                        color: ThemeConstants.destructive,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    } else {
      // Show connect button
      return ListTile(
        leading: Icon(
          LucideIcons.activity,
          color: ThemeConstants.primary,
          size: 24,
        ),
        title: Text(
          'Connect WakaTime',
          style: ThemeConstants.bodyLarge.copyWith(
            color: ThemeConstants.foreground,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          'Automatic coding time tracking',
          style: ThemeConstants.bodyMedium.copyWith(
            color: ThemeConstants.mutedForeground,
          ),
        ),
        trailing: wakaTimeProvider.isConnecting
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(ThemeConstants.primary),
                ),
              )
            : Icon(
                LucideIcons.chevronRight,
                color: ThemeConstants.mutedForeground,
                size: 20,
              ),
        onTap: wakaTimeProvider.isConnecting ? null : () => _connectWakaTime(wakaTimeProvider),
      );
    }
  }

  Widget _buildDivider() {
    return Divider(
      color: ThemeConstants.border,
      height: 1,
      indent: 16,
      endIndent: 16,
    );
  }

  Widget _buildEditActions() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () {
              setState(() {
                _isEditing = false;
                _selectedImage = null;
                _initializeProfile(); // Reset form
              });
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: ThemeConstants.mutedForeground,
              side: const BorderSide(color: ThemeConstants.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Cancel'),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton(
            onPressed: _updateProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: ThemeConstants.primary,
              foregroundColor: ThemeConstants.primaryForeground,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Save Changes'),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileActions() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(LucideIcons.logOut),
            label: const Text('Sign Out'),
            style: OutlinedButton.styleFrom(
              foregroundColor: ThemeConstants.destructive,
              side: const BorderSide(color: ThemeConstants.destructive),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _formatSyncTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return _formatDate(dateTime);
    }
  }

  Future<void> _connectWakaTime(WakaTimeProvider wakaTimeProvider) async {
    try {
      final success = await wakaTimeProvider.connect();
      
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('WakaTime connected successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else if (wakaTimeProvider.connectionError != null) {
        _showErrorDialog('Connection Failed', wakaTimeProvider.connectionError!);
      }
    } catch (e) {
      _showErrorDialog('Connection Failed', e.toString());
    }
  }

  void _showWakaTimeManagementDialog(WakaTimeProvider wakaTimeProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              LucideIcons.activity,
              color: Colors.green,
              size: 24,
            ),
            const SizedBox(width: 12),
            Text(
              'WakaTime Settings',
              style: ThemeConstants.titleMedium.copyWith(
                color: ThemeConstants.foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (wakaTimeProvider.wakaTimeUser != null) ...[
              _buildInfoRow('Username', '@${wakaTimeProvider.wakaTimeUser!.username}'),
              const SizedBox(height: 8),
              _buildInfoRow('Display Name', wakaTimeProvider.wakaTimeUser!.displayName),
              const SizedBox(height: 8),
              _buildInfoRow('Timezone', wakaTimeProvider.wakaTimeUser!.timezone),
              const SizedBox(height: 16),
            ],
            
            if (wakaTimeProvider.lastSyncTime != null) ...[
              _buildInfoRow('Last Sync', _formatSyncTime(wakaTimeProvider.lastSyncTime!)),
              const SizedBox(height: 8),
            ],
            
            _buildInfoRow(
              'This Week',
              '${wakaTimeProvider.totalTimeThisWeek.inHours}h ${(wakaTimeProvider.totalTimeThisWeek.inMinutes % 60)}m',
            ),
            
            const SizedBox(height: 16),
            
            if (wakaTimeProvider.syncStatus != SyncStatus.idle) ...[
              Row(
                children: [
                  if (wakaTimeProvider.isSyncing) ...[
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(ThemeConstants.primary),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Syncing... ${wakaTimeProvider.syncProgress}%',
                      style: ThemeConstants.bodyMedium.copyWith(
                        color: ThemeConstants.primary,
                      ),
                    ),
                  ] else if (wakaTimeProvider.syncStatus == SyncStatus.completed) ...[
                    Icon(
                      LucideIcons.checkCircle,
                      color: Colors.green,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Sync completed',
                      style: ThemeConstants.bodyMedium.copyWith(
                        color: Colors.green,
                      ),
                    ),
                  ] else if (wakaTimeProvider.syncStatus == SyncStatus.failed) ...[
                    Icon(
                      LucideIcons.alertCircle,
                      color: ThemeConstants.destructive,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Sync failed',
                      style: ThemeConstants.bodyMedium.copyWith(
                        color: ThemeConstants.destructive,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          if (!wakaTimeProvider.isSyncing) ...[
            TextButton(
              onPressed: () => wakaTimeProvider.sync(),
              child: const Text('Sync Now'),
            ),
            TextButton(
              onPressed: () => _showDisconnectConfirmation(wakaTimeProvider),
              style: TextButton.styleFrom(
                foregroundColor: ThemeConstants.destructive,
              ),
              child: const Text('Disconnect'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: ThemeConstants.bodyMedium.copyWith(
            color: ThemeConstants.mutedForeground,
          ),
        ),
        Flexible(
          child: Text(
            value,
            style: ThemeConstants.bodyMedium.copyWith(
              color: ThemeConstants.foreground,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }

  void _showDisconnectConfirmation(WakaTimeProvider wakaTimeProvider) {
    Navigator.of(context).pop(); // Close the management dialog first
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Disconnect WakaTime'),
        content: const Text(
          'Are you sure you want to disconnect your WakaTime account? '
          'This will stop automatic time tracking and remove your WakaTime data from leaderboards.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              
              try {
                await wakaTimeProvider.disconnect();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('WakaTime disconnected successfully'),
                    backgroundColor: Colors.orange,
                  ),
                );
              } catch (e) {
                _showErrorDialog('Disconnect Failed', e.toString());
              }
            },
            style: TextButton.styleFrom(
              foregroundColor: ThemeConstants.destructive,
            ),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              LucideIcons.alertCircle,
              color: ThemeConstants.destructive,
              size: 24,
            ),
            const SizedBox(width: 12),
            Text(title),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}