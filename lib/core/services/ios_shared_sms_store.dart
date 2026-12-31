import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class IosSharedSms {
  const IosSharedSms({
    required this.id,
    required this.body,
    required this.receivedAt,
  });

  final String id;
  final String body;
  final DateTime receivedAt;

  Map<String, Object?> toJson() => {
        'id': id,
        'body': body,
        'receivedAt': receivedAt.toIso8601String(),
      };

  static IosSharedSms? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id']?.toString() ?? '';
    final body = raw['body']?.toString() ?? '';
    final receivedAt = DateTime.tryParse(raw['receivedAt']?.toString() ?? '');
    if (id.isEmpty || body.trim().isEmpty || receivedAt == null) return null;
    return IosSharedSms(id: id, body: body, receivedAt: receivedAt);
  }
}

/// Bank SMS the user shared or sent to Pockio on iOS.
class IosSharedSmsStore extends ChangeNotifier {
  static const _storageKey = 'ios_shared_sms_v1';
  static const _maxItems = 120;

  final List<IosSharedSms> _items = [];
  bool _loaded = false;

  List<IosSharedSms> get items => List.unmodifiable(_items);

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    _items
      ..clear()
      ..addAll(_decode(raw));
    _loaded = true;
  }

  Future<void> addText(String text) async {
    await load();
    final chunks = _split(text);
    if (chunks.isEmpty) return;

    var changed = false;
    final now = DateTime.now();
    for (final chunk in chunks) {
      final id = _idFor(chunk);
      if (_items.any((item) => item.id == id)) continue;
      _items.insert(
        0,
        IosSharedSms(id: id, body: chunk, receivedAt: now),
      );
      changed = true;
    }
    if (!changed) return;
    if (_items.length > _maxItems) {
      _items.removeRange(_maxItems, _items.length);
    }
    notifyListeners();
    await _persist();
  }

  List<IosSharedSms> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .map(IosSharedSms.fromJson)
          .whereType<IosSharedSms>()
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_items.map((item) => item.toJson()).toList()),
    );
  }

  static List<String> _split(String text) {
    final normalized = text.replaceAll('\r', '').trim();
    if (normalized.isEmpty) return const [];
    final chunks = normalized
        .split(RegExp(r'\n\s*\n+'))
        .map((chunk) => chunk.trim())
        .where((chunk) => chunk.isNotEmpty)
        .toList();
    return chunks.isEmpty ? [normalized] : chunks;
  }

  static String _idFor(String body) {
    return 'ios_${body.hashCode}_${body.length}';
  }
}
