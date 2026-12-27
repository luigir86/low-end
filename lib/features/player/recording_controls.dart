import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/notice.dart';
import '../../app/style.dart';
import '../../audio/recorded_track.dart';
import '../../audio/system_track_files.dart';
import '../../audio/track_output.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/row_controls.dart';
import 'clock_text.dart';
import 'player_controller.dart';
import 'recording_controller.dart';
import 'take_name.dart';

/// Asks whether to delete a take that is not saved: the one being
/// recorded, or the one open when the X, REC or another track would throw
/// it away (RF-PLY-21). Answers true for Delete.
Future<bool> askDelete(BuildContext context) async {
  final strings = AppLocalizations.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(strings.takeDeleteQuestion),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            // In the colour of errors and REC: this one deletes.
            TextButton(
              key: deleteKey,
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.takeDelete),
            ),
          ],
        ),
      ) ??
      false;
}

/// The Delete button of [askDelete].
const deleteKey = Key('takeDelete');

/// [askDelete], only when [track] is a take not saved: a file or a saved
/// take goes without a question.
Future<bool> confirmDelete(BuildContext context, TrackRef? track) async {
  if (track is! RecordedTrack || track.saved) return true;
  return askDelete(context);
}

/// Save and Share, between the take and REC: only with a take open, so
/// that the track's name has the row to itself and nothing is shown off.
List<Widget> takeButtons(
  BuildContext context, {
  VoidCallback? onSave,
  VoidCallback? onShare,
}) {
  final strings = AppLocalizations.of(context);
  return [
    const SizedBox(width: rowGap),
    RowButton(
      key: saveKey,
      tooltip: strings.takeSave,
      onPressed: onSave,
      label: const Icon(Icons.save_outlined, size: 24),
    ),
    const SizedBox(width: rowGap),
    RowButton(
      key: shareKey,
      tooltip: strings.takeShare,
      onPressed: onShare,
      label: const Icon(Icons.share_outlined, size: 24),
    ),
    const SizedBox(width: rowGap),
  ];
}

const saveKey = Key('takeSave');
const shareKey = Key('takeShare');

/// The track row while recording: the red dot and the time with Discard in
/// the field, where the track has its own, and Stop in
/// REC's place (RF-PLY-20). The recording itself is [RecordingController].
class RecordingRow extends StatefulWidget {
  const RecordingRow({required this.recording, super.key});
  final RecordingController recording;
  @override
  State<RecordingRow> createState() => _RecordingRowState();
}

class _RecordingRowState extends State<RecordingRow> {
  /// Whether the red dot is at full strength: it blinks, as a recorder's
  /// lamp does, with two drawings a second and not one for every frame of
  /// the screen over a take that may last an hour.
  final _lit = ValueNotifier(true);
  static const _blink = Duration(milliseconds: 600);
  Timer? _blinks;

  @override
  void initState() {
    super.initState();
    widget.recording.addListener(_syncBlink);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBlink();
  }

  void _syncBlink() {
    if (!mounted) return;
    final on = widget.recording.status == RecordingStatus.recording;
    if (on && !MediaQuery.disableAnimationsOf(context)) {
      _blinks ??= Timer.periodic(_blink, (_) => _lit.value = !_lit.value);
    } else {
      _blinks?.cancel();
      _blinks = null;
      _lit.value = true;
    }
  }

