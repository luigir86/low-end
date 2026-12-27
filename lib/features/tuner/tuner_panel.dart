import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../../app/app_navigation.dart';
import '../../app/decimal.dart';
import '../../app/settings.dart';
import '../../app/style.dart';
import '../../app/theme.dart';
import '../../audio/audio_scope.dart';
import '../../audio/mic_input.dart';
import '../../audio/pitch.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/choice_menu.dart';
import '../../widgets/dial.dart';
import '../../widgets/reference_pitch_row.dart';
import '../../widgets/row_controls.dart';
import '../../widgets/scale_look.dart';
import 'calm_reading.dart';
import 'reference_tone.dart';
import 'tuner_controller.dart';
import 'tuner_reading.dart';
import 'tuner_tuning.dart';

/// The tuner: listens to the microphone, names the note it hears (any
/// note, or the nearest string of the instrument chosen) and shows how far
/// off it is on a round strobe, like the Peterson tuners, with the note in
/// the middle.
class TunerPanel extends StatefulWidget {
  const TunerPanel({super.key});

  /// The button beside the short line about the microphone: it opens the
  /// whole reason, and on Android the way to the app's settings.
  static const micWhyKey = Key('micWhy');

  @override
  State<TunerPanel> createState() => _TunerPanelState();
}

class _TunerPanelState extends State<TunerPanel> {
  TunerController? _followed;
  TunerController get _tuner => _followed!;
  late AppSettings _settings;
  late ReferenceTone _tone;
  late AppNavigation _navigation;
  late final AppLifecycleListener _lifecycle;

  /// The words and colours of the dial (see [CalmReading]).
  final _calm = CalmReading();

  /// The latest reading, as fast as the microphone gives them.
  TunerReading? get _reading {
    final hz = _tuner.frequency;
    return hz == null
        ? null
        : TunerReading.of(
            hz,
            a4: _settings.a4,
            tolerance: _settings.inTuneCents,
            tuning: _settings.tuning,
          );
  }

  void _follow() => _calm.add(_reading);

