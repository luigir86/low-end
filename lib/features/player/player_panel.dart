import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/notice.dart';
import '../../audio/audio_scope.dart';
import '../../audio/recorded_track.dart';
import '../../audio/track_output.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/choice_menu.dart';
import '../../widgets/dial.dart';
import '../../widgets/row_controls.dart';
import '../../widgets/selected.dart';
import 'clock_text.dart';
import 'passage_strip.dart';
import 'player_controller.dart';
import 'player_dial.dart';
import 'recording_controller.dart';
import 'recording_controls.dart';

/// The full-track dial and three fixed rows: waveform, transport, track.
class PlayerPanel extends StatefulWidget {
  const PlayerPanel({super.key});

  /// Marks the field that names the track, for tests.
  static const trackFieldKey = Key('playerTrack');

  /// Keys for the speed, loop control and file error.
  static const speedFieldKey = Key('playerSpeed');
  static const loopSwitchKey = Key('playerLoop');
  static const loopWordsKey = Key('playerLoopWords');
  static const messageKey = Key('playerMessage');
  static const recordKey = Key('playerRecord');
  static const newPassageKey = Key('playerNewPassage');

  /// The speeds offered in the menu, in percent: the usual steps of study,
  /// from half speed up, a little faster at the end.
  static const speedChoices = [50, 60, 70, 75, 80, 85, 90, 95, 100, 110, 125];

  @override
  State<PlayerPanel> createState() => _PlayerPanelState();
}

class _PlayerPanelState extends State<PlayerPanel>
    with AutomaticKeepAliveClientMixin {
  RecordingController? _recording;
  StreamSubscription<RecordingProblem>? _problems;
  bool _keepAlive = false;

  /// Kept alive while recording, so that sliding away finishes the take
  /// instead of losing the panel under it.
  @override
  bool get wantKeepAlive => _keepAlive;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = AudioScope.of(context).recording;
    if (next == _recording) return;
    _recording?.removeListener(_syncKeepAlive);
    _problems?.cancel();
    _recording = next..addListener(_syncKeepAlive);
    _problems = next.problems.listen(_showProblem);
  }

  void _syncKeepAlive() {
    final active = _recording!.active;
    if (active == _keepAlive) return;
    _keepAlive = active;
    updateKeepAlive();
  }

  void _showProblem(RecordingProblem problem) {
    if (!mounted) return;
    final strings = AppLocalizations.of(context);
    NoticeHost.of(context).show(switch (problem) {
      RecordingProblem.permissionDenied =>
        kIsWeb ? strings.takeMicDeniedWeb : strings.takeMicDenied,
      RecordingProblem.micMissing => strings.micMissing,
      RecordingProblem.micBusy => strings.micBusy,
      RecordingProblem.failed => strings.takeError,
    });
  }

  @override
  void dispose() {
    _recording?.removeListener(_syncKeepAlive);
    _problems?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final player = AudioScope.of(context).player;
    final recorder = _recording!;
    final strings = AppLocalizations.of(context);
    // The rows are built again only when what they show changes: while A or B
    // is dragged the player speaks at every move of the finger, and only the
    // ring and the strip follow it.
    return Selected<Object?>(
      listenable: Listenable.merge([player, recorder]),
      select: () => (
        recorder.status,
        recorder.levels,
        player.track,
        player.title,
        player.duration,
        player.status,
        player.problem,
      ),
      builder: (context) {
        final recording = recorder.active;
        Widget onPlayer(Widget Function() build) => ListenableBuilder(
          listenable: player,
          builder: (context, _) => build(),
        );
        Widget source(String label, {String? value}) => LabeledField(
          key: PlayerPanel.trackFieldKey,
          label: label,
          value: value ?? player.title ?? strings.playerChoose,
          // The words of the app shrink to fit; a long title is cut.
          fitValue: value != null || player.title == null,
          // Over a take not saved it asks once another file is chosen, not
          // before: closing the chooser loses nothing.
          onTap: player.pick,
          // Scarta: empties the Player, a take as well as a file; a take not
          // saved only after a yes.
          onClear: player.track == null
              ? null
              : () async {
                  if (await confirmDelete(context, player.track)) {
                    await player.close();
                  }
                },
          clearTooltip: strings.takeDiscard,
        );
        final rec = RowButton(
          key: PlayerPanel.recordKey,
          outlined: true,
          tooltip: strings.takeRecord,
          onPressed: () async {
            if (!await confirmDelete(context, player.track)) return;
            if (!context.mounted) return;
            await recorder.start();
          },
          // A small dot in the room of a full icon: as wide as the others.
          label: SizedBox.square(
            dimension: 24,
            child: Icon(
              Icons.circle,
              color: Theme.of(context).colorScheme.error,
              size: 18,
            ),
          ),
        );
        final track = player.track;
        return DialLayout(
          dial: onPlayer(
            () => PlayerDial(
              player: player,
              recordingTime: recording ? recorder.elapsed : null,
              takeLevels: recorder.levels,
              onStopRecording: recorder.status == RecordingStatus.recording
                  ? recorder.finish
                  : null,
            ),
          ),
          // While recording, the ring shows the take: the rows under it are
          // off and empty, as with no track, and not still those of the
          // track that waits under it.
          header: onPlayer(
            () => _FirstRow(player: player, recording: recording),
          ),
          upper: AbsorbPointer(
            absorbing: recording,
            child: ExcludeSemantics(
              excluding: recording,
              child: Selected<Object?>(
                listenable: player,
                select: () => (
                  player.speed,
                  player.loopStart == null,
                  player.loopEnd == null,
                  player.looping,
                ),
                builder: (_) =>
                    _ControlRow(player: player, recording: recording),
              ),
            ),
          ),
          lower: recording
              ? RecordingRow(recording: recorder)
              : track is RecordedTrack
              ? TakeActions(
                  key: ValueKey(track.uri),
                  take: track,
                  player: player,
                  source: (label) =>
                      source(label, value: clockText(player.duration)),
                  record: rec,
                )
              : Row(
                  children: [
                    Expanded(child: source(strings.playerTrack)),
                    const SizedBox(width: rowGap),
                    rec,
                  ],
                ),
        );
      },
    );
  }
}

