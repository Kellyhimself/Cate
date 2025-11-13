import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:tr_cate_ecd_academy/features/teacher_dashboard/models/session_booking.dart';
import 'package:tr_cate_ecd_academy/services/api_client.dart';

class TeacherSessionsService {
  TeacherSessionsService(this._apiClient);

  final ApiClient _apiClient;
  static final _dateFormatter = DateFormat('yyyy-MM-dd');

  Future<List<SessionBooking>> fetchSessions({SessionStatus? status}) async {
    final queryParams = status != null
        ? {'status': status.apiValue}
        : null;
    final response =
        await _apiClient.getList('/api/v1/sessions/', queryParams: queryParams);
    return response
        .map((item) => SessionBooking.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<SessionBooking> createSession({
    required String title,
    String? description,
    required DateTime date,
    required String ageBracket,
    required int capacity,
    required TimeOfDay startTime,
    required TimeOfDay endTime,
    String? location,
  }) async {
    final payload = {
      'title': title,
      'description': description,
      'date': _dateFormatter.format(date),
      'start_time': _formatTime(startTime),
      'end_time': _formatTime(endTime),
      'age_bracket': ageBracket,
      'capacity': capacity,
      'location': location,
      'copy_last_template': false,
    };
    final response = await _apiClient.post('/api/v1/sessions/', body: payload);
    return SessionBooking.fromJson(response);
  }

  Future<SessionBooking> updateSession(
    int id, {
    String? title,
    String? description,
    DateTime? date,
    String? ageBracket,
    int? capacity,
    TimeOfDay? startTime,
    TimeOfDay? endTime,
    String? location,
    SessionStatus? status,
  }) async {
    final payload = <String, dynamic>{};
    if (title != null) payload['title'] = title;
    if (description != null) payload['description'] = description;
    if (date != null) payload['date'] = _dateFormatter.format(date);
    if (ageBracket != null) payload['age_bracket'] = ageBracket;
    if (capacity != null) payload['capacity'] = capacity;
    if (startTime != null) payload['start_time'] = _formatTime(startTime);
    if (endTime != null) payload['end_time'] = _formatTime(endTime);
    if (location != null) payload['location'] = location;
    if (status != null) payload['status'] = status.apiValue;

    final response = await _apiClient.put(
      '/api/v1/sessions/$id',
      body: payload,
    );
    return SessionBooking.fromJson(response);
  }

  Future<void> deleteSession(int id) async {
    await _apiClient.delete('/api/v1/sessions/$id');
  }

  static String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute:00';
  }
}

