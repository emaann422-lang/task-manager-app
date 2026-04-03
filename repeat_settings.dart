enum RepeatType {
  none,
  daily,
  weekly,
}

class RepeatSettings {
  final RepeatType type;
  final List<int>? daysOfWeek; // 1-7 for Monday-Sunday
  final DateTime? endDate;

  const RepeatSettings({
    required this.type,
    this.daysOfWeek,
    this.endDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'type': type.name,
      'daysOfWeek': daysOfWeek?.join(','),
      'endDate': endDate?.millisecondsSinceEpoch,
    };
  }

  factory RepeatSettings.fromMap(Map<String, dynamic> map) {
    return RepeatSettings(
      type: RepeatType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => RepeatType.none,
      ),
      daysOfWeek: map['daysOfWeek'] != null && map['daysOfWeek'].toString().isNotEmpty
          ? map['daysOfWeek'].toString().split(',').map((e) => int.parse(e)).toList()
          : null,
      endDate: map['endDate'] != null ? DateTime.fromMillisecondsSinceEpoch(map['endDate']) : null,
    );
  }

  RepeatSettings copyWith({
    RepeatType? type,
    List<int>? daysOfWeek,
    DateTime? endDate,
  }) {
    return RepeatSettings(
      type: type ?? this.type,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      endDate: endDate ?? this.endDate,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! RepeatSettings) return false;
    
    return type == other.type &&
        _listEquals(daysOfWeek, other.daysOfWeek) &&
        endDate == other.endDate;
  }

  @override
  int get hashCode => Object.hash(type, daysOfWeek, endDate);

  bool _listEquals(List<int>? a, List<int>? b) {
    if (a == null) return b == null;
    if (b == null || a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
