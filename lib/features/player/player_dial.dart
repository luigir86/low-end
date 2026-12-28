import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../../app/style.dart';
import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/dial.dart';
import '../../widgets/rows_to_fit.dart';
import '../../widgets/selected.dart';
import '../../widgets/touch_gate.dart';
import 'clock_text.dart';
import 'flag_drag.dart';
import 'flag_painter.dart';
import 'marquee.dart';
import 'player_controller.dart';
import 'player_pace.dart';
import 'recording_controller.dart';
import 'ring_wave.dart';
import 'ring_window.dart';
import 'time_scale.dart';
import 'track_peaks.dart';

/// The angle of a touch at [offset] on a dial of [size].
double touchAngle(Offset offset, Size size) {
  final d = offset - DialGeometry(size).center;
  return math.atan2(d.dx, -d.dy) % (2 * math.pi);
}

/// The full-track clock; tap the ring to seek or the hub to play and pause.
class PlayerDial extends StatefulWidget {
  const PlayerDial({
    super.key,
    required this.player,
    this.recordingTime,
    this.takeLevels,
    this.onStopRecording,
  });

  final PlayerController player;

  /// How long the take is so far, while recording: the ring then shows the
  /// take, not the track.
  final ValueListenable<Duration>? recordingTime;

  /// The loudness of the take so far, drawn as a wave that grows round the
  /// ring while recording (RF-PLY-20).
  final TrackPeaks? takeLevels;

  /// A touch in the middle while recording: stops, as Stop does. Null while
  /// the microphone opens and while the take is being kept.
  final VoidCallback? onStopRecording;

  /// Marks the middle of the dial, for tests.
  static const hubKey = Key('playerHub');

  /// How far the ring's slider moves the listening point for one step of a
  /// screen reader's increase or decrease.
  static const readerStep = Duration(seconds: 10);

  /// How far from the centre of a grip a finger may land and still take it
  /// (a 48 dp target).
  static const gripReach = 24.0;

  @override
  State<PlayerDial> createState() => _PlayerDialState();
}

class _PlayerDialState extends State<PlayerDial> {
  late final _pace = PaceTimer(
    _tick,
    () => paceOf(widget.player, _window.length, _edgeLength),
  );

  /// Whether the section is the one on the screen.
  var _seen = true;

  /// Where the track is, read as it moves while it plays.
  final _position = ValueNotifier<Duration>(Duration.zero);

  /// The same in whole seconds: the clock in the middle changes once a
  /// second only.
  final _seconds = ValueNotifier<int>(0);

  /// The size of the dial, for the gestures.
  var _size = Size.zero;

  /// The grip held on the ring, and how the finger goes round: the angle
  /// counted on past a whole turn, so that 12 o'clock is a wall, not a jump
  /// from the end to the start.
  LoopEdge? _held;
  var _moved = false;
  var _downAt = Offset.zero;
  var _lastAngle = 0.0;
  var _turn = 0.0;

  @override
  void initState() {
    super.initState();
    widget.player.addListener(_sync);
    _read();
  }

