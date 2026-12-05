import 'package:flutter/services.dart';
import 'package:imrpo/core/utils/open_play_store.dart';
import 'package:imrpo/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const _dismissedKey = 'invite_friend_card_dismissed_at';
const inviteFriendHideFor = Duration(days: 14);

String inviteFriendMessage(AppLocalizations l10n, String username) {
  final name = username.trim();
  if (name.isEmpty) {
    return l10n.inviteFriendShareBodyNoName(kPocketlyPlayStoreUrl);
  }
  return l10n.inviteFriendShareBody(name, kPocketlyPlayStoreUrl);
}

/// Opens WhatsApp with the invite. Copies the message when WhatsApp cannot open.
Future<bool> openInviteFriendShare(String message) async {
  final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(message)}');
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (opened) return true;
  } catch (_) {}

  await Clipboard.setData(ClipboardData(text: message));
  return false;
}

Future<bool> inviteFriendPromptVisible() async {
  final prefs = await SharedPreferences.getInstance();
  final millis = prefs.getInt(_dismissedKey);
  if (millis == null) return true;
  final dismissed = DateTime.fromMillisecondsSinceEpoch(millis);
  return DateTime.now().difference(dismissed) > inviteFriendHideFor;
}

Future<void> dismissInviteFriendPrompt() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setInt(_dismissedKey, DateTime.now().millisecondsSinceEpoch);
}
