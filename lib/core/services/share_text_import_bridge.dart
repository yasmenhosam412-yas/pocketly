import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:imrpo/core/services/ios_shared_sms_store.dart';
import 'package:imrpo/core/services/service_locator.dart';
import 'package:imrpo/core/services/shared_text_import_store.dart';

/// Reads shared SMS text (Android share sheet, iOS Share Extension / Shortcuts).
class ShareTextImportBridge {
  ShareTextImportBridge._();

  static final ShareTextImportBridge instance = ShareTextImportBridge._();

  static const _methodChannel = MethodChannel('imrpo/share_text');
  static const _eventChannel = EventChannel('imrpo/share_text_events');

  StreamSubscription<dynamic>? _subscription;
  bool _started = false;

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> startListening() async {
    if (_started || !_supported) {
      return;
    }
    _started = true;

    await _readInitial();

    _subscription ??= _eventChannel.receiveBroadcastStream().listen(
      (event) {
        if (event is String && event.trim().isNotEmpty) {
          unawaited(_accept(event));
        }
      },
      onError: (_) {},
    );
  }

  Future<void> pollInitial() => _readInitial();

  Future<void> _accept(String text) async {
    getIt<SharedTextImportStore>().setPending(text);
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await getIt<IosSharedSmsStore>().addText(text);
    }
  }

  Future<void> _readInitial() async {
    if (!_supported) return;
    try {
      final text = await _methodChannel.invokeMethod<String>('getInitialShareText');
      if (text != null && text.trim().isNotEmpty) {
        await _accept(text);
      }
    } on PlatformException {
      // Ignore when channel unavailable (e.g. tests).
    }
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
    _started = false;
  }
}
