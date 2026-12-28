import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../widgets/choice_menu.dart';
import 'time_signature.dart';

/// Asks for the time signature, [current] being ticked; null when the sheet
/// is closed without a choice. [above] are other settings of the bar, over
/// the list, where they are seen without scrolling (the metronome's click on
/// 2 and 4).
Future<TimeSignature?> askSignature(
  BuildContext context, {
  required TimeSignature current,
  List<Widget> above = const [],
}) => showModalBottomSheet<TimeSignature>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Titled like the other sheets (the songs).
          Semantics(
            header: true,
            child: Text(
              AppLocalizations.of(context).timeSignature,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          ...above,
          for (final s in TimeSignature.all)
            ChoiceTile(
              title: Text(s.label),
              // How the bar is felt: 3/4 is "3", 6/8 is "3 + 3".
              subtitle: s.grouped ? Text(s.feel) : null,
              selected: s == current,
              onTap: () => Navigator.of(context).pop(s),
            ),
        ],
      ),
    ),
  ),
);
