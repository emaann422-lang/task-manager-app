class Subtask {
  final int? id;
  final int taskId;
  final String title;
  final bool isCompleted;
  final int order;

  const Subtask({
    this.id,
    required this.taskId,
    required this.title,
    this.isCompleted = false,
    required this.order,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'task_id': taskId,
      'title': title,
      'is_completed': isCompleted ? 1 : 0,
      'order_index': order,
    };
  }

  factory Subtask.fromMap(Map<String, dynamic> map) {
    return Subtask(
      id: map['id'],
      taskId: map['task_id'],
      title: map['title'],
      isCompleted: map['is_completed'] == 1,
      order: map['order_index'],
    );
  }

  Subtask copyWith({
    int? id,
    int? taskId,
    String? title,
    bool? isCompleted,
    int? order,
  }) {
    return Subtask(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
      order: order ?? this.order,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Subtask) return false;

    return id == other.id &&
        taskId == other.taskId &&
        title == other.title &&
        isCompleted == other.isCompleted &&
        order == other.order;
  }

  @override
  int get hashCode => Object.hash(id, taskId, title, isCompleted, order);
}
