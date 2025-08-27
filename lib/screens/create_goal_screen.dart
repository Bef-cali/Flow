import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../services/goal_provider.dart';
import '../models/goal_model.dart';
import '../constants/theme_constants.dart';
import '../constants/app_constants.dart';

class CreateGoalScreen extends StatefulWidget {
  final GoalModel? goalToEdit;

  const CreateGoalScreen({
    super.key,
    this.goalToEdit,
  });

  @override
  State<CreateGoalScreen> createState() => _CreateGoalScreenState();
}

class _CreateGoalScreenState extends State<CreateGoalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _targetHoursController = TextEditingController();
  
  GoalPriority _selectedPriority = GoalPriority.medium;
  GoalTimeframe _selectedTimeframe = GoalTimeframe.total;
  String _selectedCategory = 'general';
  DateTime? _selectedDeadline;
  bool _isSubmitting = false;

  bool get isEditing => widget.goalToEdit != null;

  @override
  void initState() {
    super.initState();
    _initializeForm();
  }

  void _initializeForm() {
    if (isEditing) {
      final goal = widget.goalToEdit!;
      _titleController.text = goal.title;
      _descriptionController.text = goal.description ?? '';
      _targetHoursController.text = goal.targetHours.toString();
      _selectedPriority = goal.priority;
      _selectedTimeframe = goal.timeframe;
      _selectedCategory = goal.category;
      _selectedDeadline = goal.deadline;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _targetHoursController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeConstants.background,
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Goal' : 'Create Goal'),
        backgroundColor: ThemeConstants.background,
        elevation: 0,
        actions: [
          if (isEditing)
            IconButton(
              onPressed: _showDeleteConfirmation,
              icon: const Icon(
                LucideIcons.trash2,
                color: ThemeConstants.destructive,
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.defaultPadding),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header card
                _buildHeaderCard(),
                
                const SizedBox(height: 24),
                
                // Basic info section
                _buildBasicInfoSection(),
                
                const SizedBox(height: 24),
                
                // Goal details section
                _buildGoalDetailsSection(),
                
                const SizedBox(height: 24),
                
                // Optional settings section
                _buildOptionalSettingsSection(),
                
                const SizedBox(height: 32),
                
                // Action buttons
                _buildActionButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ThemeConstants.primary.withOpacity(0.1),
            ThemeConstants.primary.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(ThemeConstants.radiusXl),
        border: Border.all(
          color: ThemeConstants.primary.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: ThemeConstants.primary,
              borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
            ),
            child: Icon(
              isEditing ? LucideIcons.edit : LucideIcons.target,
              color: ThemeConstants.primaryForeground,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEditing ? 'Edit Your Goal' : 'Create New Goal',
                  style: ThemeConstants.headlineSmall.copyWith(
                    color: ThemeConstants.foreground,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isEditing 
                    ? 'Update your goal details and track progress'
                    : 'Set targets, track progress, and achieve more',
                  style: ThemeConstants.bodyMedium.copyWith(
                    color: ThemeConstants.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBasicInfoSection() {
    return _buildSection(
      title: 'Basic Information',
      icon: LucideIcons.info,
      children: [
        // Title field
        TextFormField(
          controller: _titleController,
          decoration: InputDecoration(
            labelText: 'Goal Title *',
            hintText: 'e.g., Learn Flutter Development',
            prefixIcon: const Icon(LucideIcons.target),
          ),
          textInputAction: TextInputAction.next,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Goal title is required';
            }
            return null;
          },
        ),
        
        const SizedBox(height: 16),
        
        // Description field
        TextFormField(
          controller: _descriptionController,
          decoration: InputDecoration(
            labelText: 'Description (Optional)',
            hintText: 'Describe what you want to achieve...',
            prefixIcon: const Icon(LucideIcons.fileText),
          ),
          maxLines: 3,
          textInputAction: TextInputAction.next,
        ),
      ],
    );
  }

  Widget _buildGoalDetailsSection() {
    return _buildSection(
      title: 'Goal Details',
      icon: LucideIcons.settings,
      children: [
        // Priority selection
        _buildPrioritySelector(),
        
        const SizedBox(height: 20),
        
        // Target hours and timeframe
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextFormField(
                controller: _targetHoursController,
                decoration: InputDecoration(
                  labelText: 'Target Hours *',
                  hintText: '10',
                  prefixIcon: const Icon(LucideIcons.clock),
                ),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Target hours required';
                  }
                  final hours = double.tryParse(value);
                  if (hours == null || hours <= 0) {
                    return 'Enter valid hours';
                  }
                  if (hours > 1000) {
                    return 'Max 1000 hours';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 3,
              child: _buildTimeframeSelector(),
            ),
          ],
        ),
        
        const SizedBox(height: 20),
        
        // Category field
        TextFormField(
          initialValue: _selectedCategory,
          decoration: InputDecoration(
            labelText: 'Category',
            hintText: 'e.g., Work, Study, Personal',
            prefixIcon: const Icon(LucideIcons.tag),
          ),
          textInputAction: TextInputAction.next,
          onChanged: (value) => _selectedCategory = value.trim().isEmpty ? 'general' : value.trim(),
        ),
      ],
    );
  }

  Widget _buildOptionalSettingsSection() {
    return _buildSection(
      title: 'Optional Settings',
      icon: LucideIcons.calendar,
      children: [
        // Deadline selector
        _buildDeadlineSelector(),
      ],
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ThemeConstants.background,
        borderRadius: BorderRadius.circular(ThemeConstants.radiusXl),
        border: Border.all(
          color: ThemeConstants.border.withOpacity(0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: ThemeConstants.foreground.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: ThemeConstants.primary,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: ThemeConstants.titleMedium.copyWith(
                  color: ThemeConstants.foreground,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildPrioritySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Priority Level',
          style: ThemeConstants.titleSmall.copyWith(
            color: ThemeConstants.foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: GoalPriority.values.map((priority) {
            final isSelected = _selectedPriority == priority;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _selectedPriority = priority),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected 
                        ? _getGoalPriorityColor(priority).withOpacity(0.1)
                        : ThemeConstants.muted.withOpacity(0.3),
                      border: Border.all(
                        color: isSelected 
                          ? _getGoalPriorityColor(priority)
                          : ThemeConstants.border.withOpacity(0.5),
                        width: isSelected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          _getPriorityIcon(priority),
                          color: _getGoalPriorityColor(priority),
                          size: 20,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          priority.displayName,
                          style: ThemeConstants.bodySmall.copyWith(
                            color: _getGoalPriorityColor(priority),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildTimeframeSelector() {
    return DropdownButtonFormField<GoalTimeframe>(
      value: _selectedTimeframe,
      decoration: InputDecoration(
        labelText: 'Timeframe',
        prefixIcon: const Icon(LucideIcons.calendar),
      ),
      items: GoalTimeframe.values.map((timeframe) {
        return DropdownMenuItem(
          value: timeframe,
          child: Text(timeframe.displayName),
        );
      }).toList(),
      onChanged: (value) => setState(() => _selectedTimeframe = value!),
    );
  }

  Widget _buildDeadlineSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Deadline (Optional)',
                style: ThemeConstants.titleSmall.copyWith(
                  color: ThemeConstants.foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (_selectedDeadline != null)
              TextButton(
                onPressed: () => setState(() => _selectedDeadline = null),
                child: const Text('Clear'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _selectDeadline,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ThemeConstants.muted.withOpacity(0.3),
              borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
              border: Border.all(
                color: ThemeConstants.border.withOpacity(0.5),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.calendar,
                  color: ThemeConstants.mutedForeground,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Text(
                  _selectedDeadline != null
                    ? '${_selectedDeadline!.day}/${_selectedDeadline!.month}/${_selectedDeadline!.year}'
                    : 'Select deadline date',
                  style: ThemeConstants.bodyMedium.copyWith(
                    color: _selectedDeadline != null
                      ? ThemeConstants.foreground
                      : ThemeConstants.mutedForeground,
                  ),
                ),
                const Spacer(),
                Icon(
                  LucideIcons.chevronRight,
                  color: ThemeConstants.mutedForeground,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submitForm,
          style: ElevatedButton.styleFrom(
            backgroundColor: ThemeConstants.primary,
            foregroundColor: ThemeConstants.primaryForeground,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Text(isEditing ? 'Update Goal' : 'Create Goal'),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Future<void> _selectDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDeadline ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null) {
      setState(() => _selectedDeadline = date);
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final goalProvider = Provider.of<GoalProvider>(context, listen: false);
      
      if (isEditing) {
        await goalProvider.updateGoal(
          widget.goalToEdit!.id,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim().isEmpty 
            ? null 
            : _descriptionController.text.trim(),
          priority: _selectedPriority,
          targetHours: double.parse(_targetHoursController.text),
          timeframe: _selectedTimeframe,
          category: _selectedCategory,
          deadline: _selectedDeadline,
        );
      } else {
        final request = CreateGoalRequest(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim().isEmpty 
            ? null 
            : _descriptionController.text.trim(),
          priority: _selectedPriority,
          targetHours: double.parse(_targetHoursController.text),
          timeframe: _selectedTimeframe,
          category: _selectedCategory,
          deadline: _selectedDeadline,
        );

        await goalProvider.createGoal(request);
      }

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditing ? 'Goal updated successfully!' : 'Goal created successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: ThemeConstants.destructive,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Goal'),
        content: const Text('Are you sure you want to delete this goal? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              final goalProvider = Provider.of<GoalProvider>(context, listen: false);
              final success = await goalProvider.deleteGoal(widget.goalToEdit!.id);
              if (success && mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Goal deleted successfully')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: ThemeConstants.destructive,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Color _getGoalPriorityColor(GoalPriority priority) {
    switch (priority) {
      case GoalPriority.high:
        return ThemeConstants.primary;
      case GoalPriority.medium:
        return const Color(0xFFd97757);
      case GoalPriority.low:
        return ThemeConstants.mutedForeground;
    }
  }

  IconData _getPriorityIcon(GoalPriority priority) {
    switch (priority) {
      case GoalPriority.high:
        return LucideIcons.chevronUp;
      case GoalPriority.medium:
        return LucideIcons.minus;
      case GoalPriority.low:
        return LucideIcons.chevronDown;
    }
  }
}