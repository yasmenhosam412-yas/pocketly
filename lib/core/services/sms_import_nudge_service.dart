import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:imrpo/core/services/ios_shared_sms_store.dart';
import 'package:imrpo/core/services/notification_tap_router.dart';
import 'package:imrpo/core/services/service_locator.dart';
import 'package:imrpo/core/services/shared_text_import_store.dart';
import 'package:imrpo/core/services/sms_import_service.dart';
import 'package:imrpo/core/services/sms_imported_registry.dart';
import 'package:imrpo/l10n/app_localizations.dart';
import 'package:imrpo/core/services/locale_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Finds bank SMS that are not logged yet, and nudges the user to import them.
class SmsImportNudgeService extends ChangeNotifier {
  static const notificationId = 888003;
  static const _channelId = 'sms_import';
  static const _channelName = 'Bank message import';
  static const _fingerprintKey = 'sms_import_nudge_fingerprint';
  static const _bannerDismissKey = 'sms_import_banner_dismissed_fingerprint';
  static const _discoverDismissKey = 'sms_import_discover_dismissed_at';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  int _pendingCount = 0;
  bool _permissionGranted = false;
  bool _supported = false;
  bool _scanning = false;
  bool _listenerAttached = false;
  bool _initialized = false;
  DateTime? _discoverDismissedAt;
  String? _pendingFingerprint;
  String? _dismissedFingerprint;
  Timer? _rescanTimer;

  int get pendingCount => _pendingCount;
  bool get permissionGranted => _permissionGranted;
  bool get supported => _supported;

  bool get showPendingBanner =>
      _supported &&
      _permissionGranted &&
      _pendingCount > 0 &&
      _pendingFingerprint != _dismissedFingerprint;

  bool get _iosShareFlow => !kIsWeb && Platform.isIOS;

  bool get showDiscoverBanner {
    if (!_supported) return false;
    if (_iosShareFlow) {
      if (_pendingCount > 0) return false;
    } else if (_permissionGranted) {
      return false;
    }
    final dismissed = _discoverDismissedAt;
    if (dismissed == null) return true;
    return DateTime.now().difference(dismissed) > const Duration(days: 3);
  }

  Future<void> refresh() async {
    if (_scanning) return;
    final sms = getIt<SmsImportService>();
    _supported = sms.isSupported;
    _attachRegistryListener();
    if (!_supported) {
      _pendingCount = 0;
      notifyListeners();
      return;
    }

    _scanning = true;
    try {
      await _loadDiscoverDismissed();
      _permissionGranted = await sms.hasPermission();
      if (!_permissionGranted) {
        _pendingCount = 0;
        notifyListeners();
        await _cancelNotification();
        return;
      }

      final page = await sms.loadFinancialMessagesPage(
        pageSize: 40,
        maxRawScan: 220,
      );
      final registry = getIt<SmsImportedRegistry>();
      final cutoff = DateTime.now().subtract(const Duration(days: 14));
      final pending = page.items.where((message) {
        if (registry.isImported(message.id)) return false;
        return !message.date.isBefore(cutoff);
      }).toList();

      final ids = pending.map((message) => message.id).toList()..sort();
      _pendingFingerprint = ids.join(',');
      final prefs = await SharedPreferences.getInstance();
      _dismissedFingerprint = prefs.getString(_bannerDismissKey);
      _pendingCount = pending.length;
      notifyListeners();
      try {
        await _syncNotification(pending);
      } catch (_) {}
    } finally {
      _scanning = false;
    }
  }

  Future<void> dismissBanner() async {
    if (!_permissionGranted || _pendingCount == 0) {
      await dismissDiscovery();
      return;
    }
    final fingerprint = _pendingFingerprint;
    if (fingerprint == null || fingerprint.isEmpty) return;
    _dismissedFingerprint = fingerprint;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_bannerDismissKey, fingerprint);
    await _cancelNotification();
  }

  Future<void> dismissDiscovery() async {
    _discoverDismissedAt = DateTime.now();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _discoverDismissKey,
      _discoverDismissedAt!.millisecondsSinceEpoch,
    );
  }

  void _attachRegistryListener() {
    if (_listenerAttached) return;
    _listenerAttached = true;
    getIt<SmsImportedRegistry>().addListener(() {
      _rescanTimer?.cancel();
      _rescanTimer = Timer(const Duration(seconds: 2), () {
        unawaited(refresh());
      });
    });
    if (_iosShareFlow) {
      getIt<IosSharedSmsStore>().addListener(() {
        _rescanTimer?.cancel();
        _rescanTimer = Timer(const Duration(seconds: 1), () {
          unawaited(refresh());
        });
      });
    }
  }

  Future<void> _loadDiscoverDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    final millis = prefs.getInt(_discoverDismissKey);
    _discoverDismissedAt = millis == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  Future<void> _syncNotification(List<SmsMessageItem> pending) async {
    if (pending.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_fingerprintKey);
      await _cancelNotification();
      return;
    }
    if (getIt<SharedTextImportStore>().smartImportScreenOpen) return;

    final fingerprint = pending.map((message) => message.id).toList()..sort();
    final key = fingerprint.join(',');
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_fingerprintKey) == key) return;

    await _showNotification(pending.length);
    await prefs.setString(_fingerprintKey, key);
  }

  Future<void> _showNotification(int count) async {
    await _ensureInitialized();
    final l10n = lookupAppLocalizations(getIt<LocalePreferences>().locale);
    await _plugin.show(
      notificationId,
      l10n.smsImportNudgeTitle,
      l10n.smsImportNudgeBody(count),
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: 'New bank messages ready to import',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: smsImportNotificationPayload,
    );
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: handleLocalNotificationResponse,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: 'New bank messages ready to import',
            importance: Importance.defaultImportance,
          ),
        );
    _initialized = true;
  }

  Future<void> _cancelNotification() async {
    if (!_initialized) return;
    await _plugin.cancel(notificationId);
  }
}
