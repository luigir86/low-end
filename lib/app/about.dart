import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../widgets/section_group.dart';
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

/// Version and licences: what the app does, its licence, where its sounds
/// come from, its source code and the licences of the open-source packages
/// it is built with (the MIT and BSD licences ask for their notices to ship
/// with the app). A page grouped as the settings it opens from (26 December
/// 2026; it was Flutter's About window, one long paragraph).
void showLowEndAbout(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const AboutPage()));

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  static const sourceKey = Key('aboutSource');
  static const licencesKey = Key('aboutLicences');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    Widget text(String words) =>
        Padding(padding: const EdgeInsets.all(12), child: Text(words));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutVersionLicences)),
      body: ListView(
        padding:
            MediaQuery.paddingOf(context) +
            const EdgeInsets.only(top: 8, bottom: 16),
        children: [
          SectionGroup(
            title: l10n.appTitle,
            grouped: true,
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const _Logo(),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.appTitle,
                            style: theme.textTheme.titleLarge,
                          ),
                          Text(appVersionLabel),
                          const SizedBox(height: 4),
                          Text(
                            l10n.aboutLegalese,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              text(l10n.aboutDescription),
            ],
          ),
          SectionGroup(
            title: l10n.aboutSoundsTitle,
            grouped: true,
            children: [
              text(l10n.aboutPiano),
              text(l10n.aboutBass),
              text(l10n.aboutViolin),
            ],
          ),
          SectionGroup(
            title: l10n.aboutCodeTitle,
            grouped: true,
            children: [
              // A link, not an address to read or copy.
              ListTile(
                key: sourceKey,
                leading: Icon(Icons.code, color: muted),
                title: Text(l10n.aboutSourceRow),
                trailing: Icon(Icons.open_in_new, color: muted),
                onTap: () => openLink(sourceCodeUrl),
              ),
              ListTile(
                key: licencesKey,
                leading: Icon(Icons.description_outlined, color: muted),
                title: Text(
                  MaterialLocalizations.of(context).viewLicensesButtonLabel,
                ),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: l10n.appTitle,
                  applicationVersion: appVersionLabel,
                  applicationIcon: const _Logo(),
                  applicationLegalese: l10n.aboutLegalese,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The lion, with the holiday's detail but not the New Year's number: the
/// logo is too small for it.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      foregroundPainter: switch (festivityOn(DateTime.now())) {
        final festivity? => FestivePainter(festivity, fill: .8),
        null => null,
      },
      child: Image.asset('assets/brand/logo.png', width: 64, height: 64),
    ),
  );
}