/// The passage button: as wide as three buttons of the row and the gaps
/// between them, where the row has the room.
const loopSwitchWidth = 3 * kMinInteractiveDimension + 2 * rowGap;

/// Show file errors in the space normally occupied by the waveform.
class _FirstRow extends StatelessWidget {
  const _FirstRow({required this.player, required this.recording});

  final PlayerController player;
  final bool recording;

  @override
  Widget build(BuildContext context) {
    // The strip is always in its place, as every row of the other tabs:
    // off, like the buttons under it, until a track is open. Only a file
    // error takes its room.
    final ready = !recording && player.status == PlayerStatus.ready;
    final strip = recording || player.problem == null;
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : Durations.medium2,
      switchInCurve: Easing.standard,
      switchOutCurve: Easing.standard,
      child: strip
          ? IgnorePointer(
              key: const ValueKey('strip'),
              ignoring: !ready,
              child: ExcludeSemantics(
                excluding: !ready,
                child: AnimatedOpacity(
                  opacity: ready ? 1 : 0.38,
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : Durations.medium2,
                  curve: Easing.standard,
                  child: PassageStrip(
                    player: player,
                    empty: recording || !ready,
                  ),
                ),
              ),
            )
          : _MessageRow(key: const ValueKey('message'), player: player),
    );
  }
}

/// An accessible file error in the waveform row.
class _MessageRow extends StatelessWidget {
  const _MessageRow({super.key, required this.player});

  final PlayerController player;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final text = switch (player.problem) {
      TrackProblem.unreadable => l10n.playerUnreadable,
      TrackProblem.missing => l10n.playerMissing,
      null => null,
    };
    if (text == null) return const SizedBox.shrink();
    return Semantics(
      // A fault is announced; the hint is not, it must not speak at every
      // change.
      liveRegion: true,
      child: Text(
        text,
        key: PlayerPanel.messageKey,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
    );
  }
}

class _ControlRow extends StatelessWidget {
  const _ControlRow({required this.player, required this.recording});

  final PlayerController player;
  final bool recording;

  /// The short list of speeds, opened under the field.
  Future<void> _chooseSpeed(BuildContext context) async {
    final picked = await showChoiceMenu<int>(
      anchor: context,
      selected: player.speed,
      choices: [
        for (final p in PlayerPanel.speedChoices)
          Choice(value: p, title: '$p%'),
      ],
    );
    if (picked != null) player.setSpeed(picked);
  }

