import 'package:intl/intl.dart';
import '../models/repeat_settings.dart';

/// Utility class for date and time operations
class DateUtils {
  /// Checks if a given date matches the current date (ignoring time)
  /// 
  /// Returns true if the date is today, false otherwise
  static bool isToday(DateTime? date) {
    if (date == null) return false;
    
    final now = DateTime.now();
    return date.year == now.year &&
           date.month == now.month &&
           date.day == now.day;
  }

  /// Calculates the next occurrence date for a recurring task
  /// 
  /// Parameters:
  /// - currentDate: The current/base date to calculate from
  /// - repeatSettings: The repeat configuration for the task
  /// 
  /// Returns the next occurrence date, or null if no next occurrence exists
  static DateTime? getNextOccurrence(
    DateTime currentDate,
    RepeatSettings? repeatSettings,
  ) {
    if (repeatSettings == null || repeatSettings.type == RepeatType.none) {
      return null;
    }

    DateTime? nextDate;

    switch (repeatSettings.type) {
      case RepeatType.daily:
        nextDate = _getNextDailyOccurrence(currentDate);
        break;

      case RepeatType.weekly:
        if (repeatSettings.daysOfWeek != null && 
            repeatSettings.daysOfWeek!.isNotEmpty) {
          nextDate = _getNextWeeklyOccurrence(
            currentDate,
            repeatSettings.daysOfWeek!,
          );
        }
        break;

      case RepeatType.none:
        return null;
    }

    // Check if we've passed the end date
    if (nextDate != null && 
        repeatSettings.endDate != null && 
        nextDate.isAfter(repeatSettings.endDate!)) {
      return null;
    }

    return nextDate;
  }

  /// Calculates the next daily occurrence (adds 1 day)
  static DateTime _getNextDailyOccurrence(DateTime currentDate) {
    return DateTime(
      currentDate.year,
      currentDate.month,
      currentDate.day + 1,
    );
  }

  /// Calculates the next weekly occurrence based on specified days of week
  /// 
  /// Parameters:
  /// - currentDate: The current date
  /// - daysOfWeek: List of days (1=Monday, 7=Sunday) when task should repeat
  /// 
  /// Returns the next occurrence date
  static DateTime _getNextWeeklyOccurrence(
    DateTime currentDate,
    List<int> daysOfWeek,
  ) {
    // Sort days of week to ensure consistent ordering
    final sortedDays = List<int>.from(daysOfWeek)..sort();
    
    // Get current day of week (1 = Monday, 7 = Sunday)
    final currentWeekday = currentDate.weekday;
    
    // Find next occurrence in the current week
    for (final day in sortedDays) {
      if (day > currentWeekday) {
        // Next occurrence is later this week
        final daysToAdd = day - currentWeekday;
        return DateTime(
          currentDate.year,
          currentDate.month,
          currentDate.day + daysToAdd,
        );
      }
    }
    
    // No occurrence found this week, go to next week
    // Use the first day in the sorted list
    final daysUntilNextWeek = 7 - currentWeekday + sortedDays.first;
    return DateTime(
      currentDate.year,
      currentDate.month,
      currentDate.day + daysUntilNextWeek,
    );
  }

  /// Formats a date as a readable string (e.g., "Jan 15, 2024")
  static String formatDate(DateTime? date) {
    if (date == null) return '';
    return DateFormat('MMM d, y').format(date);
  }

  /// Formats a date with day of week (e.g., "Mon, Jan 15, 2024")
  static String formatDateWithDay(DateTime? date) {
    if (date == null) return '';
    return DateFormat('EEE, MMM d, y').format(date);
  }

  /// Formats a time (e.g., "2:30 PM")
  static String formatTime(DateTime? time) {
    if (time == null) return '';
    return DateFormat('h:mm a').format(time);
  }

  /// Formats a date and time together (e.g., "Jan 15, 2024 at 2:30 PM")
  static String formatDateTime(DateTime? date, DateTime? time) {
    if (date == null) return '';
    
    final dateStr = formatDate(date);
    if (time == null) return dateStr;
    
    final timeStr = formatTime(time);
    return '$dateStr at $timeStr';
  }

  /// Formats a date relative to today (e.g., "Today", "Tomorrow", "Yesterday", or formatted date)
  static String formatRelativeDate(DateTime? date) {
    if (date == null) return '';
    
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateOnly = DateTime(date.year, date.month, date.day);
    
    final difference = dateOnly.difference(today).inDays;
    
    if (difference == 0) {
      return 'Today';
    } else if (difference == 1) {
      return 'Tomorrow';
    } else if (difference == -1) {
      return 'Yesterday';
    } else if (difference > 1 && difference <= 7) {
      return DateFormat('EEEE').format(date); // Day of week
    } else {
      return formatDate(date);
    }
  }

  /// Checks if a date is in the past (before today)
  static bool isPast(DateTime? date) {
    if (date == null) return false;
    
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateOnly = DateTime(date.year, date.month, date.day);
    
    return dateOnly.isBefore(today);
  }

  /// Checks if a date is in the future (after today)
  static bool isFuture(DateTime? date) {
    if (date == null) return false;
    
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateOnly = DateTime(date.year, date.month, date.day);
    
    return dateOnly.isAfter(today);
  }

  /// Gets the start of day (midnight) for a given date
  static DateTime startOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Gets the end of day (23:59:59.999) for a given date
  static DateTime endOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day, 23, 59, 59, 999);
  }

  /// Combines a date and time into a single DateTime object
  static DateTime combineDateTime(DateTime date, DateTime time) {
    return DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
      time.second,
      time.millisecond,
    );
  }
}
