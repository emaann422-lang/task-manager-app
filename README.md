# State Management Providers

This directory contains the state management providers for the Task Management Application using the Provider package.

## Providers

### TaskProvider

Manages task state throughout the application. Provides:

- Task lists for different views (today, completed, repeated)
- CRUD operations for tasks
- Subtask management
- Progress tracking
- Loading and error states
- Reactive UI updates

**Usage Example:**

```dart
// Access the provider
final taskProvider = Provider.of<TaskProvider>(context);

// Or use Consumer for reactive updates
Consumer<TaskProvider>(
  builder: (context, taskProvider, child) {
    if (taskProvider.isLoading) {
      return CircularProgressIndicator();
    }

    return ListView.builder(
      itemCount: taskProvider.todayTasks.length,
      itemBuilder: (context, index) {
        final task = taskProvider.todayTasks[index];
        return ListTile(title: Text(task.title));
      },
    );
  },
)

// Create a task
await taskProvider.createTask(newTask);

// Complete a task
await taskProvider.completeTask(taskId);
```

### ThemeProvider

Manages theme state and persistence. Provides:

- Current theme mode (light/dark/system)
- Theme switching functionality
- Theme persistence
- Light and dark theme data

**Usage Example:**

```dart
// Access the provider
final themeProvider = Provider.of<ThemeProvider>(context);

// Toggle theme
IconButton(
  icon: Icon(Icons.brightness_6),
  onPressed: () => themeProvider.toggleTheme(),
)

// Set specific theme
await themeProvider.setThemeMode(ThemeMode.dark);

// Check if dark mode
final isDark = themeProvider.isDarkMode(context);
```

## Architecture

The providers follow the Repository pattern:

```
UI (Widgets)
  ↓
Providers (State Management)
  ↓
Services (Business Logic)
  ↓
Repositories (Data Access)
  ↓
Database (SQLite)
```

## Benefits

1. **Separation of Concerns**: UI logic is separated from business logic
2. **Reactive Updates**: UI automatically updates when state changes
3. **Testability**: Providers can be easily tested in isolation
4. **Scalability**: Easy to add new features and state
5. **Performance**: Only widgets that depend on changed state rebuild
