import '../models/task.dart';
import '../models/subtask.dart';
import '../models/repeat_settings.dart';
import '../repositories/task_repository.dart';
import '../utils/date_utils.dart' as date_utils;

abstract class TaskService {
  Future<Task> createTask(Task task);
  Future<Task> updateTask(Task task);
  Future<void> deleteTask(int id);
  Future<void> completeTask(int id);
  Future<void> uncompleteTask(int id);

  Future<List<Task>> getTodayTasks();
  Future<List<Task>> getCompletedTasks();
  Future<List<Task>> getRepeatedTasks();

  Future<Subtask> addSubtask(int taskId, String title);
  Future<void> completeSubtask(int subtaskId);
  Future<double> getTaskProgress(int taskId);

  Future<Task?> generateNextRecurrence(Task completedTask);
}

class TaskServiceImpl implements TaskService {
  final TaskRepository _repository;

  TaskServiceImpl(this._repository);

  @override
  Future<Task> createTask(Task task) async {
    // Validate task title
    if (task.title.trim().isEmpty) {
      throw ArgumentError('Task title cannot be empty');
    }

    // Create task with timestamps
    final now = DateTime.now();
    final taskToCreate = task.copyWith(
      createdAt: task.createdAt,
      updatedAt: now,
    );

    final id = await _repository.insertTask(taskToCreate);
    final createdTask = await _repository.getTaskById(id);
    
    if (createdTask == null) {
      throw Exception('Failed to create task');
    }

    return createdTask;
  }

  @override
  Future<Task> updateTask(Task task) async {
    if (task.id == null) {
      throw ArgumentError('Task ID cannot be null for update');
    }

    // Validate task title
    if (task.title.trim().isEmpty) {
      throw ArgumentError('Task title cannot be empty');
    }

    // Update with new timestamp
    final now = DateTime.now();
    final taskToUpdate = task.copyWith(updatedAt: now);

    await _repository.updateTask(taskToUpdate);
    final updatedTask = await _repository.getTaskById(task.id!);
    
    if (updatedTask == null) {
      throw Exception('Failed to update task');
    }

    return updatedTask;
  }

  @override
  Future<void> deleteTask(int id) async {
    await _repository.deleteTask(id);
  }

  @override
  Future<void> completeTask(int id) async {
    final task = await _repository.getTaskById(id);
    if (task == null) {
      throw ArgumentError('Task not found');
    }

    // Mark task as completed
    final completedTask = task.copyWith(
      isCompleted: true,
      updatedAt: DateTime.now(),
    );
    await _repository.updateTask(completedTask);

    // Mark all subtasks as completed
    final subtasks = await _repository.getSubtasksByTaskId(id);
    for (final subtask in subtasks) {
      if (!subtask.isCompleted) {
        final completedSubtask = subtask.copyWith(isCompleted: true);
        await _repository.updateSubtask(completedSubtask);
      }
    }

    // Generate next recurrence if task is recurring
    if (task.repeatSettings != null && 
        task.repeatSettings!.type != RepeatType.none) {
      final nextTask = await generateNextRecurrence(task);
      if (nextTask != null) {
        await _repository.insertTask(nextTask);
      }
    }
  }

  @override
  Future<void> uncompleteTask(int id) async {
    final task = await _repository.getTaskById(id);
    if (task == null) {
      throw ArgumentError('Task not found');
    }

    final uncompletedTask = task.copyWith(
      isCompleted: false,
      updatedAt: DateTime.now(),
    );
    await _repository.updateTask(uncompletedTask);
  }

  @override
  Future<List<Task>> getTodayTasks() async {
    return await _repository.getTodayTasks();
  }

  @override
  Future<List<Task>> getCompletedTasks() async {
    return await _repository.getCompletedTasks();
  }

  @override
  Future<List<Task>> getRepeatedTasks() async {
    return await _repository.getRepeatedTasks();
  }

  @override
  Future<Subtask> addSubtask(int taskId, String title) async {
    // Get existing subtasks to determine order
    final existingSubtasks = await _repository.getSubtasksByTaskId(taskId);
    final order = existingSubtasks.length;

    final subtask = Subtask(
      taskId: taskId,
      title: title,
      order: order,
    );

    final id = await _repository.insertSubtask(subtask);
    final createdSubtask = subtask.copyWith(id: id);
    
    return createdSubtask;
  }

  @override
  Future<void> completeSubtask(int subtaskId) async {
    final subtasks = await _repository.getAllTasks();
    
    // Find the subtask across all tasks
    Subtask? targetSubtask;
    for (final task in subtasks) {
      final taskSubtasks = await _repository.getSubtasksByTaskId(task.id!);
      for (final subtask in taskSubtasks) {
        if (subtask.id == subtaskId) {
          targetSubtask = subtask;
          break;
        }
      }
      if (targetSubtask != null) break;
    }

    if (targetSubtask == null) {
      throw ArgumentError('Subtask not found');
    }

    final completedSubtask = targetSubtask.copyWith(isCompleted: true);
    await _repository.updateSubtask(completedSubtask);
  }

  @override
  Future<double> getTaskProgress(int taskId) async {
    final subtasks = await _repository.getSubtasksByTaskId(taskId);
    
    if (subtasks.isEmpty) {
      return 0.0;
    }

    final completedCount = subtasks.where((s) => s.isCompleted).length;
    return (completedCount / subtasks.length) * 100;
  }

  @override
  Future<Task?> generateNextRecurrence(Task completedTask) async {
    if (completedTask.repeatSettings == null || 
        completedTask.repeatSettings!.type == RepeatType.none) {
      return null;
    }

    final now = DateTime.now();
    final currentDate = completedTask.dueDate ?? now;
    
    // Use date utilities to calculate next occurrence
    final nextDueDate = date_utils.DateUtils.getNextOccurrence(
      currentDate,
      completedTask.repeatSettings,
    );

    if (nextDueDate == null) {
      return null;
    }

    // Create new task instance
    final nextTask = Task(
      title: completedTask.title,
      description: completedTask.description,
      dueDate: nextDueDate,
      dueTime: completedTask.dueTime,
      isCompleted: false,
      repeatSettings: completedTask.repeatSettings,
      createdAt: now,
      updatedAt: now,
    );

    return nextTask;
  }
}
