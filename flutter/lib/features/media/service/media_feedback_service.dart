import 'package:tr_cate_ecd_academy/services/api_client.dart';

class MediaFeedbackService {
  MediaFeedbackService(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> submitFeedback({
    required int mediaAssetId,
    required int rating,
    int? childId,
    String? notes,
  }) async {
    final payload = <String, dynamic>{
      'media_asset_id': mediaAssetId,
      'rating': rating,
      if (childId != null) 'child_id': childId,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    };
    return _apiClient.post('/api/v1/feedback/', body: payload);
  }
}

