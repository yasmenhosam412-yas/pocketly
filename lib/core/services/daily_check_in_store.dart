import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers a confirmed quiet day, and a "later" dismiss for this session.
class DailyCheckInStore extends ChangeNotifier {
  static const _prefix = 'daily_check_in_quiet_day::';

  final Map<String, String> _quietDays = {};
  final Set<String> _dismissedScopes = {};
  bool _loaded = false;

  bool get isLoaded => _loaded;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _quietDays.clear();
    for (final key in prefs.getKeys()) {
      if (!key.startsWith(_prefix)) continue;
      final value = prefs.getString(key);
      if (value == null || value.isEmpty) continue;
      _quietDays[key.substring(_prefix.length)] = value;
    }
    _loaded = true;
    notifyListeners();
  }

  static String scopeFor({String? userId, String? ledgerId}) {
    return '${userId ?? 'local'}::${ledgerId ?? 'personal'}';
  }

  bool isQuietDay(String scope, DateTime day) {
    return _quietDays[scope] == dayKey(day);
  }

  bool dismissedFor(String scope) => _dismissedScopes.contains(scope);

  Future<void> markQuietDay(String scope, DateTime day) async {
    final value = dayKey(day);
    if (_quietDays[scope] == value) return;
    _quietDays[scope] = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefix$scope', value);
  }

  void dismissForSession(String scope) {
    if (_dismissedScopes.add(scope)) notifyListeners();
  }

  static String dayKey(DateTime day) {
    final local = day.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final date = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$date';
  }

  static bool isSameLocalDay(DateTime a, DateTime b) {
    final left = a.toLocal();
    final right = b.toLocal();
    return left.year == right.year &&
        left.month == right.month &&
        left.day == right.day;
  }
}
