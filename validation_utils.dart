import '../models/repeat_settings.dart';

/// Utility class for input validation
class ValidationUtils {
  /// Validates a task title
  /// 
  /// Returns null if valid, or an error message if invalid
  /// 
  /// Rules:
  /// - Title must not be null
  /// - Title must not be empty
  /// - Title must not be only whitespace
  static String? validateTaskTitle(String? title) {
    if (title == null || title.isEmpty) {
      return 'Task title is required';
    }
    
    if (title.trim().isEmpty) {
      return 'Task title cannot be only whitespace';
    }
    
    return null; // Valid
  }

  /// Validates a due date
  /// 
  /// Returns null if valid, or an error message if invalid
  /// 
  /// Rules:
  /// - Due date can be null (optional field)
  /// - If provided, due date should be a valid DateTime
  /// - Optionally can check if date is not in the past (controlled by allowPastDates parameter)
  static String? validateDueDate(DateTime? dueDate, {bool allowPastDates = true}) {
    // Due date is optional, so null is valid
    if (dueDate == null) {
      return null;
    }
    
    // If we don't allow past dates, check if the date is in the past
    if (!allowPastDates) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final dateOnly = DateTime(dueDate.year, dueDate.month, dueDate.day);
      
      if (dateOnly.isBefore(today)) {
        return 'Due date cannot be in the past';
      }
    }
    
    return null; // Valid
  }

  /// Validates repeat settings
  /// 
  /// Returns null if valid, or an error message if invalid
  /// 
  /// Rules:
  /// - RepeatSettings can be null (optional field)
  /// - If type is weekly, daysOfWeek must be provided and not empty
  /// - daysOfWeek values must be between 1 and 7 (Monday to Sunday)
  /// - If endDate is provided, it should be in the future
  static String? validateRepeatSettings(RepeatSettings? repeatSettings) {
    // Repeat settings are optional, so null is valid
    if (repeatSettings == null) {
      return null;
    }
    
    // If type is none, no further validation needed
    if (repeatSettings.type == RepeatType.none) {
      return null;
    }
    
    // If type is weekly, daysOfWeek must be provided
    if (repeatSettings.type == RepeatType.weekly) {
      if (repeatSettings.daysOfWeek == null || repeatSettings.daysOfWeek!.isEmpty) {
        return 'Weekly repeat requires at least one day to be selected';
      }
      
      // Validate that all days are between 1 and 7
      for (final day in repeatSettings.daysOfWeek!) {
        if (day < 1 || day > 7) {
          return 'Days of week must be between 1 (Monday) and 7 (Sunday)';
        }
      }
    }
    
    // If endDate is provided, validate it's not in the past
    if (repeatSettings.endDate != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final endDateOnly = DateTime(
        repeatSettings.endDate!.year,
        repeatSettings.endDate!.month,
        repeatSettings.endDate!.day,
      );
      
      if (endDateOnly.isBefore(today)) {
        return 'Repeat end date cannot be in the past';
      }
    }
    
    return null; // Valid
  }

  /// Validates all task fields at once
  /// 
  /// Returns a map of field names to error messages
  /// Empty map means all fields are valid
  static Map<String, String> validateTask({
    required String? title,
    DateTime? dueDate,
    RepeatSettings? repeatSettings,
    bool allowPastDates = true,
  }) {
    final errors = <String, String>{};
    
    final titleError = validateTaskTitle(title);
    if (titleError != null) {
      errors['title'] = titleError;
    }
    
    final dueDateError = validateDueDate(dueDate, allowPastDates: allowPastDates);
    if (dueDateError != null) {
      errors['dueDate'] = dueDateError;
    }
    
    final repeatError = validateRepeatSettings(repeatSettings);
    if (repeatError != null) {
      errors['repeatSettings'] = repeatError;
    }
    
    return errors;
  }
}
