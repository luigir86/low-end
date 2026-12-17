import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'festive.dart';
import 'system_io.dart'
    if (dart.library.js_interop) 'system_web.dart'
    as system;
import 'version.dart';

const sourceCodeUrl = 'https://github.com/luigir86/low-end';

/// Low End's page on Google Play, where the stars and the reviews are given.
/// Google's rules: a button may only lead to the store (it never opens the
/// in-app review window) and never asks for a given number of stars.
const playStoreUrl =
    'https://play.google.com/store/apps/details?id=com.luigir86.low_end';

/// The Instagram page of the Power Flower Orchestra of Fossano.
const orchestraUrl = 'https://www.instagram.com/powerflowerorchestra/';

/// Opens [url] in the browser; nothing happens if the phone has none.
Future<void> openLink(String url) async {
  try {
    await system.openExternal(url);
  } catch (error) {
    debugPrint('Link could not be opened: $error');
  }
}

/// The About dialog: what the app does, its licence, and the licences of the
/// open-source packages it is built with (the MIT and BSD licences ask for
/// their notices to ship with the app).
void showLowEndAbout(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  showAboutDialog(
    context: context,
    applicationName: l10n.appTitle,
    applicationVersion: appVersionLabel,
    applicationIcon: ExcludeSemantics(
      child: CustomPaint(
        // The holiday's detail, without the New Year's number: the logo
        // is too small for it.
        foregroundPainter: switch (festivityOn(DateTime.now())) {
          final festivity? => FestivePainter(festivity, fill: .8),
          null => null,
        },
        child: Image.asset('assets/brand/logo.png', width: 80, height: 80),
      ),
    ),
    applicationLegalese: l10n.aboutLegalese,
    children: [
      const SizedBox(height: 16),
      Text(l10n.aboutDescription),
      const SizedBox(height: 8),
      Text(l10n.aboutPiano),
      Text(l10n.aboutBass),
      Text(l10n.aboutViolin),
      const SizedBox(height: 8),
      // A link, not a text to copy from.
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: () => openLink(sourceCodeUrl),
          icon: const Icon(Icons.open_in_new, size: 18),
          label: Text(l10n.aboutSource(sourceCodeUrl)),
        ),
      ),
    ],
  );
}