  /// What stands beside the passage button: the button that clears it, two
  /// gaps and a speed field wide enough to be read.
  static const _besideLoop = kMinInteractiveDimension + 2 * rowGap + 92.0;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _row(context, box.maxWidth));

  Widget _row(BuildContext context, double room) {
    final l10n = AppLocalizations.of(context);
    final ready = !recording && player.status == PlayerStatus.ready;
    final hasLoop = !recording && player.hasLoop;
    final marked =
        !recording && (player.loopStart != null || player.loopEnd != null);
    final active = !recording && player.looping;
    final pending = !recording && player.loopStart != null && !hasLoop;
    final capturing = !hasLoop;
    // A take opens at full speed.
    final speed = recording ? 100 : player.speed;
    final label = active
        ? l10n.playerLoopActive
        : hasLoop
        ? l10n.playerResumeLoop
        : pending
        ? l10n.playerCaptureEnd
        : l10n.playerCaptureStart;
    final enabled = ready && player.duration >= PlayerController.minLoop;
    return Row(
      children: [
        // A switch, as the tuning fork and REC: only a bronze edge while off
        // and while A and B are marked, ivory and square only while the loop
        // plays, so that ivory says one thing: the loop is on.
        // As wide as three buttons, with what a touch does: the letter of
        // the point it sets, drawn like its handle on the ring, or the loop
        // sign once there is a passage, and the words beside it. To a screen
        // reader it is an action while it marks a point, and a toggle once
        // there is a passage.
        SizedBox(
          width: math.min(loopSwitchWidth, room - _besideLoop),
          child: RowButton(
            key: PlayerPanel.loopSwitchKey,
            tooltip: label,
            toggled: hasLoop ? active : null,
            outlined: capturing,
            onPressed: enabled ? player.captureOrToggle : null,
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (capturing)
                  LetterBadge(pending ? 'B' : 'A')
                else
                  const Icon(Icons.repeat, size: 24),
                const SizedBox(width: 8),
                // Already the button's name (its tooltip): not said twice.
                Flexible(
                  child: ExcludeSemantics(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        key: PlayerPanel.loopWordsKey,
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: rowGap),
        // Always in its place, off until a point is set: a button that comes
        // and goes is harder to find. Beside the passage button, as REC is
        // beside the track, so that the strip has its whole row.
        // An action, so filled like every action (docs/style.md, Buttons).
        RowButton(
          key: PlayerPanel.newPassageKey,
          tooltip: l10n.playerNewPassage,
          // The loop sign struck through: this button throws the loop away
          // (Luigi, 27 December 2026: the circling arrow did not say so).
          label: LoopOffIcon(),
          onPressed: marked ? player.clearPassage : null,
        ),
        const SizedBox(width: rowGap),
        Expanded(
          child: Builder(
            builder: (field) => LabeledField(
              key: PlayerPanel.speedFieldKey,
              label: l10n.playerSpeed,
              value: '$speed%',
              fitValue: true,
              // Slowed down or sped up: the value in the accent.
              accent: speed != 100,
              onTap: ready ? () => _chooseSpeed(field) : null,
            ),
          ),
        ),
      ],
    );
  }
}

/// The loop sign struck through, on the button that throws the passage away:
/// a line from the top left to the bottom right, as on the system's "off"
/// icons, in a gap that cuts the arrows, so that it stands out from them
/// (Luigi, 27 December 2026: a thin line on the arrows was not seen).
class LoopOffIcon extends StatelessWidget {
  const LoopOffIcon({super.key});

  static const size = 24.0;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(size),
    painter: _LoopOffPainter(IconTheme.of(context).color!),
  );
}

class _LoopOffPainter extends CustomPainter {
  _LoopOffPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const icon = Icons.repeat;
    // Drawn opaque and faded as a whole: a disabled button's ink is seen
    // through, and would show the arrows under the line.
    final ink = color.withValues(alpha: 1);
    final arrows = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: size.width,
          height: 1,
          color: ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final from = Offset(size.width * 0.1, size.height * 0.1);
    final to = Offset(size.width * 0.9, size.height * 0.9);
    canvas.saveLayer(
      Offset.zero & size,
      Paint()..color = Color.fromRGBO(0, 0, 0, color.a),
    );
    arrows.paint(canvas, Offset.zero);
    canvas
      ..drawLine(
        from,
        to,
        Paint()
          ..blendMode = BlendMode.clear
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round,
      )
      ..drawLine(
        from,
        to,
        Paint()
          ..color = ink
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      )
      ..restore();
    arrows.dispose();
  }

  @override
  bool shouldRepaint(_LoopOffPainter old) => old.color != color;
}

/// A circle with its [letter] in the colour behind the button it sits in, so
/// that the letter looks cut out of the circle: the button says which point
/// a touch sets, drawn like the handle that then appears on the ring.
class LetterBadge extends StatelessWidget {
  const LetterBadge(this.letter, {super.key});

  final String letter;

  @override
  Widget build(BuildContext context) {
    final ink =
        IconTheme.of(context).color ??
        DefaultTextStyle.of(context).style.color!;
    final size = MediaQuery.textScalerOf(context).scale(22);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _LetterBadgePainter(
          letter: letter,
          ink: ink,
          // Painted in the colour behind the button, not erased with a clear blend:
          // on Android (Impeller) a cleared glyph clears its whole box and
          // the letter became a square.
          hole: Theme.of(context).colorScheme.surface,
          style: Theme.of(context).textTheme.labelLarge,
        ),
      ),
    );
  }
}

class _LetterBadgePainter extends CustomPainter {
  _LetterBadgePainter({
    required this.letter,
    required this.ink,
    required this.hole,
    required this.style,
  });

  final String letter;
  final Color ink;
  final Color hole;
  final TextStyle? style;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final text = TextPainter(
      text: TextSpan(
        text: letter,
        style: (style ?? const TextStyle()).copyWith(
          color: hole,
          fontWeight: FontWeight.w700,
          fontSize: radius * 1.2,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.drawCircle(centre, radius, Paint()..color = ink);
    text.paint(canvas, centre - Offset(text.width, text.height) / 2);
    text.dispose();
  }

  @override
  bool shouldRepaint(_LetterBadgePainter old) =>
      old.letter != letter ||
      old.ink != ink ||
      old.hole != hole ||
      old.style != style;
}
