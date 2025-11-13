import 'package:tr_cate_ecd_academy/services/api_client.dart';

class SubscriptionService {
  SubscriptionService(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> createSubscription({
    required String planId,
    required String phoneNumber,
    int? childId,
  }) async {
    final response = await _apiClient.post(
      '/api/v1/subscriptions/',
      body: {
        'plan': planId,
        'child_id': childId,
        'phone_number': phoneNumber,
      },
    );
    return response;
  }
}
