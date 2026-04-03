import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/task_provider.dart';
import '../providers/theme_provider.dart';
import '../repositories/task_repository.dart';
import '../services/export_service.dart';
import 'today_tasks_screen.dart';
import 'completed_tasks_screen.dart';
import 'repeated_tasks_screen.dart';
import 'add_task_screen.dart';

/// Main home screen with bottom navigation for three task views
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  // Three main views
  static const List<Widget> _screens = [
    TodayTasksScreen(),
    CompletedTasksScreen(),
    RepeatedTasksScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _showExportMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.table_chart),
              title: const Text('Export to CSV'),
              onTap: () {
                Navigator.pop(context);
                _exportToCSV(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: const Text('Export to PDF'),
              onTap: () {
                Navigator.pop(context);
                _exportToPDF(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.email),
              title: const Text('Export via Email'),
              onTap: () {
                Navigator.pop(context);
                _exportViaEmail(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportToCSV(BuildContext context) async {
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      final taskProvider = Provider.of<TaskProvider>(context, listen: false);
      final tasks = taskProvider.allTasks;

      // Get export service (we'll need to pass it through or create it here)
      final taskRepository = TaskRepositoryImpl();
      final exportService = ExportServiceImpl(taskRepository);
      
      final filePath = await exportService.exportToCSV(tasks);

      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
        
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Export Successful'),
            content: Text('Tasks exported to:\n$filePath'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _exportToPDF(BuildContext context) async {
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      final taskProvider = Provider.of<TaskProvider>(context, listen: false);
      final tasks = taskProvider.allTasks;

      // Get export service
      final taskRepository = TaskRepositoryImpl();
      final exportService = ExportServiceImpl(taskRepository);
      
      final filePath = await exportService.exportToPDF(tasks);

      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
        
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Export Successful'),
            content: Text('Tasks exported to:\n$filePath'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _exportViaEmail(BuildContext context) async {
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      final taskProvider = Provider.of<TaskProvider>(context, listen: false);
      final tasks = taskProvider.allTasks;

      // Get export service
      final taskRepository = TaskRepositoryImpl();
      final exportService = ExportServiceImpl(taskRepository);
      
      await exportService.exportViaEmail(tasks);

      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Opening email client...')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Todo App'),
        actions: [
          // Theme toggle button
          Semantics(
            label: themeProvider.isDarkMode(context)
                ? 'Switch to light mode'
                : 'Switch to dark mode',
            button: true,
            child: IconButton(
              icon: Icon(
                themeProvider.isDarkMode(context)
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
              ),
              onPressed: () => themeProvider.toggleTheme(),
              tooltip: 'Toggle theme',
            ),
          ),
          // Export menu button
          Semantics(
            label: 'Export tasks menu',
            button: true,
            child: IconButton(
              icon: const Icon(Icons.file_download_outlined),
              onPressed: () => _showExportMenu(context),
              tooltip: 'Export tasks',
            ),
          ),
        ],
      ),
      body: _screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.check_circle_outline),
            selectedIcon: Icon(Icons.check_circle),
            label: 'Completed',
          ),
          NavigationDestination(
            icon: Icon(Icons.repeat_outlined),
            selectedIcon: Icon(Icons.repeat),
            label: 'Repeated',
          ),
        ],
      ),
      floatingActionButton: Semantics(
        label: 'Add new task',
        button: true,
        child: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AddTaskScreen(),
              ),
            );
          },
          tooltip: 'Add task',
          icon: const Icon(Icons.add),
          label: const Text('New Task'),
        ),
      ),
    );
  }
}
