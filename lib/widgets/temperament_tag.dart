// PROTOTYPE (not for main): where the app says that the notes are not equal
// tempered.
import 'package:material_ui/material_ui.dart';

import '../app/settings_page.dart';
import '../audio/pitch.dart';
import '../audio/temperament.dart';

/// 'hub', 'top', 'warn', 'cents' or 'none'.
String previewUi = 'top';

/// Whether the prototype fixes the small and landscape layouts.
bool previewFixSmall = false;

/// "Vallotti · Do": the temperament and the note it starts from.
String temperamentTag(NoteNames names) =>
    '${previewTemperament.title} · ${Note(previewStart, 4).name(names, flat: const {3, 8, 10}.contains(previewStart))}';

bool showsTag(String where) =>
    !previewTemperament.isEqual && previewUi == where;

/// The tag at the top left of a section, across from the gear.
class TemperamentChip extends StatelessWidget {
  const TemperamentChip({super.key, required this.names, this.warn = false});

  final NoteNames names;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = warn
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      label:
          'Temperamento ${previewTemperament.title}, nota di partenza ${Note(previewStart, 4).name(names)}',
      excludeSemantics: true,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          foregroundColor: color,
          minimumSize: const Size(kMinInteractiveDimension, kMinInteractiveDimension),
          padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 0),
          textStyle: theme.textTheme.titleSmall,
        ),
        icon: Icon(warn ? Icons.warning_amber_rounded : Icons.tune, size: 20),
        label: Text(temperamentTag(names)),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
        ),
      ),
    );
  }
}
