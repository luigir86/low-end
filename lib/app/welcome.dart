import 'package:material_ui/material_ui.dart';

import '../audio/audio_scope.dart';
import '../l10n/app_localizations.dart';
import '../widgets/section_icons.dart';
import 'app_navigation.dart';
import 'guide.dart';

/// The first launch asks what the player came for and opens that section,
/// so that someone looking for a tuner finds it at once. The sections are
/// in the order of the tabs, with the tabs' own icons and names, so the bar
/// below is learnt on the way. Closing it without a choice stays on
/// Harmony. The gestures guide is one tap away at the bottom (and in the
/// settings). Done once the question, and the guide if asked for, are
/// closed.
Future<void> showWelcome(BuildContext context) async {
  var guide = false;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _Welcome(openGuide: () => guide = true),
  );
  if (guide && context.mounted) await showGuide(context);
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.openGuide});

  /// Asks for the gestures guide, opened once this sheet is gone.
  final VoidCallback openGuide;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final navigation = AudioScope.of(context).navigation;
    Widget choice(
      AppSection section,
      Widget icon,
      String title,
      String subtitle,
    ) => ListTile(
      key: Key('welcome_${section.name}'),
      leading: IconTheme.merge(
        data: IconThemeData(color: theme.colorScheme.primary),
        child: icon,
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      onTap: () {
        Navigator.of(context).pop();
        navigation.open(section);
      },
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.welcomeTitle,
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 8),
            choice(
              AppSection.metronome,
              const SectionIcon(SectionGlyph.metronome),
              l10n.metronomeTab,
              l10n.welcomeMetronome,
            ),
            choice(
              AppSection.harmony,
              const SectionIcon(SectionGlyph.piano),
              l10n.harmonyTab,
              l10n.welcomeHarmony,
            ),
            choice(
              AppSection.player,
              const Icon(Icons.headphones_outlined),
              l10n.playerTab,
              l10n.welcomePlayer,
            ),
            choice(
              AppSection.tuner,
              const SectionIcon(SectionGlyph.tuningFork),
              l10n.tunerTab,
              l10n.welcomeTuner,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                openGuide();
              },
              child: Text(l10n.guideTitle),
            ),
          ],
        ),
      ),
    );
  }
}
