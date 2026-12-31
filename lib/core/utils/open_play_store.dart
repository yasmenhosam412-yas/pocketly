import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Android applicationId / Play Store package for Pocketly.
const String kPocketlyPlayStoreId = 'com.yasmen.pocketly';

const String kPocketlyPlayStoreUrl =
    'https://play.google.com/store/apps/details?id=$kPocketlyPlayStoreId';

const _playStoreChannel = MethodChannel('imrpo/play_store');

/// Opens a Play Store listing in the store app, or the web listing.
Future<bool> openPlayStoreListing(String packageId) async {
  if (!kIsWeb && Platform.isAndroid) {
    try {
      final opened = await _playStoreChannel.invokeMethod<bool>('open', {
        'id': packageId,
      });
      if (opened == true) return true;
    } catch (_) {}
  }

  final marketUri = Uri.parse('market://details?id=$packageId');
  final httpsUri = Uri.parse(
    'https://play.google.com/store/apps/details?id=$packageId',
  );

  try {
    final openedMarket = await launchUrl(
      marketUri,
      mode: LaunchMode.externalNonBrowserApplication,
    );
    if (openedMarket) return true;
  } catch (_) {
    // Fall through to https (emulator / no Play Store / non-Android).
  }

  try {
    return await launchUrl(httpsUri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

/// Opens the Pocketly listing in the Play Store app, or the web listing.
Future<bool> openPocketlyPlayStoreListing() {
  return openPlayStoreListing(kPocketlyPlayStoreId);
}

/// Opens a promo listing in the store for the current platform.
Future<bool> openPromoAppListing({
  required String packageId,
  String? appStoreUrl,
}) async {
  if (!kIsWeb && Platform.isIOS && appStoreUrl != null) {
    try {
      return await launchUrl(
        Uri.parse(appStoreUrl),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }

  return openPlayStoreListing(packageId);
}
