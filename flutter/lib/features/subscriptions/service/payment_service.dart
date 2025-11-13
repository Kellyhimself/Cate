import 'package:tr_cate_ecd_academy/services/api_client.dart';

class PaymentService {
  PaymentService(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> fetchPayment({
    required int paymentId,
  }) async {
    final response = await _apiClient.get(
      '/api/v1/payments/$paymentId',
    );
    return response;
  }
}