  @override
  void initState() {
    super.initState();
    // Stop listening when the app goes to the background, and listen again
    // when it comes back with the tuner on screen, unless the player paused
    // it. The callbacks use the controllers saved below: the context must
    // not be looked up from outside a build.
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _tuner.stop();
        // The tuning fork is for tuning in the app, not for the background.
        _tone.stop();
      },
      onShow: () {
        if (_navigation.tunerVisible) _tuner.resume();
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AudioScope.of(context);
    if (_followed != scope.tuner) {
      _followed?.removeListener(_follow);
      _followed = scope.tuner..addListener(_follow);
      _settings = scope.settings..addListener(_follow);
    }
    _tone = scope.referenceTone;
    _navigation = scope.navigation;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _tuner.removeListener(_follow);
    _settings.removeListener(_follow);
    _calm.dispose();
    _tuner.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = AudioScope.of(context).settings;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scope = AudioScope.of(context);
    // The microphone gives a reading many times a second: only the dial and
    // the scale above it follow it; the rows under the dial are built again
    // only when the settings change.
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final names = settings.noteNames(Localizations.localeOf(context));
        // A transposing instrument reads its own notes; the strings of the
        // instruments in the menu sound as written.
        final transposition = settings.tuning.isChromatic
            ? settings.transposition
            : Transposition.c;
        return DialLayout(
          dial: ListenableBuilder(
            listenable: Listenable.merge([
              _tuner,
              _calm,
              scope.harmony,
              scope.metronome,
              scope.player,
            ]),
            builder: (context, _) => _StrobeDisc(
              reading: _reading,
              calm: _calm,
              held: _tuner.held,
              listening: _tuner.isListening,
              soundPlaying:
                  scope.harmony.isPlaying ||
                  scope.metronome.isPlaying ||
                  scope.player.isPlaying,
              names: names,
              numbering: settings.octaveNumbering,
              transposition: transposition,
              onToggle: _tuner.toggle,
            ),
          ),
          // The cents scale sits in the first row, next to the strobe, which the
          // other tabs leave empty. Announced by screen readers, e.g. when the
          // microphone is denied, a message takes its place. Paused, the
          // middle of the dial already says Listen: the scale stays, empty,
          // and only screen readers hear that the tuner paused.
          // Moves at every reading: a layer of its own, so that the rows
          // under it are not painted again.
          header: RepaintBoundary(
            child: ListenableBuilder(
              listenable: Listenable.merge([_tuner, _calm]),
              builder: (context, _) {
                final message = _statusMessage(l10n);
                if (message == null || _tuner.status == TunerStatus.idle) {
                  return Semantics(
                    liveRegion: message != null,
                    label: message,
                    child: _CentsBar(
                      reading: _reading,
                      calm: _calm,
                      held: _tuner.held,
                      listening: _tuner.isListening,
                    ),
                  );
                }
                // One short line, so that the rows under it never move: the
                // whole reason, and the way out, open from the button beside
                // it. Screen readers hear the whole reason at once.
                final denied = _tuner.status == TunerStatus.permissionDenied;
                return Semantics(
                  liveRegion: true,
                  label: message,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: ExcludeSemantics(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              denied
                                  ? l10n.micDeniedShort
                                  : l10n.micFailedShort,
                              maxLines: 1,
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        key: TunerPanel.micWhyKey,
                        tooltip: l10n.micWhy,
                        icon: const Icon(Icons.help_outline),
                        onPressed: () => _explainMic(context, message, denied),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          // Chromatic or an instrument, in the place of the harmony's
          // Chord / Progression.
          upper: _InstrumentField(settings: settings),
          // Listening starts and stops from the middle of the dial, like the
          // other two tabs; the last row is the reference A, in the same
          // pieces as the rows of the metronome and the harmony.
          // The tuning fork ends the row, beside the pitch it plays.
          lower: ReferencePitchRow(tone: _tone),
        );
      },
    );
  }

  String? _statusMessage(AppLocalizations l10n) => switch (_tuner.status) {
    TunerStatus.idle => l10n.tunerIdleHint,
    TunerStatus.permissionDenied =>
      kIsWeb ? l10n.micPermissionDeniedWeb : l10n.micPermissionDenied,
    TunerStatus.failed => l10n.micUnavailable,
    TunerStatus.starting || TunerStatus.listening => null,
  };
}

String _tuningName(AppLocalizations l10n, TunerTuning tuning) =>
    switch (tuning) {
      TunerTuning.chromatic => l10n.tuningChromatic,
      TunerTuning.guitar => l10n.tuningGuitar,
      TunerTuning.violin => l10n.tuningViolin,
      TunerTuning.viola => l10n.tuningViola,
      TunerTuning.cello => l10n.tuningCello,
      TunerTuning.ukulele => l10n.tuningUkulele,
      TunerTuning.bass => l10n.tuningBass,
    };

/// What the tuner listens for, in the first row under the dial: one field,
/// like the harmony's chord menu, that always names what is being tuned.
/// Chromatic comes first, as the note alone does in the chord menu; then the
/// instruments with their open strings. With strings, the tuner names the
/// nearest open string, its number, and says how far off it is. The last
/// instrument stays remembered while the tuner is chromatic.
class _InstrumentField extends StatelessWidget {
  const _InstrumentField({required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final names = settings.noteNames(Localizations.localeOf(context));
    String strings(TunerTuning t) => t.strings
        .map((n) => n.label(names, numbering: settings.octaveNumbering))
        .join(' ');
    // A transposing instrument says its key: "Chromatic · B♭".
    final chromaticName = settings.transposition == Transposition.c
        ? l10n.tuningChromatic
        : '${l10n.tuningChromatic} · '
              '${Note(settings.transposition.key, 4).name(names)}';
    return Builder(
      builder: (field) => LabeledField(
        key: const Key('instrumentMenu'),
        label: l10n.tuningInstrument,
        value: settings.tunerChromatic
            ? chromaticName
            : _tuningName(l10n, settings.tunerInstrument),
        onTap: () async {
          final picked = await showChoiceMenu<TunerTuning>(
            anchor: field,
            selected: settings.tuning,
            choices: [
              Choice(
                value: TunerTuning.chromatic,
                title: chromaticName,
                subtitle: l10n.tuningChromaticHint,
              ),
              for (final t in TunerTuning.instruments)
                Choice(
                  value: t,
                  title: _tuningName(l10n, t),
                  subtitle: strings(t),
                ),
            ],
          );
          if (picked == null) return;
          if (picked.isChromatic) {
            settings.setTunerChromatic(true);
          } else {
            settings.setTunerInstrument(picked);
            settings.setTunerChromatic(false);
          }
        },
      ),
    );
  }
}

/// The shape that goes with the verdict's colour: a tick in tune, an arrow
/// up or down when close, two arrows when far off (the same limits as
/// [_verdictColor]), so that close and far differ by more than their colour.
///
/// [inTune] is the verdict where it is already given (see [CalmReading]).
IconData verdictIcon(num cents, double tolerance, {bool? inTune}) {
  final off = cents.abs();
  if (inTune ?? off <= tolerance) return Icons.check_circle;
  final far = off > math.max(15, tolerance);
  if (cents < 0) {
    return far ? Icons.keyboard_double_arrow_down : Icons.arrow_downward;
  }
  return far ? Icons.keyboard_double_arrow_up : Icons.arrow_upward;
}

/// Green when in tune, yellow when close, red when far off: the shades live
/// in lib/app/theme.dart and keep at least 3:1 contrast (WCAG 1.4.3, 1.4.11).
Color _verdictColor(ThemeData theme, CalmReading calm) {
  final colors = theme.extension<LowEndColors>()!;
  final r = calm.shown;
  if (r == null || calm.inTune) return colors.inTune;
  return r.wholeCents.abs() <= math.max(15, r.tolerance)
      ? colors.close
      : colors.off;
}

/// The round strobe, with the note and the verdict in its middle.
///
/// Two rings of segments turn anticlockwise when the note is flat and
/// clockwise when it is sharp, faster the further off it is, and stand still
/// when it is spot on. The inner ring turns twice as fast, so it shows even
/// a cent or two. In tune, two sage rails light round the ring: the strobe
/// has "caught" the note (they do not move, so they stay with animations
/// off). With animations turned off in the phone settings the rings stand
/// still, and the cents scale under the dial says how far off the note is.
class _StrobeDisc extends StatefulWidget {
  const _StrobeDisc({
    required this.reading,
    required this.calm,
    required this.held,
    required this.listening,
    required this.soundPlaying,
    required this.names,
    required this.numbering,
    required this.transposition,
    required this.onToggle,
  });

  /// What turns the strobe: every reading.
  final TunerReading? reading;

  /// What the words and the colours say.
  final CalmReading calm;

  /// The note is only kept on screen while the string dies away.
  final bool held;

  final bool listening;

  /// The metronome or the harmony plays: listening will pause it.
  final bool soundPlaying;
  final NoteNames names;
  final OctaveNumbering numbering;

  /// The key the notes are named in (see [AppSettings.transposition]).
  final Transposition transposition;

  /// Touching the middle pauses or resumes listening.
  final VoidCallback onToggle;

  @override
  State<_StrobeDisc> createState() => _StrobeDiscState();
}

class _StrobeDiscState extends State<_StrobeDisc>
    with SingleTickerProviderStateMixin {
  /// Segments per second for each cent off, on the outer ring: two cents
  /// off already turn clearly (9 December 2026, more than twice the 0.5 of
  /// before, which looked still near the note).
  static const _speed = 1.2;

  /// Fastest turn, in segments per second: beyond this the eye loses track.
  static const _maxSpeed = 8.0;

  late final Ticker _ticker = createTicker(_tick);
  final _phase = ValueNotifier<double>(0);
  var _last = Duration.zero;

  bool get _animate => !MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_StrobeDisc oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  /// Turns only while a note is heard, to save battery.
  void _sync() {
    final turning =
        widget.listening && widget.reading != null && !widget.held && _animate;
    if (turning && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!turning && _ticker.isActive) {
      _ticker.stop();
    }
    // At rest the two bands line up, as they were before the first note,
    // rather than stand where the last one left them.
    if (!turning && _phase.value != 0) _phase.value = 0;
  }

  void _tick(Duration elapsed) {
    final seconds = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    // A note that is only held stands still: it is not being heard.
    final cents = widget.held ? 0.0 : (widget.reading?.cents ?? 0);
    final speed = (cents * _speed).clamp(-_maxSpeed, _maxSpeed);
    _phase.value = (_phase.value + speed * seconds) % 1024;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = widget.reading;
    // The same verdict as the symbol and cents scale, on both bands.
    // A held note is no longer heard: it must not look actively in tune.
    final idle = !widget.listening || r == null || widget.held;
    final colors = LowEndColors.of(context);
    final segments = idle
        ? colors.strobeIdle
        : _verdictColor(theme, widget.calm);
    return Stack(
      fit: StackFit.expand,
      children: [
        // Moves on every frame: repaint only this part of the screen.
        RepaintBoundary(
          child: ExcludeSemantics(
            child: TweenAnimationBuilder<Color?>(
              tween: ColorTween(begin: segments, end: segments),
              duration: _animate ? Durations.short4 : Duration.zero,
              curve: Easing.standard,
              builder: (context, color, _) => CustomPaint(
                key: const Key('tunerStrobe'),
                painter: _DiscPainter(
                  phase: _phase,
                  segments: color!,
                  locked: !idle && widget.calm.inTune ? colors.inTune : null,
                  scale: theme.colorScheme.outline,
                  edge: theme.colorScheme.outline,
                ),
              ),
            ),
          ),
        ),
        // The hub is the button that starts and stops listening, as on the
        // other two dials, with the note in its middle.
        Center(
          child: FractionallySizedBox(
            widthFactor: DialGeometry.hubFraction,
            heightFactor: DialGeometry.hubFraction,
            child: _listenButton(context),
          ),
        ),
      ],
    );
  }

  /// The hub: listening starts and stops here, and the note heard shows in
  /// its middle.
  Widget _listenButton(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: widget.listening
        ? AppLocalizations.of(context).stopListening
        : AppLocalizations.of(context).startListening,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        key: const Key('tunerHub'),
        customBorder: const CircleBorder(),
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onToggle();
        },
        child: LayoutBuilder(
          builder: (context, hub) {
            final size = hub.maxWidth * 0.5 / DialGeometry.hubFraction;
            return Center(
              child: SizedBox(
                width: size,
                height: size,
                // Changes at every reading: painted alone.
                child: RepaintBoundary(
                  child: _NoteDisplay(
                    calm: widget.calm,
                    held: widget.held,
                    listening: widget.listening,
                    soundPlaying: widget.soundPlaying,
                    names: widget.names,
                    numbering: widget.numbering,
                    transposition: widget.transposition,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

/// The outlines of the two bands of the strobe at rest, built once for a
/// size: twenty rounded blocks each, the costly part of a frame. A frame
/// fills and edges them in the colours of the moment (they fade from one
/// verdict to the next), so the colour is not part of what is kept.
class _Bands {
  _Bands._(this.radius, this.outer, this.inner);

  final double radius;
  final Path outer;
  final Path inner;

  /// As wide as the gaps between them.
  static const _blockShare = 0.5;

  static _Bands? _last;

  static int _builds = 0;

  static _Bands of(DialGeometry dial) {
    if (_last case final last? when last.radius == dial.radius) return last;
    _builds++;
    const step = 2 * math.pi / _DiscPainter._count;
    final split = dial.ringInner + dial.ringWidth / 2;
    final bandGap = dial.ringWidth * 0.06;
    Path band(double inner, double outer) {
      final path = Path();
      for (var i = 0; i < _DiscPainter._count; i++) {
        path.addPath(
          dial.roundedSegment(
            // The first one centred under the triangle at the top.
            (i - _blockShare / 2) * step - math.pi / 2,
            step * _blockShare,
            inner,
            outer,
            // The softness of the Harmony circle, on a small block.
            corner: 5,
          ),
          Offset.zero,
        );
      }
      return path;
    }

    return _last = _Bands._(
      dial.radius,
      band(split + bandGap / 2, dial.ringOuter),
      band(dial.ringInner, split - bandGap / 2),
    );
  }
}

class _DiscPainter extends CustomPainter {
  _DiscPainter({
    required this.phase,
    required this.segments,
    required this.scale,
    required this.edge,
    this.locked,
  }) : super(repaint: phase);

  /// In tune: the colour of the two rails lit round the ring.
  final Color? locked;

  final ValueNotifier<double> phase;
  final Color segments;
  final Color scale;
  final Color edge;

  /// Fewer and wider than the 32 thin ones of before (9 December 2026): the
  /// turning reads from further away.
  static const _count = 20;

  /// How far the rails sit from the ring, and how thick they are.
  static const _railGap = 3.0;
  static const _railWidth = 4.0;

  /// The reference triangle at 12 o'clock.
  static const _pointerWidth = 14.0;
  static const _pointerHeight = 10.0;

  @override
  void paint(Canvas canvas, Size size) {
    final dial = DialGeometry(size);
    // Two bands of segments fill the ring, the inner one turning twice as
    // fast: the same ring the harmony and the metronome use. Each band is
    // drawn once and kept (its 20 rounded blocks are the costly part, 60
    // times a second while a note is heard); a frame only turns it.
    const step = 2 * math.pi / _count;
    final bands = _Bands.of(dial);
    final rim = Paint()
      ..color = edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = DialGeometry.edgeWidth
      ..strokeJoin = StrokeJoin.round;
    for (var band = 0; band < 2; band++) {
      final turn = phase.value * (band + 1) * step;
      final path = band == 0 ? bands.outer : bands.inner;
      canvas
        ..save()
        ..translate(dial.center.dx, dial.center.dy)
        ..rotate(turn)
        ..translate(-dial.center.dx, -dial.center.dy)
        ..drawPath(path, Paint()..color = segments)
        ..drawPath(path, rim)
        ..restore();
    }

    if (locked case final rail?) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _railWidth
        ..color = rail;
      canvas
        ..drawCircle(dial.center, dial.ringOuter + _railGap, paint)
        ..drawCircle(dial.center, dial.ringInner - _railGap, paint);
    }
    // A fixed reference at 12 o'clock, a small triangle outside the ring
    // pointing at it, past the rail of the in-tune lock: the segments stand
    // still against it when in tune. Outside, so that no block is cut by it
    // (26 December 2026; it was a line across both bands).
    final top = dial.center.dx;
    final tip = dial.center.dy - dial.ringOuter - _railGap - _railWidth - 2;
    final pointer = Path()
      ..moveTo(top, tip)
      ..lineTo(top - _pointerWidth / 2, tip - _pointerHeight)
      ..lineTo(top + _pointerWidth / 2, tip - _pointerHeight)
      ..close();
    canvas.drawPath(pointer, Paint()..color = scale);
  }

  @override
  bool shouldRepaint(_DiscPainter old) =>
      old.segments != segments ||
      old.scale != scale ||
      old.edge != edge ||
      old.locked != locked;
}

class _NoteDisplay extends StatelessWidget {
  const _NoteDisplay({
    required this.calm,
    required this.held,
    required this.listening,
    required this.soundPlaying,
    required this.names,
    required this.numbering,
    required this.transposition,
  });

  final CalmReading calm;
  final bool held;
  final bool listening;
  final bool soundPlaying;
  final NoteNames names;
  final OctaveNumbering numbering;
  final Transposition transposition;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final r = calm.shown;
    // Fixed sizes, the same as on the other two dials; large text on the
    // phone shrinks the whole block to fit rather than overflow.
    Widget fit(List<Widget> children) => Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
    if (!listening) {
      // Paused: what touching the middle does, in the words and sizes of the
      // metronome's "Allegro" and "Tap to start".
      final children = [
        Icon(Icons.mic, size: 32, color: LowEndColors.of(context).pressFill),
        Text(l10n.startListening, style: muted, textAlign: TextAlign.center),
        // Something sounds: touching will pause it, and the player is told
        // before, not after. It wraps on two lines inside the hub rather
        // than shrinking the whole block to one long line.
        if (soundPlaying)
          _BalancedText(
            l10n.tunerWillPause,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ];
      return Center(
        child: LayoutBuilder(
          builder: (context, box) {
            if (!box.maxWidth.isFinite) return fit(children);
            return FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: box.maxWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: children,
                ),
              ),
            );
          },
        ),
      );
    }
    if (r == null) {
      return fit([
        Text('–', style: _noteStyle(theme)),
        Text(l10n.playAString, style: muted, textAlign: TextAlign.center),
      ]);
    }
    final cents = r.wholeCents;
    final direction = calm.inTune
        ? l10n.inTune
        : (cents < 0 ? l10n.flat : l10n.sharp);
    // A real minus sign: the hyphen is too short next to the plus.
    final centsText = l10n.centsValue(
      cents > 0 ? '+$cents' : (cents < 0 ? '−${-cents}' : '$cents'),
    );
    final color = _verdictColor(theme, calm);
    // The note as the player reads it: written, for a transposing
    // instrument.
    final target = transposition.written(r.target);
    final played = transposition.written(r.played);
    final key = transposition == Transposition.c
        ? null
        : l10n.transpositionKey(Note(transposition.key, 4).name(names));
    // Screen readers hear the note and whether it is flat, sharp or in tune
    // and by how much, only now and then (see [CalmReading.spoken]): reading
    // every cent aloud would never stop.
    final told = calm.spoken ?? r;
    final toldTarget = transposition.written(told.target);
    final toldPlayed = transposition.written(told.played);
    final toldOff = told.wholeCents;
    return Semantics(
      container: true,
      liveRegion: true,
      label: [
        '${toldTarget.label(names, numbering: numbering)}'
            '${key == null ? '' : ' $key'}',
        if (calm.spokenInTune)
          l10n.inTune
        else ...[
          toldOff < 0 ? l10n.flat : l10n.sharp,
          l10n.centsValue('${toldOff.abs()}'),
        ],
        if (told.onStrings && told.played != told.target)
          l10n.tunerHeard(toldPlayed.label(names, numbering: numbering)),
      ].join(', '),
      child: ExcludeSemantics(
        // The note keeps its own size, whatever the words under it say
        // ("In tune" or "Flat −9 cents"), so it does not jump while tuning.
        child: Center(
          child: _RowsToFit(
            children: [
              // A note that is only held fades: the string has stopped. Not
              // the line that says so, which must stay readable.
              for (final row in [
                // Note and verdict words remain readable; the symbol carries
                // the palette-specific verdict colour.
                _NoteName(
                  note: target,
                  names: names,
                  numbering: numbering,
                  color: theme.colorScheme.onSurface,
                ),
                // The verdict, large enough to read from the music stand.
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // A shape as well as a colour, for colour-blind players: a
                    // tick in tune, one arrow close, two arrows far off.
                    Icon(
                      verdictIcon(cents, r.tolerance, inTune: calm.inTune),
                      color: color,
                      shadows: [
                        Shadow(
                          color: theme.colorScheme.onSurface,
                          blurRadius: 2,
                        ),
                      ],
                      // As tall as the words beside it, however large.
                      size: MediaQuery.textScalerOf(context)
                          .scale(LowEndType.headline),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      calm.inTune ? direction : '$direction $centsText',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                // With strings: the string being tuned, and what was heard when
                // it is not that one.
                if (r.onStrings) ...[
                  if (r.stringNumber case final n?)
                    Text(
                      l10n.tunerString(romanNumeral(n)),
                      style: muted?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  if (r.played != r.target)
                    Text(
                      l10n.tunerHeard(
                        played.label(names, numbering: numbering),
                      ),
                      style: muted,
                    ),
                ],
                // Written notes say for which key.
                if (key != null)
                  Text(
                    key,
                    style: muted?.copyWith(fontWeight: FontWeight.w700),
                  ),
              ])
                AnimatedOpacity(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : Durations.short4,
                  opacity: held ? 0.55 : 1,
                  child: row,
                ),
              Text(
                // A held note says so in words, not only by fading.
                held
                    ? l10n.tunerHeld
                    : l10n.frequencyHz(decimalText(l10n, r.frequency)),
                style: muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

TextStyle? _noteStyle(ThemeData theme) =>
    theme.textTheme.displayMedium?.copyWith(height: 1.05);

/// The note name, large, with its octave smaller beside it.
class _NoteName extends StatelessWidget {
  const _NoteName({
    required this.note,
    required this.names,
    required this.numbering,
    required this.color,
  });

  final Note note;
  final NoteNames names;
  final OctaveNumbering numbering;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = _noteStyle(Theme.of(context))
        ?.copyWith(color: color, fontWeight: FontWeight.w700);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: note.name(names)),
          TextSpan(
            text: '${note.octaveIn(names, numbering: numbering)}',
            style: LowEndType.octave(style),
          ),
        ],
      ),
      style: style,
      textAlign: TextAlign.center,
    );
  }
}

/// The cents in the first row under the dial: the same scale as the tempo's
/// on the metronome ([ScaleLook]), with ten ticks from a number to the next,
/// so one every 2.5 cents. The ends fade because a string can be further off.
/// Here the scale is still and the mark moves to the note, in the verdict's
/// colour. The strobe shows the same thing by turning, which is hard to read
/// at a glance, and this by position, which is not. Which side is flat and
/// which sharp, the signs say here and the words in the middle of the dial.
class _CentsBar extends StatelessWidget {
  const _CentsBar({
    required this.reading,
    required this.calm,
    required this.held,
    required this.listening,
  });

  /// Where the mark stands: every reading.
  final TunerReading? reading;

  /// The mark's colour (see [CalmReading]).
  final CalmReading calm;
  final bool held;
  final bool listening;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final r = reading;
    final show = listening && r != null;
    final scaler = MediaQuery.textScalerOf(context);
    // The note and its verdict are read by the middle of the dial.
    return ExcludeSemantics(
      child: CustomPaint(
        key: const Key('centsScale'),
        size: Size(double.infinity, ScaleLook.height(scaler)),
        painter: _CentsScalePainter(
          cents: show ? r.cents : null,
          // The verdict's colour: green in tune, yellow close, red far off;
          // the colour of the borders while the note is only held.
          needle: show && !held ? _verdictColor(theme, calm) : scheme.outline,
          tick: scheme.onSurfaceVariant,
          minorTick: scheme.outline,
          axis: scheme.outlineVariant,
          style: theme.textTheme.bodyMedium!.copyWith(
            color: scheme.onSurfaceVariant,
          ),
          scaler: scaler,
        ),
      ),
    );
  }
}

/// The cents at each end of the scale, where it has faded away.
const _centsReach = 75;

/// Where the mark for [cents] falls on the scale, from 0 to 1. A string can be
/// more than 50 cents off: the mark stops at 60, before the scale fades away.
double centsOnScale(double cents) =>
    0.5 + cents.clamp(-60, 60) / (2 * _centsReach);

class _CentsScalePainter extends CustomPainter {
  _CentsScalePainter({
    required this.cents,
    required this.needle,
    required this.tick,
    required this.minorTick,
    required this.axis,
    required this.style,
    required this.scaler,
  });

  final double? cents;
  final Color needle;
  final Color tick;
  final Color minorTick;
  final Color axis;
  final TextStyle style;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    // Ten ticks from a number to the next, as from 80 to 90 BPM.
    const step = 2.5;
    const last = _centsReach ~/ step;
    double x(num c) => (0.5 + c / (2 * _centsReach)) * size.width;
    for (var i = -last; i <= last; i++) {
      final here = x(i * step);
      final alpha = ScaleLook.shown(here, size.width);
      Color faded(Color color) => color.withValues(alpha: color.a * alpha);
      if (i < last) {
        ScaleLook.axis(canvas, here, x((i + 1) * step), faded(axis));
      }
      final ten = i % 10 == 0;
      final five = i % 5 == 0;
      ScaleLook.tick(
        canvas,
        here,
        ten ? ScaleLook.tall : (five ? ScaleLook.middle : ScaleLook.small),
        faded(five ? tick : minorTick),
      );
      if (!ten) continue;
      final c = (i * step).round();
      // A real minus sign: the hyphen is too short next to the plus.
      final text = c > 0 ? '+$c' : (c < 0 ? '−${-c}' : '0');
      ScaleLook.number(
        canvas,
        here,
        text,
        style.copyWith(
          color: style.color!.withValues(
            alpha: style.color!.a * ScaleLook.shownNumber(here, size.width),
          ),
        ),
        scaler,
      );
    }
    final c = cents;
    if (c == null) return;
    ScaleLook.mark(canvas, centsOnScale(c) * size.width, needle);
  }

  @override
  bool shouldRepaint(_CentsScalePainter old) =>
      old.cents != cents ||
      old.needle != needle ||
      old.tick != tick ||
      old.minorTick != minorTick ||
      old.axis != axis ||
      old.style != style ||
      old.scaler != scaler;
}

/// A centred text that wraps on lines of about the same length, so a second
/// line never holds one lonely word ("… ce qui / joue").
class _BalancedText extends StatelessWidget {
  const _BalancedText(this.text, {this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(this.style);
    return LayoutBuilder(
      builder: (context, box) {
        var width = box.maxWidth;
        if (width.isFinite) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          );
          int lines(double w) {
            painter.layout(maxWidth: w);
            return painter.computeLineMetrics().length;
          }

          // The narrowest width that keeps the same number of lines.
          final count = lines(width);
          if (count > 1) {
            var low = 0.0;
            var high = width;
            while (high - low > 1) {
              final mid = (low + high) / 2;
              if (lines(mid) > count) {
                low = mid;
              } else {
                high = mid;
              }
            }
            width = high;
          }
          painter.dispose();
        }
        return Center(
          child: SizedBox(
            width: width.isFinite ? width : null,
            child: Text(text, style: style, textAlign: TextAlign.center),
          ),
        );
      },
    );
  }
}

/// The rows of a reading in a column, centred, shrunk to the room they get.
/// When they are too tall together they all shrink alike, and that does not
/// depend on how long the words are; a row still too wide then shrinks alone,
/// in its own height, to the width of the round middle where it stands, so
/// that large text stays off the ring. Each row is scaled once: a row first fitted to the
/// width and then shrunk again with the block came out smaller the larger
/// the phone's text was.
class _RowsToFit extends MultiChildRenderObjectWidget {
  const _RowsToFit({required super.children});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRowsToFit();
}

class _RowParentData extends ContainerBoxParentData<RenderBox> {
  double scale = 1;

  Matrix4 get transform =>
      Matrix4.translationValues(offset.dx, offset.dy, 0)
        ..scaleByDouble(scale, scale, 1, 1);
}

class _RenderRowsToFit extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _RowParentData> {
  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _RowParentData) {
      child.parentData = _RowParentData();
    }
  }

  @override
  void performLayout() {
    var width = 0.0, height = 0.0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      c.layout(const BoxConstraints(), parentUsesSize: true);
      width = math.max(width, c.size.width);
      height += c.size.height;
    }
    final all = height > constraints.maxHeight
        ? constraints.maxHeight / height
        : 1.0;
    size = constraints.constrain(Size(width * all, height * all));
    // The room is a circle: a row away from its middle has a shorter chord.
    final radius = constraints.biggest.shortestSide / 2;
    double chord(double from, double to) {
      final away = math.max(from.abs(), to.abs());
      return !radius.isFinite || away >= radius
          ? size.width
          : 2 * math.sqrt(radius * radius - away * away);
    }

    var top = 0.0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      final from = top - height * all / 2;
      // Never less than half: the corners of the first and last lines are
      // empty, and a word must stay readable.
      final room = math.max(
        size.width / 2,
        math.min(size.width, chord(from, from + c.size.height * all)),
      );
      final scale = c.size.width * all > room ? room / c.size.width : all;
      final row = c.size.height * all;
      (c.parentData! as _RowParentData)
        ..scale = scale
        ..offset = Offset(
          (size.width - c.size.width * scale) / 2,
          top + (row - c.size.height * scale) / 2,
        );
      top += row;
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (var c = firstChild; c != null; c = childAfter(c)) {
      final child = c;
      context.pushTransform(
        needsCompositing,
        offset,
        (child.parentData! as _RowParentData).transform,
        (context, offset) => context.paintChild(child, offset),
      );
    }
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply((child.parentData! as _RowParentData).transform);
  }
}

/// The whole reason the microphone does not listen, in a sheet as the other
/// explanations of the app; after a no, on Android, the button that opens
/// the app's settings (a web page cannot open them).
Future<void> _explainMic(BuildContext context, String message, bool denied) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        final theme = Theme.of(context);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    denied ? l10n.micDeniedShort : l10n.micFailedShort,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 12),
                Text(message),
                if (denied && !kIsWeb) ...[
                  const SizedBox(height: 16),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        openAppSettings();
                      },
                      icon: const Icon(Icons.settings_outlined),
                      label: Text(l10n.openSettings),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );

/// How many times the strobe's outlines were built, for tests: once a size,
/// never for a colour.
@visibleForTesting
int get tunerBandBuilds => _Bands._builds;
