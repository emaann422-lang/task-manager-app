import 'package:flutter/foundation.dart';
import '../models/task.dart';
import '../models/subtask.dart';
import '../services/task_service.dart';
import '../services/notification_service.dart';

/// Provider for managing task state throughout the application
/// Handles task CRUD operations and reactive UI updates
class TaskProvider extends ChangeNotifier {
  final TaskService _taskService;
  final NotificationService _notificationService;

  // Task lists for different views
  List<Task> _allTasks = [];
  List<Task> _todayTasks = [];
  List<Task> _completedTasks = [];
  List<Task> _repeatedTasks = [];

  // Loading state
  bool _isLoading = false;

  // Error state
  String? _error;

  TaskProvider(this._taskService, this._notificationService);

  // Getters
  List<Task> get allTasks => List.unmodifiable(_allTasks);
  List<Task> get todayTasks => List.unmodifiable(_todayTasks);
  List<Task> get completedTasks => List.unmodifiable(_completedTasks);
  List<Task> get repeatedTasks => List.unmodifiable(_repeatedTasks);
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Initialize and load all tasks from the database
  Future<void> loadTasks() async {
    _setLoading(true);
    _clearError();

    try {
      // Load all task lists in parallel
      final results = await Future.wait([
        _taskService.getTodayTasks(),
        _taskService.getCompletedTasks(),
        _taskService.getRepeatedTasks(),
      ]);

      _todayTasks = results[0];
      _completedTasks = results[1];
      _repeatedTasks = results[2];

      // Combine all tasks (avoiding duplicates)
      final allTasksSet = <int, Task>{};
      for (final task in [..._todayTasks, ..._completedTasks, ..._repeatedTasks]) {
        if (task.id != null) {
          allTasksSet[task.id!] = task;
        }
      }
      _allTasks = allTasksSet.values.toList();

      notifyListeners();
    } catch (e) {
      _setError('Failed to load tasks: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Create a new task
  Future<Task?> createTask(Task task) async {
    _clearError();

    try {
      final createdTask = await _taskService.createTask(task);
      
      // Schedule notification if task has due date and time
      if (createdTask.dueDate != null && createdTask.dueTime != null) {
        try {
          await _notificationService.scheduleNotification(createdTask);
        } catch (e) {
          // Log notification error but don't fail task creation
          debugPrint('Failed to schedule notification: $e');
        }
      }
      
      // Reload tasks to update all views
      await loadTasks();
      
      return createdTask;
    } catch (e) {
      _setError('Failed to create task: $e');
      return null;
    }
  }

  /// Update an existing task
  Future<Task?> updateTask(Task task) async {
    _clearError();

    try {
      final updatedTask = await _taskService.updateTask(task);
      
      // Reschedule notification if task has due date and time
      if (updatedTask.dueDate != null && updatedTask.dueTime != null) {
        try {
          await _notificationService.rescheduleNotification(updatedTask);
        } catch (e) {
          // Log notification error but don't fail task update
          debugPrint('Failed to reschedule notification: $e');
        }
      } else if (updatedTask.id != null) {
        // Cancel notification if due date/time was removed
        try {
          await _notificationService.cancelNotification(updatedTask.id!);
        } catch (e) {
          debugPrint('Failed to cancel notification: $e');
        }
      }
      
      // Reload tasks to update all views
      await loadTasks();
      
      return updatedTask;
    } catch (e) {
      _setError('Failed to update task: $e');
      return null;
    }
  }

  /// Delete a task
  Future<bool> deleteTask(int id) async {
    _clearError();

    try {
      // Cancel notification before deleting task
      try {
        await _notificationService.cancelNotification(id);
      } catch (e) {
        debugPrint('Failed to cancel notification: $e');
      }
      
      // Delete task (cascading subtask deletion is handled by database)
      await _taskService.deleteTask(id);
      
      // Reload tasks to update all views
      await loadTasks();
      
      return true;
    } catch (e) {
      _setError('Failed to delete task: $e');
      return false;
    }
  }

  /// Mark a task as completed
  Future<bool> completeTask(int id) async {
    _clearError();

    try {
      // Get the task before completing it to check for recurring settings
      final task = getTaskById(id);
      
      // Complete the task (this also generates next recurrence if needed)
      await _taskService.completeTask(id);
      
      // Cancel notification for completed task
      try {
        await _notificationService.cancelNotification(id);
      } catch (e) {
        debugPrint('Failed to cancel notification: $e');
      }
      
      // Reload tasks to update all views and get the new recurring instance
      await loadTasks();
      
      // If task was recurring, schedule notification for the new instance
      if (task != null && task.repeatSettings != null) {
        // Find the newly created recurring task
        final newRecurringTask = _allTasks.firstWhere(
          (t) => t.title == task.title && 
                 t.id != id && 
                 !t.isCompleted &&
                 t.repeatSettings != null,
          orElse: () => task,
        );
        
        if (newRecurringTask.id != id && 
            newRecurringTask.dueDate != null && 
            newRecurringTask.dueTime != null) {
          try {
            await _notificationService.scheduleNotification(newRecurringTask);
          } catch (e) {
            debugPrint('Failed to schedule notification for recurring task: $e');
          }
        }
      }
      
      return true;
    } catch (e) {
      _setError('Failed to complete task: $e');
      return false;
    }
  }

  /// Mark a task as uncompleted
  Future<bool> uncompleteTask(int id) async {
    _clearError();

    try {
      await _taskService.uncompleteTask(id);
      
      // Reload tasks to update all views
      await loadTasks();
      
      return true;
    } catch (e) {
      _setError('Failed to uncomplete task: $e');
      return false;
    }
  }

  /// Add a subtask to a task
  Future<Subtask?> addSubtask(int taskId, String title) async {
    _clearError();

    try {
      final subtask = await _taskService.addSubtask(taskId, title);
      
      // Reload tasks to update progress
      await loadTasks();
      
      return subtask;
    } catch (e) {
      _setError('Failed to add subtask: $e');
      return null;
    }
  }

  /// Complete a subtask
  Future<bool> completeSubtask(int subtaskId) async {
    _clearError();

    try {
      await _taskService.completeSubtask(subtaskId);
      
      // Reload tasks to update progress
      await loadTasks();
      
      return true;
    } catch (e) {
      _setError('Failed to complete subtask: $e');
      return false;
    }
  }

  /// Get task progress percentage
  Future<double> getTaskProgress(int taskId) async {
    try {
      return await _taskService.getTaskProgress(taskId);
    } catch (e) {
      _setError('Failed to get task progress: $e');
      return 0.0;
    }
  }

  /// Get a specific task by ID
  Task? getTaskById(int id) {
    try {
      return _allTasks.firstWhere((task) => task.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Clear error message
  void clearError() {
    _clearError();
  }

  // Private helper methods
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }
}