  @override
  void dispose() {
    widget.recording.removeListener(_syncBlink);
    _blinks?.cancel();
    _lit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final recording = widget.recording;
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: recording,
      builder: (context, _) {
        final started = recording.status == RecordingStatus.recording;
        final ending = recording.status == RecordingStatus.finishing;
        // The same slots as the track row, so that nothing moves: the field
        // with its X, then Stop where REC was.
        return Row(
          children: [
            Expanded(
              child: Stack(
                children: [
                  InputDecorator(
                    decoration: InputDecoration(
                      labelText: strings.takeRecording,
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(
                          Radius.circular(LowEndShape.fieldRadius),
                        ),
                      ),
                      contentPadding: const EdgeInsets.fromLTRB(12, 16, 4, 16),
                      // The X lies over this room, as in a [LabeledField].
                      suffixIcon: const SizedBox(
                        width: kMinInteractiveDimension - 4,
                      ),
                      suffixIconConstraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 24,
                      ),
                    ),
                    child: Row(
                      children: [
                        if (started) ...[
                          RepaintBoundary(
                            child: ValueListenableBuilder<bool>(
                              valueListenable: _lit,
                              // A box and not an icon: a glyph that changes
                              // colour is laid out again, and the page with it.
                              builder: (context, lit, _) => DecoratedBox(
                                key: const Key('recordingDot'),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: theme.colorScheme.error.withValues(
                                    alpha: lit ? 1 : 0.4,
                                  ),
                                ),
                                child: const SizedBox.square(dimension: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: started
                              // Changes every second: painted alone.
                              ? RepaintBoundary(
                                  child: ValueListenableBuilder<Duration>(
                                    valueListenable: recording.elapsed,
                                    builder: (context, time, _) => Text(
                                      clockText(time),
                                      style: theme.textTheme.bodyLarge,
                                    ),
                                  ),
                                )
                              : Text(
                                  strings.takeStarting,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyLarge,
                                ),
                        ),
                      ],
                    ),
                  ),
                  PositionedDirectional(
                    end: 0,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: IconButton(
                        key: const Key('takeDiscard'),
                        tooltip: strings.takeDiscard,
                        onPressed: ending
                            ? null
                            : () =>
                                  recording.discardIf(() => askDelete(context)),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: rowGap),
            Tooltip(
              message: strings.takeStop,
              excludeFromSemantics: true,
              // One node, "Stop, button": without the merge VoiceOver found a
              // "Stop" group and, inside it, a button with no name.
              child: MergeSemantics(
                child: Semantics(
                  label: strings.takeStop,
                  child: FilledButton(
                    key: const Key('takeStop'),
                    onPressed: started ? recording.finish : null,
                    style: FilledButton.styleFrom(
                      sizeVariant: ButtonSizeVariant.medium,
                      // Square, as a toggle that is on: it is recording.
                      shapeVariant: ButtonShapeVariant.square,
                      backgroundColor: theme.colorScheme.error,
                      foregroundColor: theme.colorScheme.onError,
                      padding: const EdgeInsets.symmetric(
                        horizontal: rowButtonInset / 2,
                        vertical: rowButtonPadding,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    // As tall as the buttons beside it, with large text too.
                    child: SizedBox(
                      height: math.max(
                        24,
                        MediaQuery.textScalerOf(context).scale(rowLineHeight),
                      ),
                      child: const Icon(Icons.stop, size: 24),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class TakeActions extends StatefulWidget {
  const TakeActions({
    required this.take,
    required this.source,
    required this.player,
    required this.record,
    super.key,
  });
  final RecordedTrack take;
  final PlayerController player;
  final Widget record;
  final Widget Function(String label) source;
  @override
  State<TakeActions> createState() => _TakeActionsState();
}

class _TakeActionsState extends State<TakeActions> {
  bool busy = false;

  /// Asks for the take's name (Take1_9_nov_2026 to start with), then
  /// shares it through the system's share window or saves it.
  Future<void> export(bool share) async {
    final take = widget.take;
    final strings = AppLocalizations.of(context);
    setState(() => busy = true);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => TakeNameDialog(take: take, share: share),
    );
    if (!mounted) return;
    if (name == null) {
      setState(() => busy = false);
      return;
    }
    widget.player.renameTake(name);
    String? message;
    try {
      if (share) {
        if (!await shareRecording(take)) {
          message = strings.takeShareUnavailable;
        }
      } else if (await saveRecording(take)) {
        take.saved = true;
      }
    } catch (e) {
      message = strings.takeError;
    }
    if (!mounted) return;
    setState(() => busy = false);
    if (message != null) {
      NoticeHost.of(context).show(message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final saved = widget.take.saved;
    return Row(
      children: [
        Expanded(
          child: IgnorePointer(
            ignoring: busy,
            child: widget.source(
              saved ? strings.takeSaved : strings.takeTemporary,
            ),
          ),
        ),
        ...takeButtons(
          context,
          onSave: busy || saved ? null : () => export(false),
          onShare: busy ? null : () => export(true),
        ),
        // Last, as with no take and while recording: REC never moves.
        IgnorePointer(ignoring: busy, child: widget.record),
      ],
    );
  }
}

/// The take's name, ready to be changed, before it is shared or saved.
/// It answers the new name, or null if the person changed their mind.
class TakeNameDialog extends StatefulWidget {
  const TakeNameDialog({required this.take, required this.share, super.key});
  final RecordedTrack take;
  final bool share;

  static const nameKey = Key('takeName');
  static const confirmKey = Key('takeExport');

  @override
  State<TakeNameDialog> createState() => _TakeNameDialogState();
}

class _TakeNameDialogState extends State<TakeNameDialog> {
  // The whole name is selected: typing replaces it.
  late final name = TextEditingController(text: widget.take.fileName)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.take.fileName.length,
    );

  @override
  void initState() {
    super.initState();
    name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  String get clean => cleanTakeName(name.text);

  void done() {
    if (clean.isEmpty) return;
    Navigator.pop<String>(context, clean);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final ready = clean.isNotEmpty;
    final extension = widget.take.extension;
    return AlertDialog(
      title: Text(widget.share ? strings.takeShare : strings.takeSave),
      content: TextField(
        key: TakeNameDialog.nameKey,
        controller: name,
        autofocus: true,
        maxLength: maxTakeNameLength,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: strings.takeNameLabel,
          suffixText: extension.isEmpty ? null : '.$extension',
          counterText: '',
        ),
        onSubmitted: (_) => done(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          key: TakeNameDialog.confirmKey,
          onPressed: ready ? done : null,
          child: Text(widget.share ? strings.takeShare : strings.takeSave),
        ),
      ],
    );
  }
}
