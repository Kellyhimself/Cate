import 'package:flutter/material.dart';

enum SessionStatus { draft, published, completed, cancelled }

extension SessionStatusParsing on SessionStatus {
  static SessionStatus fromString(String value) {
    switch (value) {
      case 'draft':
        return SessionStatus.draft;
      case 'published':
        return SessionStatus.published;
      case 'completed':
        return SessionStatus.completed;
      case 'cancelled':
        return SessionStatus.cancelled;
      default:
        return SessionStatus.draft;
    }
  }

  String get label {
    switch (this) {
      case SessionStatus.draft:
        return 'Draft';
      case SessionStatus.published:
        return 'Published';
      case SessionStatus.completed:
        return 'Completed';
      case SessionStatus.cancelled:
        return 'Cancelled';
    }
  }

  Color color(ThemeData theme) {
    switch (this) {
      case SessionStatus.draft:
        return theme.colorScheme.onSurface.withOpacity(0.6);
      case SessionStatus.published:
        return theme.colorScheme.primary;
      case SessionStatus.completed:
        return theme.colorScheme.secondary;
      case SessionStatus.cancelled:
        return theme.colorScheme.error;
    }
  }

  String get apiValue {
    switch (this) {
      case SessionStatus.draft:
        return 'draft';
      case SessionStatus.published:
        return 'published';
      case SessionStatus.completed:
        return 'completed';
      case SessionStatus.cancelled:
        return 'cancelled';
    }
  }
}

class SessionBooking {
  const SessionBooking({
    required this.id,
    required this.title,
    required this.description,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.ageBracket,
    required this.capacity,
    required this.availableSlots,
    required this.location,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SessionBooking.fromJson(Map<String, dynamic> json) {
    return SessionBooking(
      id: json['id'] as int,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      date: DateTime.parse(json['date'] as String),
      startTime: _parseTime(json['start_time'] as String),
      endTime: _parseTime(json['end_time'] as String),
      ageBracket: json['age_bracket'] as String,
      capacity: json['capacity'] as int? ?? 0,
      availableSlots: json['available_slots'] as int? ?? 0,
      location: json['location'] as String? ?? '',
      status: SessionStatusParsing.fromString(json['status'] as String? ?? 'draft'),
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  final int id;
  final String title;
  final String description;
  final DateTime date;
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final String ageBracket;
  final int capacity;
  final int availableSlots;
  final String location;
  final SessionStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  static TimeOfDay _parseTime(String value) {
    final parts = value.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    return TimeOfDay(hour: hour, minute: minute);
  }
}

