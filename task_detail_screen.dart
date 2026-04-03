import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/task.dart';
import '../models/repeat_settings.dart';
import '../providers/task_provider.dart';
import '../repositories/task_repository.dart';
import '../widgets/subtask_list_widget.dart';
import '../widgets/progress_bar_widget.dart';
import 'edit_task_screen.dart';

/// Screen displaying full task details with subtasks
class TaskDetailScreen extends StatefulWidget {
  final int taskId;

  const TaskDetailScreen({
    super.key,
    required this.taskId,
  });

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  Task? _task;
  double _progress = 0.0;
  int _completedSubtasks = 0;
  int _totalSubtasks = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTask();
  }

  Future<void> _loadTask() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final taskProvider = Provider.of<TaskProvider>(context, listen: false);
      final task = taskProvider.getTaskById(widget.taskId);
      
      if (task != null) {
        final progress = await taskProvider.getTaskProgress(widget.taskId);
        
        // Get subtask counts
        final taskRepository = TaskRepositoryImpl();
        final subtasks = await taskRepository.getSubtasksByTaskId(widget.taskId);
        final completed = subtasks.where((s) => s.isCompleted).length;
        
        if (mounted) {
          setState(() {
            _task = task;
            _progress = progress;
            _completedSubtasks = completed;
            _totalSubtasks = subtasks.length;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Task not found')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load task: $e')),
        );
      }
    }
  }

  Future<void> _deleteTask() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Task'),
        content: const Text('Are you sure you want to delete this task?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final taskProvider = Provider.of<TaskProvider>(context, listen: false);
      final success = await taskProvider.deleteTask(widget.taskId);

      if (mounted) {
        if (success) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Task deleted')),
          );
        } else if (taskProvider.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(taskProvider.error!)),
          );
          taskProvider.clearError();
        }
      }
    }
  }

  Future<void> _editTask() async {
    if (_task == null) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditTaskScreen(task: _task!),
      ),
    );

    // Reload task after editing
    await _loadTask();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Task Details'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_task == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Task Details'),
        ),
        body: const Center(
          child: Text('Task not found'),
        ),
      );
    }

    final dateFormat = DateFormat('MMM dd, yyyy');
    final timeFormat = DateFormat('HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: _editTask,
            tooltip: 'Edit task',
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _deleteTask,
            tooltip: 'Delete task',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadTask,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Task title
            Text(
              _task!.title,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    decoration: _task!.isCompleted
                        ? TextDecoration.lineThrough
                        : null,
                  ),
            ),
            const SizedBox(height: 8),

            // Completion status chip
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(
                label: Text(_task!.isCompleted ? 'Completed' : 'Pending'),
                backgroundColor: _task!.isCompleted
                    ? Colors.green.shade100
                    : Colors.blue.shade100,
                labelStyle: TextStyle(
                  color: _task!.isCompleted
                      ? Colors.green.shade900
                      : Colors.blue.shade900,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Description
            if (_task!.description != null &&
                _task!.description!.isNotEmpty) ...[
              Text(
                'Description',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                _task!.description!,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
            ],

            // Due date and time
            if (_task!.dueDate != null) ...[
              Text(
                'Due Date',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.calendar_today, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    dateFormat.format(_task!.dueDate!),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  if (_task!.dueTime != null) ...[
                    const SizedBox(width: 16),
                    const Icon(Icons.access_time, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      timeFormat.format(_task!.dueTime!),
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
            ],

            // Recurring task information
            if (_task!.repeatSettings != null &&
                _task!.repeatSettings!.type != RepeatType.none) ...[
              Text(
                'Repeat Settings',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.repeat, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            _getRepeatTypeLabel(_task!.repeatSettings!.type),
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ],
                      ),
                      if (_task!.repeatSettings!.type == RepeatType.weekly &&
                          _task!.repeatSettings!.daysOfWeek != null &&
                          _task!.repeatSettings!.daysOfWeek!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Days: ${_formatDaysOfWeek(_task!.repeatSettings!.daysOfWeek!)}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Progress bar (if there are subtasks)
            if (_totalSubtasks > 0) ...[
              ProgressBarWidget(
                progress: _progress,
                completedCount: _completedSubtasks,
                totalCount: _totalSubtasks,
              ),
              const SizedBox(height: 16),
            ],

            // Subtasks section
            Text(
              'Subtasks',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            SubtaskListWidget(
              taskId: widget.taskId,
              onSubtaskChanged: _loadTask,
            ),
            const SizedBox(height: 16),

            // Timestamps
            const Divider(),
            const SizedBox(height: 8),
            Text(
              'Created: ${dateFormat.format(_task!.createdAt)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Updated: ${dateFormat.format(_task!.updatedAt)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  String _getRepeatTypeLabel(RepeatType type) {
    switch (type) {
      case RepeatType.daily:
        return 'Daily';
      case RepeatType.weekly:
        return 'Weekly';
      case RepeatType.none:
        return 'None';
    }
  }

  String _formatDaysOfWeek(List<int> days) {
    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days.map((d) => dayNames[d - 1]).join(', ');
  }
}
