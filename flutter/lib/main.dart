import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:tr_cate_ecd_academy/app/app.dart';
import 'package:tr_cate_ecd_academy/features/auth/service/phone_auth_service.dart';
import 'package:tr_cate_ecd_academy/features/auth/service/email_otp_service.dart';
import 'package:tr_cate_ecd_academy/features/subscriptions/service/payment_service.dart';
import 'package:tr_cate_ecd_academy/features/subscriptions/service/subscription_service.dart';
import 'package:tr_cate_ecd_academy/features/teacher_dashboard/service/teacher_media_upload_service.dart';
import 'package:tr_cate_ecd_academy/features/teacher_dashboard/service/teacher_metrics_service.dart';
import 'package:tr_cate_ecd_academy/features/teacher_dashboard/service/teacher_sessions_service.dart';
import 'package:tr_cate_ecd_academy/features/child_lock/child_lock_service.dart';
import 'package:tr_cate_ecd_academy/features/media/service/media_feedback_service.dart';
import 'package:tr_cate_ecd_academy/repositories/media_repository.dart';
import 'package:tr_cate_ecd_academy/services/api_client.dart';
import 'package:tr_cate_ecd_academy/services/env.dart';
import 'package:tr_cate_ecd_academy/services/firebase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Env.load();
  await FirebaseService.initialize();

  final phoneAuthService = PhoneAuthService(FirebaseAuth.instance);
  final emailOtpService = EmailOtpService(
    auth: FirebaseAuth.instance,
    baseUrl: Env.backendBaseUrl,
  );
  final childLockService = ChildLockService();
  await childLockService.initialize();
  final apiClient = ApiClient(
    baseUrl: Env.backendBaseUrl,
    tokenProvider: () => phoneAuthService.getIdToken(forceRefresh: kDebugMode),
  );
  final mediaRepository = MediaRepository(apiClient: apiClient);
  final subscriptionService = SubscriptionService(apiClient);
  final paymentService = PaymentService(apiClient);
  final mediaFeedbackService = MediaFeedbackService(apiClient);
  final teacherMediaUploadService = TeacherMediaUploadService(
    apiClient: apiClient,
  );
  final teacherMetricsService = TeacherMetricsService(apiClient);
  final teacherSessionsService = TeacherSessionsService(apiClient);

  runApp(
    MultiProvider(
      providers: [
        Provider<PhoneAuthService>.value(value: phoneAuthService),
        Provider<EmailOtpService>.value(value: emailOtpService),
        Provider<ApiClient>.value(value: apiClient),
        Provider<MediaRepository>.value(value: mediaRepository),
        Provider<SubscriptionService>.value(value: subscriptionService),
        Provider<PaymentService>.value(value: paymentService),
        Provider<MediaFeedbackService>.value(value: mediaFeedbackService),
        ChangeNotifierProvider<ChildLockService>.value(
          value: childLockService,
        ),
        Provider<TeacherMediaUploadService>.value(
          value: teacherMediaUploadService,
        ),
        Provider<TeacherMetricsService>.value(
          value: teacherMetricsService,
        ),
        Provider<TeacherSessionsService>.value(
          value: teacherSessionsService,
        ),
      ],
      child: const TrCateApp(),
    ),
  );
}
