import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:imrpo/core/config/app_router.dart';
import 'package:imrpo/features/smart_import/presentation/pages/smart_import_screen.dart';

const weeklyReportNotificationPayload = 'weekly_report';
const smsImportNotificationPayload = 'sms_import';

DateTime? _lastWeeklyOpen;

/// Routes a local notification tap. Weekly report opens its screen.
void handleLocalNotificationResponse(NotificationResponse response) {
  openLocalNotificationPayload(response.payload);
}

void openLocalNotificationPayload(String? payload, {int attempt = 0}) {
  final nav = rootNavigatorKey.currentState;
  if (nav == null) {
    if (attempt >= 8) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => openLocalNotificationPayload(payload, attempt: attempt + 1),
    );
    return;
  }

  if (payload == weeklyReportNotificationPayload) {
    final now = DateTime.now();
    if (_lastWeeklyOpen != null &&
        now.difference(_lastWeeklyOpen!) < const Duration(seconds: 2)) {
      return;
    }
    _lastWeeklyOpen = now;
    nav.pushNamed(AppRoutes.weeklyReport);
    return;
  }

  if (payload == smsImportNotificationPayload) {
    nav.pushNamed(
      AppRoutes.smartImport,
      arguments: SmartImportScreen.smsTabIndex,
    );
    return;
  }

  nav.pushNamed(AppRoutes.notifications);
}