  @override
  void didUpdateWidget(PlayerDial oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.player == widget.player) return;
    oldWidget.player.removeListener(_sync);
    widget.player.addListener(_sync);
    _sync();
  }

  @override
  void dispose() {
    widget.player.removeListener(_sync);
    _pace.stop();
    _position.dispose();
    _seconds.dispose();
    super.dispose();
  }

  void _read() {
    final at = widget.player.position;
    _position.value = at;
    _seconds.value = at.inSeconds;
  }

  /// How long the ring is round its outer edge, in pixels.
  double get _edgeLength =>
      _size.isEmpty ? 0.0 : 2 * math.pi * PlayerDialGeometry(_size).ringOuter;

  /// While the track plays: the ring is drawn again only once the listening
  /// point has gone half a pixel round its edge (see [paceOf]).
  void _tick() {
    final at = widget.player.position;
    _seconds.value = at.inSeconds;
    if (movedHalfPixel(
      _position.value,
      at,
      length: _window.length,
      pixels: _edgeLength,
    )) {
      _position.value = at;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _seen = TickerMode.valuesOf(context).enabled;
    _sync();
  }

  /// It follows the track only while it plays and is seen, to save battery.
  void _sync() {
    _read();
    widget.player.isPlaying && _seen ? _pace.start() : _pace.stop();
  }

  RingWindow get _window {
    final recorded = widget.recordingTime;
    if (recorded != null) {
      return RingWindow.whole(recordingTurn(recorded.value));
    }
    final player = widget.player;
    return RingWindow.whole(
      player.status == PlayerStatus.ready ? player.duration : Duration.zero,
    );
  }

  void _seekBy(Duration by) {
    final player = widget.player;
    player.seek(player.position + by);
  }

  void _tap(Offset at) {
    final player = widget.player;
    if (player.status != PlayerStatus.ready || _size.isEmpty) return;
    final dial = PlayerDialGeometry(_size);
    final distance = (at - dial.center).distance;
    if (distance < dial.hub || distance > dial.radius) return;
    player.seek(_window.timeAt(touchAngle(at, _size)));
  }

  /// The centre of the grip of [edge] at [time] (see [gripCentre]).
  Offset _gripCentre(LoopEdge edge, Duration time) {
    final player = widget.player;
    return gripCentre(
      PlayerDialGeometry(_size),
      _window,
      edge,
      time: time,
      other: edge == LoopEdge.start ? player.loopEnd : player.loopStart,
    );
  }

  /// The grip under [at], within a 48 dp target; of two, the nearer.
  LoopEdge? _gripAt(Offset at) {
    final player = widget.player;
    if (player.status != PlayerStatus.ready || _size.isEmpty) return null;
    if (widget.recordingTime != null) return null;
    LoopEdge? best;
    var bestAway = double.infinity;
    for (final (edge, time) in [
      (LoopEdge.start, player.loopStart),
      (LoopEdge.end, player.loopEnd),
    ]) {
      if (time == null) continue;
      final away = (at - _gripCentre(edge, time)).distance;
      if (away <= PlayerDial.gripReach && away < bestAway) {
        best = edge;
        bestAway = away;
      }
    }
    return best;
  }

  void _gripDown(DragDownDetails details) {
    _held = _gripAt(details.localPosition);
    _moved = false;
    _downAt = details.localPosition;
    _lastAngle = touchAngle(details.localPosition, _size);
    final edge = _held;
    if (edge == null) return;
    final player = widget.player;
    final time = edge == LoopEdge.start ? player.loopStart! : player.loopEnd!;
    _turn = _window.angleOf(time);
  }

  void _gripMove(DragUpdateDetails details) {
    final edge = _held;
    if (edge == null) return;
    if (!_moved) {
      if ((details.localPosition - _downAt).distance < kTouchSlop) return;
      _moved = true;
      HapticFeedback.selectionClick();
    }
    final angle = touchAngle(details.localPosition, _size);
    var delta = angle - _lastAngle;
    if (delta > math.pi) delta -= 2 * math.pi;
    if (delta < -math.pi) delta += 2 * math.pi;
    _lastAngle = angle;
    _turn += delta;
    final fraction = (_turn / (2 * math.pi)).clamp(0.0, 1.0);
    // The player keeps the flags in order and a second apart.
    widget.player.moveEdge(edge, _window.timeAtFraction(fraction));
  }

  void _gripEnd() {
    final edge = _held;
    if (edge == null) return;
    if (!_moved) widget.player.focus(edge);
    _held = null;
    _moved = false;
  }

  /// The take being recorded as a time on its ring, for the line that
  /// shows where the recording is.
  _TakeTime? _takeTime;

  @override
  Widget build(BuildContext context) {
    final recorded = widget.recordingTime;
    if (recorded == null) return _dial(context);
    // While recording, the ring grows to the next round length when the
    // take reaches the end of the turn.
    // The dial again only when the take's ring grows to its next round
    // length, not at every second: the clock in the middle listens to the
    // time itself.
    return Selected<Duration>(
      listenable: recorded,
      select: () => recordingTurn(recorded.value),
      builder: _dial,
    );
  }

  /// A layer of the dial drawn by [painter]: drawn again only when it
  /// changes, and silent for screen readers (the ring's slider speaks).
  static Widget _layer(CustomPainter painter) => RepaintBoundary(
    child: ExcludeSemantics(child: CustomPaint(painter: painter)),
  );

  Widget _dial(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final player = widget.player;
    final recording = widget.recordingTime != null;
    final take = widget.takeLevels;
    if (take != _takeTime?.levels) {
      _takeTime = take == null ? null : _TakeTime(take);
    }
    final takeTime = _takeTime;
    final ready = player.status == PlayerStatus.ready;
    final duration = player.duration;
    final position = player.position;
    final decimal = l10n.localeName == 'en' ? '.' : ',';
    final window = _window;
    final peaks = player.peaks;
    final stretch = (player.loopStart, player.loopEnd);
    final loopOn = player.looping;
    // "1:12 of 6:03", for screen readers; kept within the track.
    String timeOf(Duration at) {
      final inside = at.isNegative
          ? Duration.zero
          : (at > duration ? duration : at);
      return l10n.playerTimeOf(
        clockText(inside, decimalSeparator: decimal),
        clockText(duration, decimalSeparator: decimal),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        _size = constraints.biggest;
        // The middle is the same as on the other tabs.
        const hubFraction = DialGeometry.hubFraction;
        return Stack(
          fit: StackFit.expand,
          children: [
            // The times round the ring, drawn again only when the track
            // changes.
            _layer(
              _RingPainter(
                window: window,
                tick: theme.colorScheme.onSurfaceVariant,
                label: theme.textTheme.bodySmall!.copyWith(
                  fontSize: LowEndType.small,
                  height: 1,
                  color: theme.colorScheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            // The ring: its two edges, and the wave filling in as the file
            // is read (RF-PLY-15), or the take while recording. A track with
            // no wave (too long for a web page) keeps only the edges.
            _layer(
              RingWave(
                peaks: recording
                    ? take
                    : ready
                    ? peaks
                    : null,
                window: window,
                color: recording
                    ? theme.colorScheme.error
                    : theme.colorScheme.secondary,
                passage: !recording && loopOn
                    ? (stretch.$1!, stretch.$2!)
                    : null,
                passageColor: LowEndColors.of(context).activeFill,
                edge: theme.colorScheme.outline,
              ),
            ),
            if (!recording && ready)
              _layer(
                _PassageArc(
                  window,
                  player.loopStart,
                  player.loopEnd,
                  _position,
                  loopOn
                      ? LowEndColors.of(context).activeFill
                      : player.hasLoop
                      ? theme.colorScheme.outline
                      : LowEndColors.of(context).pressFill,
                ),
              ),
            // The take as it is recorded, and where the recording is.
            if (takeTime != null) ...[
              _layer(
                _PlayheadPainter(
                  position: takeTime,
                  window: window,
                  color: theme.colorScheme.onSurface,
                  outline: theme.colorScheme.surface,
                ),
              ),
            ],
            if (!recording && ready)
              _layer(
                _PlayheadPainter(
                  position: _position,
                  window: window,
                  color: theme.colorScheme.onSurface,
                  outline: theme.colorScheme.surface,
                ),
              ),
            // A and B as grips on the ring, to drag round the whole track.
            if (!recording && ready)
              _layer(
                _GripPainter(
                  window: window,
                  start: player.loopStart,
                  end: player.loopEnd,
                  active: player.activeEdge,
                  colors: FlagColors.of(theme, looping: loopOn),
                ),
              ),
            // The ring, as a slider for screen readers; a touch on it moves
            // the listening point. The middle is a button above it.
            if (!recording)
              Semantics(
                container: true,
                slider: true,
                enabled: ready,
                label: l10n.playerTrack,
                // Read when the Player changes (a seek, play, pause), not
                // every second: the time must not be announced by itself
                // (RF-PLY-16).
                value: ready ? timeOf(position) : null,
                increasedValue: ready
                    ? timeOf(position + PlayerDial.readerStep)
                    : null,
                decreasedValue: ready
                    ? timeOf(position - PlayerDial.readerStep)
                    : null,
                onIncrease: ready ? () => _seekBy(PlayerDial.readerStep) : null,
                onDecrease: ready
                    ? () => _seekBy(-PlayerDial.readerStep)
                    : null,
                // The way to choose a passage without dragging (RF-PLY-16).
                customSemanticsActions: ready
                    ? {
                        CustomSemanticsAction(
                          label: l10n.playerMarkStart,
                        ): () =>
                            player.mark(LoopEdge.start),
                        CustomSemanticsAction(label: l10n.playerMarkEnd): () =>
                            player.mark(LoopEdge.end),
                      }
                    : null,
                // A grip is dragged at once; elsewhere this does not take
                // part, so that a swipe changes section and a touch seeks.
                child: RawGestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  gestures: {
                    FlagDrag: GestureRecognizerFactoryWithHandlers<FlagDrag>(
                      () => FlagDrag(flagAt: _gripAt),
                      (drag) => drag
                        ..onDown = _gripDown
                        ..onUpdate = _gripMove
                        ..onEnd = ((_) => _gripEnd())
                        ..onCancel = _gripEnd,
                    ),
                  },
                  child: GestureDetector(
                    key: const Key('playerRing'),
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTapUp: ready
                        ? (details) => _tap(details.localPosition)
                        : null,
                  ),
                ),
              ),
            Center(
              child: FractionallySizedBox(
                widthFactor: hubFraction,
                heightFactor: hubFraction,
                // Keep the corners of the hub square available for seeking.
                // On a small dial the middle reaches the grips of A and B: a
                // touch on a grip is for the grip.
                child: TouchGate(
                  takes: (at) =>
                      _gripAt(
                        at +
                            _size.center(Offset.zero) -
                            Offset(_size.width, _size.height) *
                                (hubFraction / 2),
                      ) ==
                      null,
                  child: ClipOval(
                    child: recording
                        ? _RecordingHub(
                            time: widget.recordingTime!,
                            decimal: decimal,
                            onStop: widget.onStopRecording,
                          )
                        : _Hub(
                            player: widget.player,
                            seconds: _seconds,
                            decimal: decimal,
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

/// How wide the title and the artist are, of the middle's diameter
/// (RF-PLY-19): narrow enough for the top line, which has the shortest
/// chord of the round middle, not to be shrunk.
const _marqueeFraction = 0.62;

/// The middle of the dial: the button that plays and pauses, or asks for a
/// track.
class _Hub extends StatelessWidget {
  const _Hub({
    required this.player,
    required this.seconds,
    required this.decimal,
  });

  final PlayerController player;
  final ValueListenable<int> seconds;
  final String decimal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final status = player.status;
    final label = switch (status) {
      PlayerStatus.empty => l10n.playerChoose,
      _ => player.isPlaying ? l10n.playerPause : l10n.playerPlay,
    };
    Widget content(double diameter) => switch (status) {
      PlayerStatus.empty => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The folder and what a touch does, as the other dials say
          // "Tap to start" (Luigi, 27 December 2026: the folder alone did
          // not say what to do).
          Icon(
            Icons.folder_open,
            size: 32,
            color: LowEndColors.of(context).pressFill,
          ),
          Text(
            l10n.playerOpenHint,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      PlayerStatus.opening => const SizedBox.square(
        dimension: 32,
        child: CircularProgressIndicator(strokeWidth: 3),
      ),
      PlayerStatus.ready => RowsToFit(
        children: [
          // The title and the artist each on its own line, so that each
          // goes by slowly enough to be read (Luigi, 28 December 2026: on
          // one line a long one raced past).
          if (player.hasTags)
            for (final text in [player.title, player.artist])
              if (text != null)
                SizedBox(
                  width: diameter * _marqueeFraction,
                  child: Marquee(
                    text: text,
                    style: small,
                    playing: player.isPlaying,
                  ),
                ),
          // Paused: what touching does, as the other dials say it.
          ..._clockLines(
            context,
            clock: ValueListenableBuilder<int>(
              valueListenable: seconds,
              builder: (context, s, _) => _Clock(
                clockText(Duration(seconds: s), decimalSeparator: decimal),
              ),
            ),
            total: '/ ${clockText(player.duration, decimalSeparator: decimal)}',
            hint: !player.isPlaying,
          ),
        ],
      ),
    };
    // Tapping before the track is ready is ignored: the chooser is for an
    // empty Player only.
    final onTap = status == PlayerStatus.opening
        ? null
        : () {
            HapticFeedback.lightImpact();
            if (status == PlayerStatus.empty) {
              // First thing asked: a web page opens its chooser only
              // inside the touch.
              player.pick();
            } else {
              player.toggle();
            }
          };
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: label,
      // The ink's own is left out with the rest of the middle.
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: PlayerDial.hubKey,
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: _HubBox(rows: status == PlayerStatus.ready, child: content),
        ),
      ),
    );
  }
}

/// The lines under the title in the middle: the [clock], how long it can be,
/// and what a touch does. The hint's line is kept when it is hidden, so that
/// the clock sits in the same place playing, paused and recording.
List<Widget> _clockLines(
  BuildContext context, {
  required Widget clock,
  required String total,
  required bool hint,
}) {
  final theme = Theme.of(context);
  final muted = theme.colorScheme.onSurfaceVariant;
  return [
    // Changes every second: painted alone, not the dial round it.
    RepaintBoundary(child: clock),
    Text(total, style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
    Visibility(
      visible: hint,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: Text(
        AppLocalizations.of(context).playerHint,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(color: muted),
      ),
    ),
  ];
}

/// The clock in the middle: bold, in figures of one width so that they do
/// not jump.
class _Clock extends StatelessWidget {
  const _Clock(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.displaySmall?.copyWith(
        fontWeight: FontWeight.bold,
        color: theme.colorScheme.onSurface,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// The middle while recording: the take's clock where the Player's stands,
/// over the longest take, so that it does not jump when the take is done.
class _RecordingHub extends StatelessWidget {
  const _RecordingHub({
    required this.time,
    required this.decimal,
    required this.onStop,
  });

  final ValueListenable<Duration> time;
  final String decimal;

  /// The middle starts and stops the sound on every dial: here it stops the
  /// recording, and the take is kept.
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    enabled: onStop != null,
    label: AppLocalizations.of(context).takeStop,
    onTap: onStop,
    excludeSemantics: true,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        key: PlayerDial.hubKey,
        customBorder: const CircleBorder(),
        onTap: switch (onStop) {
          null => null,
          final stop => () {
            HapticFeedback.lightImpact();
            stop();
          },
        },
        child: _HubBox(
          rows: true,
          child: (_) => RowsToFit(
            children: _clockLines(
              context,
              clock: ValueListenableBuilder<Duration>(
                valueListenable: time,
                builder: (context, time, _) =>
                    _Clock(clockText(time, decimalSeparator: decimal)),
              ),
              total:
                  '/ ${clockText(RecordingController.longest, decimalSeparator: decimal)}',
              hint: false,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Where the middle's content sits: clear of the ring and of the A and B
/// grips on it, shrunk to fit. [child] gets the middle's diameter; one made
/// of [rows] shrinks by itself, to the round room.
class _HubBox extends StatelessWidget {
  const _HubBox({required this.child, this.rows = false});

  final bool rows;

  final Widget Function(double diameter) child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Center(
      child: FractionallySizedBox(
        widthFactor: rows ? 0.9 : 0.8,
        heightFactor: rows ? 0.9 : 0.8,
        child: Center(
          child: rows
              ? child(box.biggest.shortestSide)
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: child(box.biggest.shortestSide),
                ),
        ),
      ),
    ),
  );
}

/// The times of the track round the ring, once a track is open: a tick at
/// round times outside the ring, clear of the wave, with the time on the
/// longer ones (RF-PLY-03).
class _RingPainter extends CustomPainter {
  _RingPainter({required this.window, required this.tick, required this.label});

  final RingWindow window;
  final Color tick;
  final TextStyle label;

  /// The lengths of the ticks, from the ring outwards, and the room between
  /// a long tick and its time.
  static const _long = 7.0;
  static const _short = 4.0;
  static const _room = 3.0;

  /// How many marks go round an empty Player: eight long ones, as many as
  /// the times of a track at most, with five short ones between each two.
  static const _emptyMarks = 48;

  @override
  void paint(Canvas canvas, Size size) {
    final dial = PlayerDialGeometry(size);
    final length = window.length;
    final from = dial.ringOuter + DialGeometry.edgeWidth;
    void mark(double a, double long, double width) {
      final dir = Offset(math.sin(a), -math.cos(a));
      canvas.drawLine(
        dial.center + dir * from,
        dial.center + dir * (from + long),
        Paint()
          ..color = tick
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    void line(Duration at, double long, double width) =>
        mark(window.angleOf(window.from + at), long, width);
    if (length <= Duration.zero) {
      // No track: the marks of a clock, with no times, since none is known
      // yet; a track then only adds its times (Luigi, 28 December 2026).
      for (var k = 0; k < _emptyMarks; k++) {
        final long = k % (_emptyMarks ~/ 8) == 0;
        mark(
          k / _emptyMarks * 2 * math.pi,
          long ? _long : _short,
          long ? 2 : 1.2,
        );
      }
      return;
    }
    final scale = TimeScale.of(length);
    for (final at in scale.ticks(length)) {
      line(at, _short, 1.2);
    }
    for (final at in scale.labels(length)) {
      line(at, _long, 2);
      if (!dial.labelled) continue;
      final text = TextPainter(
        text: TextSpan(text: clockText(window.from + at), style: label),
        textDirection: TextDirection.ltr,
      )..layout();
      final centre = labelCentre(
        dial.center,
        from + _long + _room,
        window.angleOf(window.from + at),
        text.size,
      );
      text.paint(canvas, centre - Offset(text.width, text.height) / 2);
      text.dispose();
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.window != window || old.tick != tick || old.label != label;
}

/// The selected passage stays visible even for a track without peaks.
class _PassageArc extends CustomPainter {
  // It follows the playhead only while the passage has a start and no end
  // yet: once both are set the arc stands still.
  _PassageArc(this.window, this.start, this.end, this.position, this.color)
    : super(repaint: start != null && end == null ? position : null);
  final RingWindow window;
  final Duration? start;
  final Duration? end;
  final ValueListenable<Duration> position;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final a = start;
    if (a == null || window.length <= Duration.zero) return;
    final dial = PlayerDialGeometry(size);
    final from = window.angleOf(a);
    final sweep = math.max(0.0, window.angleOf(end ?? position.value) - from);
    final radius = dial.ringOuter - 3;
    final pen = Paint()
      ..color = color
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke;
    canvas.drawArc(
      Rect.fromCircle(center: dial.center, radius: radius),
      from - math.pi / 2,
      sweep,
      false,
      pen,
    );
    for (final angle in [from, if (end != null) from + sweep]) {
      final dir = Offset(math.sin(angle), -math.cos(angle));
      canvas.drawLine(
        dial.center + dir * (radius - 6),
        dial.center + dir * (radius + 2),
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(_PassageArc old) =>
      old.start != start ||
      old.end != end ||
      old.window != window ||
      old.color != color ||
      old.position != position;
}

/// The round lengths the ring takes while recording: a turn is the first
/// of them longer than the take.
const recordingTurns = [
  Duration(minutes: 1),
  Duration(minutes: 2),
  Duration(minutes: 5),
  Duration(minutes: 10),
  Duration(minutes: 15),
  Duration(minutes: 20),
  Duration(minutes: 30),
  Duration(minutes: 45),
  Duration(minutes: 60),
];

/// How long a whole turn of the ring is for a take [recorded] long so far.
Duration recordingTurn(Duration recorded) {
  for (final turn in recordingTurns) {
    if (recorded < turn) return turn;
  }
  const half = Duration(minutes: 30);
  return half * (recorded.inMicroseconds ~/ half.inMicroseconds + 1);
}

/// The end of the take being recorded, as a time: grows as [levels] does.
class _TakeTime implements ValueListenable<Duration> {
  _TakeTime(this.levels);

  final TrackPeaks levels;

  @override
  Duration get value => TrackPeaks.frame * levels.length;

  @override
  void addListener(VoidCallback listener) => levels.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => levels.removeListener(listener);
}

/// The playhead: a line across the whole ring where the track is heard, like
/// the line of an audio editor, a thin light stroke over a wider dark one so
/// that it shows on the wave as on the bare ring.
class _PlayheadPainter extends CustomPainter {
  _PlayheadPainter({
    required this.position,
    required this.window,
    required this.color,
    required this.outline,
  }) : super(repaint: position);

  final ValueListenable<Duration> position;
  final RingWindow window;
  final Color color;
  final Color outline;

  /// How far the line sticks out past the ring's outer edge, and its two
  /// widths, see [DialGeometry.ringWidth]. Inside, its round end stops on
  /// the ring's inner edge: the middle stays as wide as on the other dials.
  static const _overhang = 0.06;
  static const _inner = 3.0;
  static const _outer = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    final dial = PlayerDialGeometry(size);
    final angle = window.angleOf(position.value);
    final dir = Offset(math.sin(angle), -math.cos(angle));
    final from = dial.center + dir * (dial.ringInner + _outer / 2);
    final to =
        dial.center + dir * (dial.ringOuter + dial.ringWidth * _overhang);
    canvas.drawLine(
      from,
      to,
      Paint()
        ..color = outline
        ..strokeWidth = _outer
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      from,
      to,
      Paint()
        ..color = color
        ..strokeWidth = _inner
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_PlayheadPainter old) =>
      old.window != window ||
      old.color != color ||
      old.outline != outline ||
      old.position != position;
}

/// The radius of a grip on a ring of [dial].
double gripRadius(DialGeometry dial) =>
    (dial.ringWidth * 0.32).clamp(10.0, 13.0);

/// Where the grip of a flag at [time] sits on the ring: inside the ring's
/// outer edge, so that the whole grip can be touched. When A and B are so
/// close that their grips would cover each other (a short passage), A
/// steps in to the ring's inner edge and B out, so that both can be seen
/// and taken (the finger takes the nearer).
Offset gripCentre(
  DialGeometry dial,
  RingWindow window,
  LoopEdge edge, {
  required Duration time,
  Duration? other,
}) {
  final r = gripRadius(dial);
  final angle = window.angleOf(time);
  final dir = Offset(math.sin(angle), -math.cos(angle));
  final edgeward = dial.ringOuter - r;
  if (other == null) return dial.center + dir * edgeward;
  final there = window.angleOf(other);
  final apart =
      (dir - Offset(math.sin(there), -math.cos(there))).distance * edgeward;
  if (apart >= 2 * r + 4) return dial.center + dir * edgeward;
  // A on the ring's inner edge, B a grip and a gap further out, past the
  // ring's outer edge if the ring is too thin for both.
  final inner = math.min(edgeward, dial.ringInner + r);
  final outer = math.max(edgeward, inner + 2 * r + 4);
  return dial.center + dir * (edge == LoopEdge.start ? inner : outer);
}

/// A and B on the ring: a round grip with the letter, solid for the flag the
/// strip's arrows move, hollow for the other, as on the strip (RF-PLY-08).
class _GripPainter extends CustomPainter {
  _GripPainter({
    required this.window,
    required this.start,
    required this.end,
    required this.active,
    required this.colors,
  });

  final RingWindow window;
  final Duration? start;
  final Duration? end;
  final LoopEdge active;
  final FlagColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (window.length <= Duration.zero) return;
    final dial = PlayerDialGeometry(size);
    final r = gripRadius(dial);
    for (final (edge, time, letter) in [
      (LoopEdge.start, start, 'A'),
      (LoopEdge.end, end, 'B'),
    ]) {
      if (time == null) continue;
      final centre = gripCentre(
        dial,
        window,
        edge,
        time: time,
        other: edge == LoopEdge.start ? end : start,
      );
      final solid = edge == active || end == null;
      canvas.drawCircle(centre, r + 2, Paint()..color = colors.surface);
      canvas.drawCircle(
        centre,
        r,
        solid
            ? (Paint()..color = colors.primary)
            : (Paint()..color = colors.surface),
      );
      canvas.drawCircle(
        centre,
        r,
        Paint()
          ..color = colors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      final text = TextPainter(
        text: TextSpan(
          text: letter,
          style: (colors.style ?? const TextStyle()).copyWith(
            color: solid ? colors.onPrimary : colors.primary,
            fontWeight: FontWeight.w700,
            fontSize: r * 1.2,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, centre - Offset(text.width, text.height) / 2);
      text.dispose();
    }
  }

  @override
  bool shouldRepaint(_GripPainter old) =>
      old.window != window ||
      old.start != start ||
      old.end != end ||
      old.active != active ||
      old.colors != colors;
}
