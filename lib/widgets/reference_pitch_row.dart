import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../audio/audio_scope.dart';
import '../audio/pitch.dart';
import '../features/tuner/reference_tone.dart';
import '../l10n/app_localizations.dart';
import 'choice_menu.dart';
import 'number_sheet.dart';
import 'row_controls.dart';
import 'section_icons.dart';
import 'step_button.dart';

/// The reference A, also in the settings, at hand on the tuner: a field with
/// its name on the border with, beside it, the tuning fork, a toggle that
/// sounds that pitch, then − and + side by side at the right end, to step
/// through the hertz from 415 to 445 without covering the field.
/// A touch on the field types a pitch or chooses one of the standard ones. The same
/// pieces as the rows of the metronome and the harmony.
class ReferencePitchRow extends StatelessWidget {
  const ReferencePitchRow({super.key, required this.tone});

  final ReferenceTone tone;

  /// The standard pitches offered by the field: baroque, Verdi's, concert
  /// pitch and the orchestras'.
  static const standard = [415.0, 432.0, 440.0, 442.0];

  /// The range is 30 Hz, a tenth of the tempo's: a held − or + goes by fives
  /// after about a second, or it would reach the end by ones.
  static const _fivesAfter = Duration(seconds: 1);

  /// The names of the [standard] pitches, under them in the lists.
  static Map<double, String> standardNames(AppLocalizations l10n) => {
    415.0: l10n.pitchBaroque,
    432.0: l10n.pitchVerdi,
    440.0: l10n.pitchConcert,
    442.0: l10n.pitchOrchestras,
  };

  @override
  Widget build(BuildContext context) {
    final settings = AudioScope.of(context).settings;
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final a4 = settings.a4;
        // Held, by fives it goes to the next multiple of 5, as the tempo does.
        void step(int direction, [int unit = 1]) {
          final now = settings.a4.round();
          final target = direction > 0
              ? (now ~/ unit + 1) * unit
              : (now - 1) ~/ unit * unit;
          final hz = target.toDouble().clamp(
            minReferencePitch,
            maxReferencePitch,
          );
          if (hz != settings.a4) settings.setReferencePitch(hz);
        }

        return Row(
          children: [
            Expanded(
              child: LabeledField(
                label: l10n.referencePitch,
                value: '${a4.round()} Hz',
                fitValue: true,
                typed: true,
                onTap: () => _choose(context),
              ),
            ),
            const SizedBox(width: rowGap),
            _ForkButton(
              tone: tone,
              label: l10n.tuningForkLabel(
                const Note(
                  9,
                  4,
                ).name(settings.noteNames(Localizations.localeOf(context))),
                '${a4.round()}',
              ),
            ),
            const SizedBox(width: rowGap),
            // − beside +, both at the right end: a thumb on − no longer
            // covers the pitch it changes (Luigi, 28/12).
            StepButton(
              icon: Icons.remove,
              tooltip: l10n.lowerPitch,
              onStep: a4 > minReferencePitch ? () => step(-1) : null,
              onHold: (unit) => step(-1, unit),
              fivesAfter: _fivesAfter,
            ),
            const SizedBox(width: rowGap),
            StepButton(
              icon: Icons.add,
              tooltip: l10n.higherPitch,
              onStep: a4 < maxReferencePitch ? () => step(1) : null,
              onHold: (unit) => step(1, unit),
              fivesAfter: _fivesAfter,
            ),
          ],
        );
      },
    );
  }

  /// A pitch typed in, with the four standard ones to choose from.
  Future<void> _choose(BuildContext context) async {
    final settings = AudioScope.of(context).settings;
    final l10n = AppLocalizations.of(context);
    final names = standardNames(l10n);
    final hz = await showNumberSheet(
      context,
      title: l10n.referencePitch,
      unit: 'Hz',
      current: settings.a4.round(),
      min: minReferencePitch.round(),
      max: maxReferencePitch.round(),
      fieldKey: const Key('pitchField'),
      shortcuts: [
        for (final hz in standard)
          Choice(
            value: hz.round(),
            title: '${hz.round()} Hz',
            subtitle: names[hz],
          ),
      ],
    );
    if (hz != null) settings.setReferencePitch(hz.toDouble());
  }
}

/// The tuning fork: it plays the reference A until touched again, and its
/// lines breathe while it does.
class _ForkButton extends StatelessWidget {
  const _ForkButton({required this.tone, required this.label});

  final ReferenceTone tone;
  final String label;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: tone,
    builder: (context, _) {
      final on = tone.isPlaying;
      return RowButton(
        key: const Key('tuningFork'),
        tooltip: label,
        toggled: on,
        onPressed: () {
          HapticFeedback.lightImpact();
          tone.toggle();
        },
        label: SoundingFork(
          size: 24,
          sounding: on,
          color: on
              ? LowEndColors.of(context).onActiveFill
              : LowEndColors.of(context).pressFill,
        ),
      );
    },
  );
}
