import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:material_ui/material_ui.dart';

import '../audio/audio_scope.dart';
import '../audio/pitch.dart';
import '../l10n/app_localizations.dart';
import '../widgets/choice_menu.dart';
import '../widgets/reference_pitch_row.dart';
import '../widgets/row_controls.dart';
import '../widgets/section_group.dart';
import 'about.dart';
import 'guide.dart';
import 'install_button.dart';
import 'settings.dart';
import 'share_app.dart';

/// The settings in three groups (the whole app, the tuner, the harmony), then
/// the guide and the About box, rating and sharing the app, and the thanks.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AudioScope.of(context).settings;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          final names = settings.noteNames(Localizations.localeOf(context));
          final pitchNames = ReferencePitchRow.standardNames(l10n);
          final example = const Note(
            9,
            4,
          ).label(names, numbering: settings.octaveNumbering);
          return ListView(
            // Its own padding replaces the one a list adds by itself: the end
            // scrolls clear of the navigation bar, and the rows of a notch in
            // landscape (the title bar has taken the top).
            padding:
                MediaQuery.paddingOf(context) +
                const EdgeInsets.only(top: 8, bottom: 16),
            children: [
              // What the whole app speaks and shows.
              SectionGroup(
                title: l10n.settingsGeneral,
                grouped: true,
                children: [
                  _MenuTile(
                    // The field is taller than a one-line tile: room around it.
                    contentPadding: _MenuField.tilePadding,
                    title: Text(l10n.languageLabel),
                    field: _MenuField<String>(
                      key: const Key('languageMenu'),
                      label: l10n.languageLabel,
                      // '' is the phone's language: a menu closed without a
                      // choice gives null.
                      selected: settings.languageCode ?? '',
                      choices: [
                        Choice(
                          value: '',
                          title: l10n.languageSystem,
                          short: l10n.languageSystemShort,
                        ),
                        // Each language in its own name, so it can be found
                        // whatever the app is showing.
                        const Choice(value: 'en', title: 'English'),
                        const Choice(value: 'it', title: 'Italiano'),
                        const Choice(value: 'es', title: 'Español'),
                        const Choice(value: 'fr', title: 'Français'),
                        const Choice(value: 'de', title: 'Deutsch'),
                        const Choice(value: 'pt', title: 'Português'),
                      ],
                      onSelected: (code) =>
                          settings.setLanguage(code.isEmpty ? null : code),
                    ),
                  ),
                  _MenuTile(
                    // The field is taller than a one-line tile: room around it.
                    contentPadding: _MenuField.tilePadding,
                    title: Text(l10n.noteNamesLabel),
                    field: _MenuField<NoteNaming>(
                      key: const Key('noteNamesMenu'),
                      label: l10n.noteNamesLabel,
                      selected: settings.naming,
                      choices: [
                        Choice(
                          value: NoteNaming.auto,
                          title: l10n.noteNamesAuto,
                          short: l10n.noteNamesAutoShort,
                        ),
                        Choice(
                          value: NoteNaming.solfege,
                          title: l10n.noteNamesSolfege,
                        ),
                        Choice(
                          value: NoteNaming.letters,
                          title: l10n.noteNamesLetters,
                        ),
                        Choice(
                          value: NoteNaming.german,
                          title: l10n.noteNamesGerman,
                        ),
                      ],
                      onSelected: settings.setNaming,
                    ),
                  ),
                  SwitchListTile(
                    value: settings.keepScreenOn,
                    onChanged: settings.setKeepScreenOn,
                    title: Text(l10n.keepScreenOnTitle),
                    subtitle: Text(l10n.keepScreenOnSubtitle),
                  ),
                  SwitchListTile(
                    value: settings.gesturesLocked,
                    onChanged: settings.setGesturesLocked,
                    title: Text(l10n.gesturesLockedTitle),
                    subtitle: Text(l10n.gesturesLockedSubtitle),
                  ),
                  _MenuTile(
                    title: Text(l10n.octaveNumberingLabel),
                    subtitle: Text(l10n.octaveNumberingHint),
                    field: _MenuField<OctaveNumbering>(
                      key: const Key('octaveNumberingMenu'),
                      label: l10n.octaveNumberingLabel,
                      selected: settings.octaveNumbering,
                      choices: [
                        // Each with what it calls the A of 440 Hz and a bass's
                        // low E.
                        for (final (numbering, title, short) in [
                          (
                            OctaveNumbering.scientific,
                            l10n.octaveScientific,
                            l10n.octaveScientificShort,
                          ),
                          (OctaveNumbering.italian, l10n.octaveItalian, null),
                        ])
                          Choice(
                            value: numbering,
                            title: title,
                            short: short,
                            subtitle: l10n.octaveExamples(
                              const Note(
                                9,
                                4,
                              ).label(names, numbering: numbering),
                              const Note(
                                4,
                                1,
                              ).label(names, numbering: numbering),
                            ),
                          ),
                      ],
                      onSelected: settings.setOctaveNumbering,
                    ),
                  ),
                  // For the tuner and the harmony alike, so with what the
                  // whole app shows (26 December 2026; it was the tuner's).
                  _MenuTile(
                    title: Text(l10n.referencePitch),
                    subtitle: Text(l10n.referencePitchHint(example)),
                    // The field announces its name too, not only "440 Hz".
                    field: _MenuField<double>(
                      key: const Key('referencePitchMenu'),
                      label: l10n.referencePitch,
                      selected: settings.a4,
                      choices: [
                        // The named ones (baroque, concert pitch...) say so,
                        // to be found at a glance among the thirty-one.
                        for (final hz in referencePitches)
                          Choice(
                            value: hz,
                            title: '${hz.round()} Hz',
                            subtitle: pitchNames[hz],
                          ),
                      ],
                      onSelected: settings.setReferencePitch,
                    ),
                  ),
                ],
              ),
              // What the tuner compares with.
              SectionGroup(
                title: l10n.tunerTab,
                grouped: true,
                children: [
                  _MenuTile(
                    title: Text(l10n.inTuneZoneTitle),
                    subtitle: Text(l10n.inTuneZoneSubtitle),
                    field: _MenuField<double>(
                      key: const Key('inTuneZoneMenu'),
                      label: l10n.inTuneZoneTitle,
                      selected: settings.inTuneCents,
                      choices: [
                        for (final cents in AppSettings.inTuneChoices)
                          Choice(
                            value: cents,
                            title: l10n.centsValue('±${cents.round()}'),
                          ),
                      ],
                      onSelected: settings.setInTuneCents,
                    ),
                  ),
                  // One block: the name over its buttons.
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        title: Text(l10n.transpositionTitle),
                        subtitle: Text(l10n.transpositionSubtitle),
                      ),
                      // The key the instrument's written C sounds; C is concert
                      // pitch.
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                        child: Semantics(
                          label: l10n.transpositionTitle,
                          container: true,
                          child: SegmentedButton<Transposition>(
                            key: const Key('transposition'),
                            showSelectedIcon: false,
                            segments: [
                              for (final t in Transposition.values)
                                ButtonSegment(
                                  value: t,
                                  label: Text(Note(t.key, 4).name(names)),
                                  tooltip: t == Transposition.c
                                      ? l10n.transpositionConcert
                                      : null,
                                ),
                            ],
                            selected: {settings.transposition},
                            onSelectionChanged: (s) =>
                                settings.setTransposition(s.first),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              SectionGroup(
                title: l10n.harmonyTab,
                grouped: true,
                children: [
                  _MenuTile(
                    contentPadding: _MenuField.tilePadding,
                    title: Text(l10n.circleLayoutLabel),
                    field: _MenuField<CircleLayout>(
                      key: const Key('circleLayoutMenu'),
                      label: l10n.circleLayoutLabel,
                      selected: settings.circleLayout,
                      choices: [
                        Choice(
                          value: CircleLayout.fifths,
                          title: l10n.circleLayoutFifths,
                          short: l10n.circleLayoutFifthsShort,
                        ),
                        Choice(
                          value: CircleLayout.chromatic,
                          title: l10n.circleLayoutChromatic,
                          short: l10n.circleLayoutChromaticShort,
                        ),
                      ],
                      onSelected: settings.setCircleLayout,
                    ),
                  ),
                ],
              ),
              // The guide and the About box.
              SectionGroup(
                title: l10n.aboutTooltip,
                grouped: true,
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.help_outline,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    title: Text(l10n.guideTitle),
                    onTap: () => showGuide(context),
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.info_outline,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    title: Text(l10n.aboutVersionLicences),
                    onTap: () => showLowEndAbout(context),
                  ),
                ],
              ),
              // Rating and recommending the app, asked once in a line, never
              // in a window of its own (28 November 2026).
              SectionGroup(
                title: l10n.appTitle,
                grouped: true,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                    child: Text(l10n.supportText),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                    // Side by side; under each other when the text is large.
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        // Only the Android app is on Google Play; the web
                        // app has no store.
                        if (!kIsWeb)
                          MergeSemantics(
                            child: Semantics(
                              hint: l10n.rateButtonHint,
                              child: FilledButton.icon(
                                key: const Key('rateLink'),
                                onPressed: () => openLink(playStoreUrl),
                                icon: const Icon(Icons.star),
                                label: Text(l10n.rateButton),
                              ),
                            ),
                          ),
                        FilledButton.icon(
                          key: const Key('shareApp'),
                          onPressed: () => shareLowEndFrom(context),
                          icon: const Icon(Icons.share_outlined),
                          label: Text(l10n.shareButton),
                        ),
                        // Only in a browser tab of the web app that can
                        // install it (10 December 2026).
                        ListenableBuilder(
                          listenable: AudioScope.of(context).install,
                          builder: (context, _) {
                            final install = AudioScope.of(context).install;
                            if (!install.offered) {
                              return const SizedBox.shrink();
                            }
                            return FilledButton.icon(
                              key: const Key('installAppButton'),
                              onPressed: () =>
                                  installLowEndFrom(context, install),
                              icon: Icon(installIcon(install)),
                              label: Text(l10n.installButton),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              // Last, where the app comes from.
              SectionGroup(
                title: l10n.thanksTitle,
                grouped: true,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                    child: Text(l10n.thanksText),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      // A link out, said by its icon and its words.
                      child: FilledButton.icon(
                        key: const Key('orchestraLink'),
                        onPressed: () => openLink(orchestraUrl),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: Text(l10n.thanksInstagram),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A line of the settings with a menu field. Side by side with its name, as
/// a list tile; with the phone's text enlarged ([_MenuField.stackedFrom]) the
/// name has too little room beside the field, and the field goes under the
/// name, as wide as the page, so that no value is cut.
class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.title,
    this.subtitle,
    required this.field,
    this.contentPadding,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget field;
  final EdgeInsetsGeometry? contentPadding;

  @override
  Widget build(BuildContext context) {
    if (_MenuField.textScale(context) < _MenuField.stackedFrom) {
      final words = subtitle;
      if (words == null) {
        return ListTile(
          contentPadding: contentPadding,
          title: title,
          trailing: field,
        );
      }
      // The words under the name and its field, as wide as the block:
      // squeezed beside the field they took three lines (26 December 2026).
      final theme = Theme.of(context);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: _MenuField.tilePadding,
            title: title,
            trailing: field,
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 12),
            child: DefaultTextStyle.merge(
              style:
                  ListTileTheme.of(context).subtitleTextStyle ??
                  theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
              child: words,
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: contentPadding,
          title: title,
          subtitle: subtitle,
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 8),
          child: field,
        ),
      ],
    );
  }
}

/// A setting chosen from a list: the field of the rows under the dials, its
/// name left to the line it ends, opening the menu of the whole app.
class _MenuField<T> extends StatelessWidget {
  const _MenuField({
    super.key,
    required this.label,
    required this.selected,
    required this.choices,
    required this.onSelected,
  });

  /// One width for every menu of the page, so that their edges line up
  /// (26 December 2026). A long choice has a short name for the field
  /// ("System" for "System language"), so that nothing shrinks in it.
  static const double width = 176;

  /// Around a tile whose only line is its title, so that two such fields
  /// one under the other do not touch. Across, the Material 3 list tile's
  /// own (16 dp before, 24 after), so that every field and switch of the
  /// page ends on the same line.
  static const tilePadding = EdgeInsetsDirectional.fromSTEB(12, 4, 12, 4);

  final String label;
  final T selected;
  final List<Choice<T>> choices;
  final ValueChanged<T> onSelected;

  static String _shown<T>(Choice<T> c) => c.short ?? c.title;

  /// From this text scale on, the field goes under its name (see
  /// [_MenuTile]) and takes the whole width.
  static const double stackedFrom = 1.15;

  static double textScale(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(14) / 14;

  @override
  Widget build(BuildContext context) => SizedBox(
    // Large text needs a wider field; side by side with the name, only as
    // far as there is room.
    width: textScale(context) >= stackedFrom
        ? double.infinity
        : math.min(
            width * math.max(1, textScale(context)),
            MediaQuery.sizeOf(context).width * 0.6,
          ),
    child: LabeledField(
      label: label,
      showLabel: false,
      // Never ends in "…": a long value shrinks a little to fit.
      fitValue: true,
      value: _shown(choices.firstWhere((c) => c.value == selected)),
      onTap: () async {
        final picked = await showChoiceMenu(
          anchor: context,
          selected: selected,
          choices: choices,
        );
        if (picked != null) onSelected(picked);
      },
    ),
  );
}
