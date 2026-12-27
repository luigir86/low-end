import 'package:flutter/widgets.dart';

import '../../l10n/app_localizations.dart';
import '../../widgets/choice_menu.dart';
import '../../widgets/number_sheet.dart';
import 'metronome_controller.dart';

/// The tempi offered to pick from.
const tempoPresets = [60, 80, 100, 120, 140];

/// Asks for the tempo with the keyboard, with a few usual ones to pick, and
/// sets it on [metronome]. The same sheet as the reference A.
Future<void> showTempoDialog(
  BuildContext context,
  MetronomeController metronome,
) async {
  final bpm = await askTempo(context, metronome);
  if (bpm != null) metronome.setBpm(bpm);
}

/// The tempo typed or picked, starting from [metronome]'s and in its range;
/// null when the sheet is closed without one.
Future<int?> askTempo(BuildContext context, MetronomeController metronome) =>
    showNumberSheet(
      context,
      title: AppLocalizations.of(context).setTempo,
      unit: 'BPM',
      current: metronome.bpm,
      min: MetronomeController.minBpm,
      max: metronome.maxTempo,
      shortcuts: [
        for (final b in tempoPresets) Choice(value: b, title: '$b BPM'),
      ],
    );
