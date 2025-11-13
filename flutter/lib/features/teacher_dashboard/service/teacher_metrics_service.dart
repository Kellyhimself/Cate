import 'package:tr_cate_ecd_academy/features/teacher_dashboard/models/dashboard_metrics.dart';
import 'package:tr_cate_ecd_academy/services/api_client.dart';

class TeacherMetricsService {
  TeacherMetricsService(this._apiClient);

  final ApiClient _apiClient;

  Future<TeacherDashboardMetrics> fetchMetrics() async {
    final response = await _apiClient.get('/api/v1/dashboard/metrics');
    return TeacherDashboardMetrics.fromJson(response);
  }
}

