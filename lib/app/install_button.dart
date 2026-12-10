import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'install_app.dart';

/// A phone with an arrow on phones and tablets, a screen with an arrow on
/// computers (Luigi's choice, 10 December 2026).
IconData installIcon(AppInstall install) => install.onPhone
    ? Icons.install_mobile_outlined
    : Icons.install_desktop_outlined;

/// "Install the app": the browser's own install window where there is one
/// (Chrome, Edge, Samsung Internet), else a short guide. With
/// [guideFirst], the browser's window opens from a button of the guide,
/// since a browser opens it only from a touch (the action `install_app`).
Future<void> installLowEndFrom(
  BuildContext context,
  AppInstall install, {
  bool guideFirst = false,
}) async {
  final way = install.way;
  if (way == InstallWay.none) return;
  if (way == InstallWay.browser && !guideFirst) {
    await install.openBrowserWindow();
    return;
  }
  await showDialog<void>(
    context: context,
    builder: (context) => InstallGuide(install: install, way: way),
  );
}

/// The steps for a browser that cannot install by itself (iPhone, iPad,
/// Safari on a Mac, Firefox on Android).
class InstallGuide extends StatelessWidget {
  const InstallGuide({required this.install, required this.way, super.key});

  final AppInstall install;
  final InstallWay way;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final steps = switch (way) {
      InstallWay.homeScreen => l10n.installHomeScreenSteps,
      InstallWay.dock => l10n.installDockSteps,
      InstallWay.browserMenu => l10n.installBrowserMenuSteps,
      InstallWay.browser || InstallWay.none => null,
    };
    // Apple keeps an installed web app's data apart from Safari's.
    final apple = way == InstallWay.homeScreen || way == InstallWay.dock;
    return AlertDialog(
      key: const Key('installGuide'),
      icon: Icon(installIcon(install)),
      title: Text(l10n.installButton),
      content: steps == null
          ? null
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(steps),
                  if (apple) ...[
                    const SizedBox(height: 16),
                    Text(
                      l10n.installSeparateNote,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
      actions: [
        if (way == InstallWay.browser) ...[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('installNow'),
            onPressed: () {
              Navigator.pop(context);
              install.openBrowserWindow();
            },
            child: Text(l10n.installButton),
          ),
        ] else
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.guideDone),
          ),
      ],
    );
  }
}
