// Example usage patterns for TaskProvider and ThemeProvider
// These examples demonstrate how to use the state management providers in UI components

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'task_provider.dart';
import 'theme_provider.dart';
import '../models/task.dart';

/// Example 1: Displaying a list of today's tasks with reactive updates
class TodayTasksListExample extends StatelessWidget {
  const TodayTasksListExample({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<TaskProvider>(
      builder: (context, taskProvider, child) {
        // Show loading indicator while tasks are being loaded
        if (taskProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        // Show error message if there's an error
        if (taskProvider.error != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Error: ${taskProvider.error}'),
                ElevatedButton(
                  onPressed: () => taskProvider.loadTasks(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        // Show empty state if no tasks
        if (taskProvider.todayTasks.isEmpty) {
          return const Center(
            child: Text('No tasks for today'),
          );
        }

        // Display tasks
        return ListView.builder(
          itemCount: taskProvider.todayTasks.length,
          itemBuilder: (context, index) {
            final task = taskProvider.todayTasks[index];
            return ListTile(
              title: Text(task.title),
              subtitle: task.description != null 
                  ? Text(task.description!) 
                  : null,
              trailing: Checkbox(
                value: task.isCompleted,
                onChanged: (value) async {
                  if (value == true) {
                    await taskProvider.completeTask(task.id!);
                  } else {
                    await taskProvider.uncompleteTask(task.id!);
                  }
                },
              ),
            );
          },
        );
      },
    );
  }
}

/// Example 2: Creating a new task
class CreateTaskExample extends StatefulWidget {
  const CreateTaskExample({super.key});

  @override
  State<CreateTaskExample> createState() => _CreateTaskExampleState();
}

class _CreateTaskExampleState extends State<CreateTaskExample> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Task Title',
              hintText: 'Enter task title',
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _descriptionController,
            decoration: const InputDecoration(
              labelText: 'Description',
              hintText: 'Enter task description',
            ),
            maxLines: 3,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () async {
              final title = _titleController.text.trim();
              if (title.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a title')),
                );
                return;
              }

              final task = Task(
                title: title,
                description: _descriptionController.text.trim().isEmpty 
                    ? null 
                    : _descriptionController.text.trim(),
                createdAt: DateTime.now(),
                updatedAt: DateTime.now(),
              );

              final createdTask = await taskProvider.createTask(task);
              
              if (createdTask != null) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Task created successfully')),
                  );
                  Navigator.pop(context);
                }
              } else if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(taskProvider.error ?? 'Failed to create task'),
                  ),
                );
              }
            },
            child: const Text('Create Task'),
          ),
        ],
      ),
    );
  }
}

/// Example 3: Theme toggle button
class ThemeToggleExample extends StatelessWidget {
  const ThemeToggleExample({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        final isDark = themeProvider.isDarkMode(context);
        
        return IconButton(
          icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
          onPressed: () => themeProvider.toggleTheme(),
          tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
        );
      },
    );
  }
}

/// Example 4: Task progress indicator with subtasks
class TaskProgressExample extends StatelessWidget {
  final int taskId;

  const TaskProgressExample({
    super.key,
    required this.taskId,
  });

  @override
  Widget build(BuildContext context) {
    final taskProvider = Provider.of<TaskProvider>(context);
    
    return FutureBuilder<double>(
      future: taskProvider.getTaskProgress(taskId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final progress = snapshot.data!;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Progress: ${progress.toStringAsFixed(0)}%'),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress / 100,
              backgroundColor: Colors.grey[300],
            ),
          ],
        );
      },
    );
  }
}

/// Example 5: Accessing provider without rebuilding (for actions)
class TaskActionExample extends StatelessWidget {
  final int taskId;

  const TaskActionExample({
    super.key,
    required this.taskId,
  });

  @override
  Widget build(BuildContext context) {
    // Use listen: false to access provider without rebuilding on changes
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);

    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.delete),
          onPressed: () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Delete Task'),
                content: const Text('Are you sure you want to delete this task?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            );

            if (confirmed == true) {
              final success = await taskProvider.deleteTask(taskId);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success 
                          ? 'Task deleted successfully' 
                          : 'Failed to delete task',
                    ),
                  ),
                );
              }
            }
          },
        ),
        IconButton(
          icon: const Icon(Icons.check),
          onPressed: () async {
            await taskProvider.completeTask(taskId);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Task completed')),
              );
            }
          },
        ),
      ],
    );
  }
}

/// Example 6: Multiple views with filtering
class TaskViewsExample extends StatefulWidget {
  const TaskViewsExample({super.key});

  @override
  State<TaskViewsExample> createState() => _TaskViewsExampleState();
}

class _TaskViewsExampleState extends State<TaskViewsExample> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks'),
        actions: const [ThemeToggleExample()],
      ),
      body: Consumer<TaskProvider>(
        builder: (context, taskProvider, child) {
          List<Task> tasks;
          String emptyMessage;

          switch (_selectedIndex) {
            case 0:
              tasks = taskProvider.todayTasks;
              emptyMessage = 'No tasks for today';
              break;
            case 1:
              tasks = taskProvider.completedTasks;
              emptyMessage = 'No completed tasks';
              break;
            case 2:
              tasks = taskProvider.repeatedTasks;
              emptyMessage = 'No repeated tasks';
              break;
            default:
              tasks = [];
              emptyMessage = '';
          }

          if (taskProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (tasks.isEmpty) {
            return Center(child: Text(emptyMessage));
          }

          return ListView.builder(
            itemCount: tasks.length,
            itemBuilder: (context, index) {
              final task = tasks[index];
              return Card(
                margin: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: ListTile(
                  title: Text(task.title),
                  subtitle: task.description != null 
                      ? Text(task.description!) 
                      : null,
                  trailing: TaskActionExample(taskId: task.id!),
                ),
              );
            },
          );
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.today),
            label: 'Today',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.check_circle),
            label: 'Completed',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.repeat),
            label: 'Repeated',
          ),
        ],
      ),
    );
  }
}
