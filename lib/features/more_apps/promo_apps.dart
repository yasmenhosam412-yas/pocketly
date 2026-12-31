import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:imrpo/l10n/app_localizations.dart';

class PromoApp {
  const PromoApp({
    required this.poster,
    required this.logo,
    required this.name,
    required this.packageId,
    required this.body,
    this.appStoreUrl,
  });

  final String poster;
  final String logo;
  final String name;
  final String packageId;
  final String Function(AppLocalizations l10n) body;
  final String? appStoreUrl;

  bool get isVisible {
    if (kIsWeb) return true;
    if (Platform.isIOS) return appStoreUrl != null;
    return true;
  }
}

const promoApps = [
  PromoApp(
    poster: 'assets/promo_rawi.jpg',
    logo: 'assets/app_rawi.webp',
    name: 'Rawi Podcast',
    packageId: 'com.yasmen.liste',
    body: _rawiBody,
  ),
  PromoApp(
    poster: 'assets/promo_remindery.jpg',
    logo: 'assets/app_remindery.webp',
    name: 'Remindery',
    packageId: 'com.yasmen.remindery',
    body: _reminderyBody,
  ),
  PromoApp(
    poster: 'assets/promo_playo.jpg',
    logo: 'assets/app_playo.webp',
    name: 'PLAYO',
    packageId: 'com.yasmen.playo',
    appStoreUrl: 'https://apps.apple.com/eg/app/playo/id6850712370',
    body: _playoBody,
  ),
];

List<PromoApp> get visiblePromoApps =>
    promoApps.where((app) => app.isVisible).toList(growable: false);

String _rawiBody(AppLocalizations l10n) => l10n.moreAppsRawiBody;

String _reminderyBody(AppLocalizations l10n) => l10n.moreAppsReminderyBody;

String _playoBody(AppLocalizations l10n) => l10n.moreAppsPlayoBody;
