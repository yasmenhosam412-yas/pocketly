import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:imrpo/core/helpers/supabase_auth_helper.dart';
import 'package:imrpo/core/services/android_notification_permission.dart';
import 'package:imrpo/core/services/bill_reminder_debug_log.dart';
import 'package:imrpo/core/services/currency_preferences.dart';
import 'package:imrpo/core/services/locale_preferences.dart';
import 'package:imrpo/core/services/notification_tap_router.dart';
import 'package:imrpo/core/services/service_locator.dart';
import 'package:imrpo/features/expenses_tab/domain/usecases/get_all_expenses_usecase.dart';
import 'package:imrpo/features/weekly_report/domain/week_period.dart';
import 'package:imrpo/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

/// Saturday 10:00 recap of the Saturday–Friday week that just ended.
class WeeklyReportNotificationService {
  WeeklyReportNotificationService._();

  static final WeeklyReportNotificationService instance =
      WeeklyReportNotificationService._();

  static const notificationId = 888002;
  static const _channelId = 'weekly_report';
  static const _channelName = 'Weekly report';
  static const _fingerprintKey = 'weekly_report_schedule_fingerprint';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _rescheduleInProgress = false;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  Future<void> initialize() async {
    if (_initialized) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: handleLocalNotificationResponse,
    );
    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: 'Weekly recap of your spending',
      importance: Importance.defaultImportance,
      playSound: true,
      enableVibration: true,
    );
    await _android?.createNotificationChannel(channel);
    _initialized = true;

    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      final payload = launch?.notificationResponse?.payload;
      if (payload == weeklyReportNotificationPayload) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          openLocalNotificationPayload(payload);
        });
      }
    }
  }

  Future<void> reschedule() async {
    if (_rescheduleInProgress) return;
    _rescheduleInProgress = true;
    try {
      await _rescheduleImpl();
    } finally {
      _rescheduleInProgress = false;
    }
  }

  Future<void> _rescheduleImpl() async {
    await initialize();
    if (!SupabaseAuthHelper.isSignedIn) {
      await cancel();
      return;
    }

    final granted = await requestAndroidNotificationPermission();
    if (!granted) {
      billReminderLog('weeklyReport: SKIP — permission denied');
      return;
    }

    final fireAt = _nextSaturdayAtTen();
    final total = await _spentForFire(fireAt);
    final fingerprint = '${fireAt.year}${fireAt.month}${fireAt.day}:$total';
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_fingerprintKey) == fingerprint) {
      final pending = await _plugin.pendingNotificationRequests();
      if (pending.any((item) => item.id == notificationId)) {
        billReminderLog('weeklyReport: SKIP — fingerprint unchanged');
        return;
      }
    }

    await cancel();
    final l10n = lookupAppLocalizations(getIt<LocalePreferences>().locale);
    final money = getIt<CurrencyPreferences>();
    final body = total <= 0
        ? l10n.weeklyReportNotificationEmpty
        : l10n.weeklyReportNotificationBody(money.formatBase(total));

    final exact = await _canScheduleExact();
    final mode = defaultTargetPlatform == TargetPlatform.android && !exact
        ? AndroidScheduleMode.inexactAllowWhileIdle
        : AndroidScheduleMode.exactAllowWhileIdle;

    await _plugin.zonedSchedule(
      notificationId,
      l10n.weeklyReportNotificationTitle,
      body,
      fireAt,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: 'Weekly recap of your spending',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: mode,
      payload: weeklyReportNotificationPayload,
    );
    await prefs.setString(_fingerprintKey, fingerprint);
    billReminderLog('weeklyReport: scheduled fireAt=$fireAt body="$body"');
  }

  Future<double> _spentForFire(tz.TZDateTime fireAt) async {
    final week = WeekPeriod.lastCompleted(fireAt.toLocal());
    final result = await getIt<GetAllExpensesUsecase>()();
    return result.fold((_) => 0, (expenses) {
      return expenses
          .where((expense) => week.contains(expense.date))
          .fold<double>(0, (sum, expense) => sum + expense.amount);
    });
  }

  Future<bool> _canScheduleExact() async {
    try {
      return await _android?.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  tz.TZDateTime nextFireAt() => _nextSaturdayAtTen();

  Future<double> spentForNextReport() => _spentForFire(nextFireAt());

  tz.TZDateTime _nextSaturdayAtTen() {
    final now = tz.TZDateTime.now(tz.local);
    var day = tz.TZDateTime(tz.local, now.year, now.month, now.day, 10);
    for (var i = 0; i < 8; i++) {
      if (day.weekday == DateTime.saturday && day.isAfter(now)) return day;
      final next = day.add(const Duration(days: 1));
      day = tz.TZDateTime(tz.local, next.year, next.month, next.day, 10);
    }
    return day;
  }

  Future<void> cancel() => _plugin.cancel(notificationId);
}
