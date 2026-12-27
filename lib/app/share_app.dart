import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'about.dart';
import 'notice.dart';
import 'share_text_io.dart'
    if (dart.library.js_interop) 'share_text_web.dart'
    as platform;

/// The web app, for iPhone and iPad (docs/web.md).
const webAppUrl = 'https://luigir86.github.io/low-end/';

/// The message that recommends Low End: one sentence, then the Google Play
/// link first (Android users should install the app) and the web app's for
/// iPhone and iPad. One message suits a group where both phones are.
String shareAppText(AppLocalizations l10n) =>
    l10n.shareAppMessage(playStoreUrl, webAppUrl);

/// Opens the phone's share sheet with [shareAppText]. Where there is none (a
/// browser without the Web Share API) the message is copied instead, and the
/// answer is true; a share the person cancels is not copied.
Future<bool> shareLowEnd(
  AppLocalizations l10n, {
  Future<bool> Function(String text) share = platform.shareText,
}) => shareOrCopy(shareAppText(l10n), share: share);

/// Opens the phone's share sheet with [text]; where there is none [text] is
/// copied, and the answer is true.
Future<bool> shareOrCopy(
  String text, {
  Future<bool> Function(String text) share = platform.shareText,
}) async {
  if (await share(text)) return false;
  await Clipboard.setData(ClipboardData(text: text));
  return true;
}

/// [shareLowEnd] from a button: a copied message says so at the top.
Future<void> shareLowEndFrom(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final notices = NoticeHost.of(context);
  if (await shareLowEnd(l10n)) notices.show(l10n.linkCopied);
}
