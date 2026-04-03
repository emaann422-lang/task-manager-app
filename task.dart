import 'repeat_settings.dart';

class Task {
  final int? id;
  final String title;
  final String? description;
  final DateTime? dueDate;
  final DateTime? dueTime;
  final bool isCompleted;
  final RepeatSettings? repeatSettings;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Task({
    this.id,
    required this.title,
    this.description,
    this.dueDate,
    this.dueTime,
    this.isCompleted = false,
    this.repeatSettings,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'due_date': dueDate?.millisecondsSinceEpoch,
      'due_time': dueTime?.millisecondsSinceEpoch,
      'is_completed': isCompleted ? 1 : 0,
      'repeat_type': repeatSettings?.type.name,
      'repeat_days_of_week': repeatSettings?.daysOfWeek?.join(','),
      'repeat_end_date': repeatSettings?.endDate?.millisecondsSinceEpoch,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory Task.fromMap(Map<String, dynamic> map) {
    RepeatSettings? repeatSettings;
    if (map['repeat_type'] != null) {
      repeatSettings = RepeatSettings(
        type: RepeatType.values.firstWhere(
          (e) => e.name == map['repeat_type'],
          orElse: () => RepeatType.none,
        ),
        daysOfWeek: map['repeat_days_of_week'] != null && 
                    map['repeat_days_of_week'].toString().isNotEmpty
            ? map['repeat_days_of_week'].toString().split(',').map((e) => int.parse(e)).toList()
            : null,
        endDate: map['repeat_end_date'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['repeat_end_date'])
            : null,
      );
    }

    return Task(
      id: map['id'],
      title: map['title'],
      description: map['description'],
      dueDate: map['due_date'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['due_date'])
          : null,
      dueTime: map['due_time'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['due_time'])
          : null,
      isCompleted: map['is_completed'] == 1,
      repeatSettings: repeatSettings,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at']),
    );
  }

  Task copyWith({
    int? id,
    String? title,
    String? description,
    DateTime? dueDate,
    DateTime? dueTime,
    bool? isCompleted,
    RepeatSettings? repeatSettings,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      dueTime: dueTime ?? this.dueTime,
      isCompleted: isCompleted ?? this.isCompleted,
      repeatSettings: repeatSettings ?? this.repeatSettings,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Task) return false;

    return id == other.id &&
        title == other.title &&
        description == other.description &&
        dueDate == other.dueDate &&
        dueTime == other.dueTime &&
        isCompleted == other.isCompleted &&
        repeatSettings == other.repeatSettings &&
        createdAt == other.createdAt &&
        updatedAt == other.updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        description,
        dueDate,
        dueTime,
        isCompleted,
        repeatSettings,
        createdAt,
        updatedAt,
      );
}
