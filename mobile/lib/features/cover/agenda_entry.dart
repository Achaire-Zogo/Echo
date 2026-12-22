import 'dart:convert';

class AgendaEntry {
  const AgendaEntry({
    required this.id,
    required this.title,
    required this.time,
    required this.detail,
    required this.kind,
    required this.createdAt,
    this.completed = false,
  });

  factory AgendaEntry.fromJson(Map<String, dynamic> json) {
    return AgendaEntry(
      id: json['id'] as String,
      title: json['title'] as String,
      time: json['time'] as String,
      detail: json['detail'] as String? ?? '',
      kind: json['kind'] as String? ?? 'course',
      createdAt: DateTime.parse(json['created_at'] as String),
      completed: json['completed'] as bool? ?? false,
    );
  }

  final String id;
  final String title;
  final String time;
  final String detail;
  final String kind;
  final DateTime createdAt;
  final bool completed;

  AgendaEntry copyWith({bool? completed}) {
    return AgendaEntry(
      id: id,
      title: title,
      time: time,
      detail: detail,
      kind: kind,
      createdAt: createdAt,
      completed: completed ?? this.completed,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'time': time,
      'detail': detail,
      'kind': kind,
      'created_at': createdAt.toUtc().toIso8601String(),
      'completed': completed,
    };
  }

  String encode() => jsonEncode(toJson());

  static AgendaEntry decode(String source) {
    return AgendaEntry.fromJson(jsonDecode(source) as Map<String, dynamic>);
  }
}
