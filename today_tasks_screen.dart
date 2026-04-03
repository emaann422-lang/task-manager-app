import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/task_provider.dart';
import '../widgets/task_list_view.dart';
import '../widgets/empty_state_widget.dart';

/// Screen displaying tasks due today
class TodayTasksScreen extends StatelessWidget {
  const TodayTasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<TaskProvider>(
      builder: (context, taskProvider, child) {
        if (taskProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (taskProvider.error != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                Text(
                  taskProvider.error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => taskProvider.loadTasks(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final tasks = taskProvider.todayTasks;

        if (tasks.isEmpty) {
          return const EmptyStateWidget(
            icon: Icons.today,
            title: 'No tasks for today',
            message: 'Add a task with today\'s date to see it here',
          );
        }

        return TaskListView(tasks: tasks);
      },
    );
  }
}
