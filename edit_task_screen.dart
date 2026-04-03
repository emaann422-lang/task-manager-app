import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/task.dart';
import '../models/repeat_settings.dart';
import '../providers/task_provider.dart';

/// Screen for editing an existing task
class EditTaskScreen extends StatefulWidget {
  final Task task;

  const EditTaskScreen({
    super.key,
    required this.task,
  });

  @override
  State<EditTaskScreen> createState() => _EditTaskScreenState();
}

class _EditTaskScreenState extends State<EditTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;

  DateTime? _dueDate;
  TimeOfDay? _dueTime;
  RepeatType _repeatType = RepeatType.none;
  List<int> _selectedDays = [];
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task.title);
    _descriptionController =
        TextEditingController(text: widget.task.description ?? '');
    _dueDate = widget.task.dueDate;
    
    if (widget.task.dueTime != null) {
      _dueTime = TimeOfDay.fromDateTime(widget.task.dueTime!);
    }

    if (widget.task.repeatSettings != null) {
      _repeatType = widget.task.repeatSettings!.type;
      _selectedDays = widget.task.repeatSettings!.daysOfWeek ?? [];
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );

    if (picked != null) {
      setState(() {
        _dueDate = picked;
      });
    }
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _dueTime ?? TimeOfDay.now(),
    );

    if (picked != null) {
      setState(() {
        _dueTime = picked;
      });
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Validate weekly repeat has selected days
    if (_repeatType == RepeatType.weekly && _selectedDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one day for weekly repeat'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // Create repeat settings if needed
      RepeatSettings? repeatSettings;
      if (_repeatType != RepeatType.none) {
        repeatSettings = RepeatSettings(
          type: _repeatType,
          daysOfWeek: _repeatType == RepeatType.weekly && _selectedDays.isNotEmpty
              ? _selectedDays
              : null,
        );
      }

      // Combine date and time if both are set
      DateTime? dueDateTime;
      if (_dueDate != null) {
        if (_dueTime != null) {
          dueDateTime = DateTime(
            _dueDate!.year,
            _dueDate!.month,
            _dueDate!.day,
            _dueTime!.hour,
            _dueTime!.minute,
          );
        } else {
          dueDateTime = _dueDate;
        }
      }

      final updatedTask = widget.task.copyWith(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        dueDate: dueDateTime,
        dueTime: _dueTime != null && dueDateTime != null ? dueDateTime : null,
        repeatSettings: repeatSettings,
      );

      final taskProvider = Provider.of<TaskProvider>(context, listen: false);
      final result = await taskProvider.updateTask(updatedTask);

      if (mounted) {
        if (result != null) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Task updated successfully')),
          );
        } else if (taskProvider.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(taskProvider.error!)),
          );
          taskProvider.clearError();
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Task'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Title field
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title *',
                hintText: 'Enter task title',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Title is required';
                }
                return null;
              },
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 16),

            // Description field
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Enter task description (optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 16),

            // Due date selector
            ListTile(
              title: const Text('Due Date'),
              subtitle: Text(
                _dueDate != null
                    ? DateFormat('MMM dd, yyyy').format(_dueDate!)
                    : 'No date set',
              ),
              leading: const Icon(Icons.calendar_today),
              trailing: _dueDate != null
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        setState(() {
                          _dueDate = null;
                          _dueTime = null;
                        });
                      },
                    )
                  : null,
              onTap: _selectDate,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            const SizedBox(height: 16),

            // Due time selector (only if date is set)
            if (_dueDate != null)
              ListTile(
                title: const Text('Due Time'),
                subtitle: Text(
                  _dueTime != null
                      ? _dueTime!.format(context)
                      : 'No time set',
                ),
                leading: const Icon(Icons.access_time),
                trailing: _dueTime != null
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _dueTime = null;
                          });
                        },
                      )
                    : null,
                onTap: _selectTime,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
              ),
            if (_dueDate != null) const SizedBox(height: 16),

            // Repeat settings
            const Text(
              'Repeat',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SegmentedButton<RepeatType>(
              segments: const [
                ButtonSegment(
                  value: RepeatType.none,
                  label: Text('None'),
                ),
                ButtonSegment(
                  value: RepeatType.daily,
                  label: Text('Daily'),
                ),
                ButtonSegment(
                  value: RepeatType.weekly,
                  label: Text('Weekly'),
                ),
              ],
              selected: {_repeatType},
              onSelectionChanged: (Set<RepeatType> selected) {
                setState(() {
                  _repeatType = selected.first;
                  if (_repeatType != RepeatType.weekly) {
                    _selectedDays.clear();
                  }
                });
              },
            ),
            const SizedBox(height: 16),

            // Day selection for weekly repeat
            if (_repeatType == RepeatType.weekly) ...[
              Row(
                children: [
                  const Text(
                    'Select Days',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    '*',
                    style: TextStyle(color: Colors.red, fontSize: 14),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  _buildDayChip('Mon', 1),
                  _buildDayChip('Tue', 2),
                  _buildDayChip('Wed', 3),
                  _buildDayChip('Thu', 4),
                  _buildDayChip('Fri', 5),
                  _buildDayChip('Sat', 6),
                  _buildDayChip('Sun', 7),
                ],
              ),
              if (_selectedDays.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Please select at least one day',
                    style: TextStyle(
                      color: Colors.orange.shade700,
                      fontSize: 12,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
            ],

            // Submit button
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isSubmitting ? null : _submitForm,
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Update Task'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayChip(String label, int day) {
    final isSelected = _selectedDays.contains(day);
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          if (selected) {
            _selectedDays.add(day);
            _selectedDays.sort();
          } else {
            _selectedDays.remove(day);
          }
        });
      },
    );
  }
}
