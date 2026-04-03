import '../database/database_helper.dart';
import '../models/task.dart';
import '../models/subtask.dart';
import '../utils/date_utils.dart' as date_utils;

abstract class TaskRepository {
  Future<int> insertTask(Task task);
  Future<Task?> getTaskById(int id);
  Future<List<Task>> getAllTasks();
  Future<List<Task>> getTodayTasks();
  Future<List<Task>> getCompletedTasks();
  Future<List<Task>> getRepeatedTasks();
  Future<int> updateTask(Task task);
  Future<int> deleteTask(int id);

  Future<int> insertSubtask(Subtask subtask);
  Future<List<Subtask>> getSubtasksByTaskId(int taskId);
  Future<int> updateSubtask(Subtask subtask);
  Future<int> deleteSubtask(int id);
  Future<int> deleteSubtasksByTaskId(int taskId);
}

class TaskRepositoryImpl implements TaskRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  @override
  Future<int> insertTask(Task task) async {
    try {
      final db = await _dbHelper.database;
      return await db.insert('tasks', task.toMap());
    } catch (e) {
      throw Exception('Failed to insert task: $e');
    }
  }

  @override
  Future<Task?> getTaskById(int id) async {
    try {
      final db = await _dbHelper.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'tasks',
        where: 'id = ?',
        whereArgs: [id],
      );

      if (maps.isEmpty) {
        return null;
      }

      return Task.fromMap(maps.first);
    } catch (e) {
      throw Exception('Failed to get task by ID: $e');
    }
  }

  @override
  Future<List<Task>> getAllTasks() async {
    try {
      final db = await _dbHelper.database;
      final List<Map<String, dynamic>> maps = await db.query('tasks');

      return List.generate(maps.length, (i) {
        return Task.fromMap(maps[i]);
      });
    } catch (e) {
      throw Exception('Failed to get all tasks: $e');
    }
  }

  @override
  Future<List<Task>> getTodayTasks() async {
    try {
      final db = await _dbHelper.database;
      final now = DateTime.now();
      final todayStart = date_utils.DateUtils.startOfDay(now).millisecondsSinceEpoch;
      final todayEnd = date_utils.DateUtils.endOfDay(now).millisecondsSinceEpoch;

      final List<Map<String, dynamic>> maps = await db.query(
        'tasks',
        where: 'due_date >= ? AND due_date <= ? AND is_completed = 0',
        whereArgs: [todayStart, todayEnd],
      );

      return List.generate(maps.length, (i) {
        return Task.fromMap(maps[i]);
      });
    } catch (e) {
      throw Exception('Failed to get today tasks: $e');
    }
  }

  @override
  Future<List<Task>> getCompletedTasks() async {
    try {
      final db = await _dbHelper.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'tasks',
        where: 'is_completed = 1',
      );

      return List.generate(maps.length, (i) {
        return Task.fromMap(maps[i]);
      });
    } catch (e) {
      throw Exception('Failed to get completed tasks: $e');
    }
  }

  @override
  Future<List<Task>> getRepeatedTasks() async {
    try {
      final db = await _dbHelper.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'tasks',
        where: 'repeat_type IS NOT NULL AND repeat_type != ?',
        whereArgs: ['none'],
      );

      return List.generate(maps.length, (i) {
        return Task.fromMap(maps[i]);
      });
    } catch (e) {
      throw Exception('Failed to get repeated tasks: $e');
    }
  }

  @override
  Future<int> updateTask(Task task) async {
    try {
      final db = await _dbHelper.database;
      return await db.update(
        'tasks',
        task.toMap(),
        where: 'id = ?',
        whereArgs: [task.id],
      );
    } catch (e) {
      throw Exception('Failed to update task: $e');
    }
  }

  @override
  Future<int> deleteTask(int id) async {
    try {
      final db = await _dbHelper.database;
      // Delete associated subtasks first (cascade delete)
      await deleteSubtasksByTaskId(id);
      // Delete the task
      return await db.delete(
        'tasks',
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      throw Exception('Failed to delete task: $e');
    }
  }

  @override
  Future<int> insertSubtask(Subtask subtask) async {
    try {
      final db = await _dbHelper.database;
      return await db.insert('subtasks', subtask.toMap());
    } catch (e) {
      throw Exception('Failed to insert subtask: $e');
    }
  }

  @override
  Future<List<Subtask>> getSubtasksByTaskId(int taskId) async {
    try {
      final db = await _dbHelper.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'subtasks',
        where: 'task_id = ?',
        whereArgs: [taskId],
        orderBy: 'order_index ASC',
      );

      return List.generate(maps.length, (i) {
        return Subtask.fromMap(maps[i]);
      });
    } catch (e) {
      throw Exception('Failed to get subtasks: $e');
    }
  }

  @override
  Future<int> updateSubtask(Subtask subtask) async {
    try {
      final db = await _dbHelper.database;
      return await db.update(
        'subtasks',
        subtask.toMap(),
        where: 'id = ?',
        whereArgs: [subtask.id],
      );
    } catch (e) {
      throw Exception('Failed to update subtask: $e');
    }
  }

  @override
  Future<int> deleteSubtask(int id) async {
    try {
      final db = await _dbHelper.database;
      return await db.delete(
        'subtasks',
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      throw Exception('Failed to delete subtask: $e');
    }
  }

  @override
  Future<int> deleteSubtasksByTaskId(int taskId) async {
    try {
      final db = await _dbHelper.database;
      return await db.delete(
        'subtasks',
        where: 'task_id = ?',
        whereArgs: [taskId],
      );
    } catch (e) {
      throw Exception('Failed to delete subtasks by task ID: $e');
    }
  }
}
