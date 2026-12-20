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
import '../../widgets/section_icons.dart';
import 'reference_tone.dart';
import 'tuner_controller.dart';
import 'tuner_reading.dart';
import 'tuner_tuning.dart';

/// The tuner: listens to the microphone, names whatever note it hears (no
/// tuning to choose) and shows how far off it is on a round strobe, like
/// the Peterson tuners, with the note in the middle.
class TunerPanel extends StatefulWidget {
  const TunerPanel({super.key});

  @override
  State<TunerPanel> createState() => _TunerPanelState();
}

class _TunerPanelState extends State<TunerPanel> {
  late TunerController _tuner;
  late ReferenceTone _tone;
  late AppNavigation _navigation;
  late final AppLifecycleListener _lifecycle;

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
    _tuner = scope.tuner;
    _tone = scope.referenceTone;
    _navigation = scope.navigation;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _tuner.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = AudioScope.of(context).settings;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scope = AudioScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([
        _tuner,
        _tone,
        settings,
        scope.drone,
        scope.metronome,
        scope.player,
      ]),
      builder: (context, _) {
        final names = settings.noteNames(Localizations.localeOf(context));
        final hz = _tuner.frequency;
        final reading = hz == null
            ? null
            : TunerReading.of(
                hz,
                a4: settings.a4,
                tolerance: settings.inTuneCents,
                tuning: settings.tuning,
              );
        final message = _statusMessage(l10n);
        // A transposing instrument reads its own notes; the strings of the
        // instruments in the menu sound as written.
        final transposition = settings.tuning.isChromatic
            ? settings.transposition
            : Transposition.c;
        return DialLayout(
          dial: _StrobeDisc(
            reading: reading,
            held: _tuner.held,
            tolerance: settings.inTuneCents,
            listening: _tuner.isListening,
            soundPlaying:
                scope.drone.isPlaying ||
                scope.metronome.isPlaying ||
                scope.player.isPlaying,
            names: names,
            numbering: settings.octaveNumbering,
            transposition: transposition,
            onToggle: _tuner.toggle,
            toneOn: _tone.isPlaying,
            toneLabel: l10n.tuningForkLabel(
              const Note(9, 4).name(names),
              '${settings.a4.round()}',
            ),
            onTone: _tone.toggle,
          ),
          // The cents scale sits in the first row, next to the strobe, which the
          // other tabs leave empty. Announced by screen readers, e.g. when the
          // microphone is denied, a message takes its place. Paused, the
          // middle of the dial already says Listen: the scale stays, empty,
          // and only screen readers hear that the tuner paused.
          header: message == null || _tuner.status == TunerStatus.idle
              ? Semantics(
                  liveRegion: message != null,
                  label: message,
                  child: _CentsBar(
                    reading: reading,
                    held: _tuner.held,
                    tolerance: settings.inTuneCents,
                    listening: _tuner.isListening,
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        message,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                    // A way out of a no: straight to the app's settings
                    // (a web page cannot open them).
                    if (_tuner.status == TunerStatus.permissionDenied &&
                        !kIsWeb) ...[
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: openAppSettings,
                        icon: const Icon(Icons.settings_outlined),
                        label: Text(l10n.openSettings),
                      ),
                    ],
                  ],
                ),
          // Chromatic or an instrument, in the place of the harmony's
          // Chord / Progression.
          upper: _InstrumentField(settings: settings),
          // Listening starts and stops from the middle of the dial, like the
          // other two tabs; the last row is the reference A, in the same
          // pieces as the rows of the metronome and the harmony.
          lower: const ReferencePitchRow(),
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
/// [_centsColor]), so that close and far differ by more than their colour.
IconData verdictIcon(double cents, double tolerance) {
  final off = cents.abs();
  if (off <= tolerance) return Icons.check_circle;
  final far = off > math.max(15, tolerance);
  if (cents < 0) {
    return far ? Icons.keyboard_double_arrow_down : Icons.arrow_downward;
  }
  return far ? Icons.keyboard_double_arrow_up : Icons.arrow_upward;
}

/// Green when in tune, yellow when close, red when far off: the shades live
/// in lib/app/theme.dart and keep at least 3:1 contrast (WCAG 1.4.3, 1.4.11).
Color _centsColor(ThemeData theme, double cents, double tolerance) {
  final colors = theme.extension<LowEndColors>()!;
  final off = cents.abs();
  if (off <= tolerance) return colors.inTune;
  if (off <= math.max(15, tolerance)) return colors.close;
  return colors.off;
}

/// The round strobe, with the note and the verdict in its middle.
///
/// Two rings of segments turn anticlockwise when the note is flat and
/// clockwise when it is sharp, faster the further off it is, and stand still
/// when it is spot on. The inner ring turns twice as fast, so it shows even
/// a cent or two. In tune, two sage rails light round the ring: the strobe
/// has "caught" the note (they do not move, so they stay with animations
/// off). With animations turned off in the phone settings, a still marker
/// on the rim shows the cents instead.
class _StrobeDisc extends StatefulWidget {
  const _StrobeDisc({
    required this.reading,
    required this.held,
    required this.tolerance,
    required this.listening,
    required this.soundPlaying,
    required this.names,
    required this.numbering,
    required this.transposition,
    required this.onToggle,
    required this.toneOn,
    required this.toneLabel,
    required this.onTone,
  });

  final TunerReading? reading;

  /// The note is only kept on screen while the string dies away.
  final bool held;

  /// How many cents either side of a note count as in tune.
  final double tolerance;
  final bool listening;

  /// The metronome or the drone plays: listening will pause it.
  final bool soundPlaying;
  final NoteNames names;
  final OctaveNumbering numbering;

  /// The key the notes are named in (see [AppSettings.transposition]).
  final Transposition transposition;

  /// Touching the middle pauses or resumes listening.
  final VoidCallback onToggle;

  /// The tuning fork, small near the bottom of the middle, sounds the
  /// reference A: [toneOn] while it does, [toneLabel] its name for screen
  /// readers ("Tuning fork, A 440 Hz"), [onTone] starts or stops it.
  final bool toneOn;
  final String toneLabel;
  final VoidCallback onTone;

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
        : _centsColor(theme, r.cents, widget.tolerance);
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
                  innerSegments: color,
                  hub: theme.colorScheme.surface,
                  // A still marker for players who turned animations off.
                  stillCents: _animate ? null : r?.cents,
                  locked: !idle && r.cents.abs() <= widget.tolerance
                      ? colors.inTune
                      : null,
                  scale: theme.colorScheme.outline,
                  edge: theme.colorScheme.outline,
                ),
              ),
            ),
          ),
        ),
        // The hub is the button that starts and stops listening, as on the
        // other two dials, with the note in its middle as ever; the tuning
        // fork sits small near its lower edge, a button of its own.
        Center(
          child: FractionallySizedBox(
            widthFactor: DialGeometry.hubFraction,
            heightFactor: DialGeometry.hubFraction,
            child: _listenButton(context, r),
          ),
        ),
        // The fork's middle at [forkAlign] of the way down from the hub's
        // centre to its edge. It is laid on the dial rather than in the hub,
        // so that its whole 48 dp target can be touched even where it
        // crosses the hub's edge on a small phone.
        LayoutBuilder(
          builder: (context, dial) {
            final hub = dial.biggest.shortestSide * DialGeometry.hubFraction;
            final middle = dial.maxHeight / 2 + hub / 2 * forkAlign;
            return Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: middle - kMinInteractiveDimension / 2,
                  child: Center(
                    child: _forkButton(
                      context,
                      // The light's room below the fork, inside the hub.
                      math.min(_forkGlow, hub / 2 * (1 - forkAlign) - 1),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  /// Where the fork's middle sits in the hub, from its centre (0) to its
  /// lower edge (1): below the block of the note, inside the hub's edge.
  static const forkAlign = 0.8;

  /// The hub: listening starts and stops here, and the note heard shows in
  /// its middle.
  Widget _listenButton(BuildContext context, TunerReading? r) => Semantics(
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
            // The block of the note keeps its middle and its width; it only
            // stops above the fork, which large text would otherwise reach
            // (the block then shrinks to fit, as it does for long words).
            final size = hub.maxWidth * 0.5 / DialGeometry.hubFraction;
            final aboveFork =
                2 * (hub.maxHeight / 2 * forkAlign - _forkIcon / 2 - 2);
            return Center(
              child: SizedBox(
                width: size,
                height: math.min(size, aboveFork),
                child: _NoteDisplay(
                  reading: r,
                  held: widget.held,
                  tolerance: widget.tolerance,
                  listening: widget.listening,
                  soundPlaying: widget.soundPlaying,
                  names: widget.names,
                  numbering: widget.numbering,
                  transposition: widget.transposition,
                ),
              ),
            );
          },
        ),
      ),
    ),
  );

  /// The size of the fork's picture.
  static const _forkIcon = 28.0;

  /// The round light of a touch on the fork, at most: it stays inside the
  /// hub, whose edge is only 15 to 20 dp below the fork's middle (the 48 dp
  /// grey ripple of before was cut flat by it, 30 November 2026).
  static const _forkGlow = 18.0;

  /// The tuning fork, small near the hub's lower edge: bronze while silent,
  /// ivory with breathing lines while it sounds. A touch shows only a small
  /// round bronze light around it, inside the hub. The ring stays still while it
  /// sounds, since the microphone is off.
  Widget _forkButton(BuildContext context, double glow) {
    final theme = Theme.of(context);
    final on = widget.toneOn;
    return Semantics(
      button: true,
      toggled: on,
      label: widget.toneLabel,
      child: Tooltip(
        message: widget.toneLabel,
        excludeFromSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkResponse(
            key: const Key('tuningFork'),
            radius: glow,
            highlightShape: BoxShape.circle,
            highlightColor: LowEndColors.of(context).activeFill
                .withValues(alpha: .16),
            // Only the round light: the default ripple fills the square of
            // the button.
            splashFactory: NoSplash.splashFactory,
            onTap: () {
              HapticFeedback.lightImpact();
              widget.onTone();
            },
            child: SizedBox.square(
              dimension: kMinInteractiveDimension,
              child: Center(
                child: SoundingFork(
                  size: _forkIcon,
                  sounding: on,
                  color: on
                      ? theme.colorScheme.onSurface
                      : LowEndColors.of(context).activeFill,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DiscPainter extends CustomPainter {
  _DiscPainter({
    required this.phase,
    required this.segments,
    required this.innerSegments,
    required this.hub,
    required this.stillCents,
    required this.scale,
    required this.edge,
    this.locked,
  }) : super(repaint: phase);

  /// In tune: the colour of the two rails lit round the ring.
  final Color? locked;

  final ValueNotifier<double> phase;
  final Color segments;

  /// The inner band, which turns twice as fast.
  final Color innerSegments;
  final Color hub;
  final double? stillCents;
  final Color scale;
  final Color edge;

  /// Fewer and wider than the 32 thin ones of before (9 December 2026): the
  /// turning reads from further away.
  static const _count = 20;

  /// How far the rails sit from the ring, and how thick they are.
  static const _railGap = 3.0;
  static const _railWidth = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final dial = DialGeometry(size);
    // Two bands of segments fill the ring, the inner one turning twice as
    // fast: the same ring the drone and the metronome use.
    const step = 2 * math.pi / _count;
    final split = dial.ringInner + dial.ringWidth / 2;
    final bandGap = dial.ringWidth * 0.06;
    for (var band = 0; band < 2; band++) {
      final turn = stillCents == null ? phase.value * (band + 1) * step : 0.0;
      for (var i = 0; i < _count; i++) {
        dial.paintSegment(
          canvas,
          startAngle: i * step + turn,
          // As wide as the gaps between them.
          sweep: step * 0.5,
          color: band == 0 ? segments : innerSegments,
          inner: band == 0 ? split + bandGap / 2 : dial.ringInner,
          outer: band == 0 ? dial.ringOuter : split - bandGap / 2,
          border: edge,
        );
      }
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
    // A fixed reference at 12 o'clock across both bands: the segments stand
    // still against it when in tune.
    final top = dial.center.dx;
    final y0 = dial.center.dy - dial.ringOuter;
    final y1 = dial.center.dy - dial.ringInner;
    canvas.drawLine(
      Offset(top, y0),
      Offset(top, y1),
      Paint()
        ..color = hub
        ..strokeWidth = 5,
    );
    canvas.drawLine(
      Offset(top, y0),
      Offset(top, y1),
      Paint()
        ..color = scale
        ..strokeWidth = 2,
    );

    if (stillCents case final cents?) {
      // Ticks every 10 cents over the top of the hub, the marker on them.
      final center = dial.center;
      double angle(double c) => -math.pi / 2 + c / 50 * (math.pi * 3 / 4);
      final tick = Paint()
        ..color = scale
        ..strokeWidth = 2;
      for (var c = -50; c <= 50; c += 10) {
        final a = angle(c.toDouble());
        final dir = Offset(math.cos(a), math.sin(a));
        // The tick for "in tune" is longer and thicker: told by shape.
        final zero = c == 0;
        canvas.drawLine(
          center + dir * (dial.hub * (zero ? 0.72 : 0.86)),
          center + dir * (dial.hub * (zero ? 1.0 : 0.96)),
          zero
              ? (Paint()
                  ..color = scale
                  ..strokeWidth = 4)
              : tick,
        );
      }
      final a = angle(cents.clamp(-50, 50));
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        center + dir * (dial.hub * 0.80),
        center + dir * dial.hub,
        Paint()
          ..color = segments
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_DiscPainter old) =>
      old.segments != segments ||
      old.innerSegments != innerSegments ||
      old.hub != hub ||
      old.stillCents != stillCents ||
      old.scale != scale ||
      old.edge != edge ||
      old.locked != locked;
}

class _NoteDisplay extends StatelessWidget {
  const _NoteDisplay({
    required this.reading,
    required this.held,
    required this.tolerance,
    required this.listening,
    required this.soundPlaying,
    required this.names,
    required this.numbering,
    required this.transposition,
  });

  final TunerReading? reading;
  final bool held;
  final double tolerance;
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
    final r = reading;
    // Fixed sizes, the same as on the other two dials; large text on the
    // phone shrinks the whole block to fit rather than overflow.
    Widget fit(List<Widget> children) => Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
    // The reading: the note keeps its own size, whatever the words under it
    // say ("In tune" or "Flat −9 cents"), so it does not jump while tuning.
    // Each row shrinks alone to the width of the dial; the block as a whole
    // shrinks only when it is too tall, and that does not depend on the
    // verdict's words.
    Widget fitRows(List<Widget> children) => Center(
      child: LayoutBuilder(
        builder: (context, box) {
          if (!box.maxWidth.isFinite) return fit(children);
          return FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: box.maxWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final child in children) _NarrowToFit(child: child),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (!listening) {
      // Paused: what touching the middle does, in the words and sizes of the
      // metronome's "Allegro" and "Tap to start".
      final children = [
        Icon(Icons.mic, size: 32, color: LowEndColors.of(context).activeFill),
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
    final cents = r.cents.round();
    final direction = r.inTune
        ? l10n.inTune
        : (cents < 0 ? l10n.flat : l10n.sharp);
    // A real minus sign: the hyphen is too short next to the plus.
    final centsText = l10n.centsValue(
      cents > 0 ? '+$cents' : (cents < 0 ? '−${-cents}' : '$cents'),
    );
    final color = _centsColor(theme, r.cents, tolerance);
    // The note as the player reads it: written, for a transposing
    // instrument.
    final target = transposition.written(r.target);
    final played = transposition.written(r.played);
    final key = transposition == Transposition.c
        ? null
        : l10n.transpositionKey(Note(transposition.key, 4).name(names));
    // Screen readers hear the note and whether it is flat, sharp or in tune,
    // only when that changes: reading every cent aloud would never stop.
    return Semantics(
      container: true,
      liveRegion: true,
      label:
          '${target.label(names, numbering: numbering)}'
          '${key == null ? '' : ' $key'}, $direction'
          '${r.onStrings && r.played != r.target ? ', ${l10n.tunerHeard(played.label(names, numbering: numbering))}' : ''}',
      child: ExcludeSemantics(
        // A note that is only held fades: the string has stopped.
        child: AnimatedOpacity(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : Durations.short4,
          opacity: held ? 0.55 : 1,
          child: fitRows([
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
                  verdictIcon(r.cents, tolerance),
                  color: color,
                  shadows: [
                    Shadow(color: theme.colorScheme.onSurface, blurRadius: 2),
                  ],
                  size: LowEndType.headline,
                ),
                const SizedBox(width: 6),
                Text(
                  r.inTune ? direction : '$direction $centsText',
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
                  l10n.tunerHeard(played.label(names, numbering: numbering)),
                  style: muted,
                ),
            ],
            // Written notes say for which key.
            if (key != null)
              Text(key, style: muted?.copyWith(fontWeight: FontWeight.w700)),
            Text(
              // A held note says so in words, not only by fading.
              held
                  ? l10n.tunerHeld
                  : l10n.frequencyHz(decimalText(l10n, r.frequency)),
              style: muted,
            ),
          ]),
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

/// The cents, 50 flat to 50 sharp, in the first row under the dial: a scale
/// on a horizontal axis, numbered at 0, ±25 and ±50, with two shorter
/// unnumbered marks at the edges of the in-tune zone ([tolerance]), and a dot
/// at the note that grows as it nears 0. The axis takes the verdict's colour
/// from 0 to the dot, so the length of that stretch (and the size of the dot)
/// says how far off the note is even to a player who cannot tell the colours
/// apart (27 November 2026: a dot replaced the needle and its head, and the
/// ticks every 5 cents went). The
/// strobe shows the same thing by turning, which is hard to read at a
/// glance, and this by position, which is not.
class _CentsBar extends StatelessWidget {
  const _CentsBar({
    required this.reading,
    required this.held,
    required this.tolerance,
    required this.listening,
  });

  final TunerReading? reading;
  final bool held;
  final double tolerance;
  final bool listening;

  /// The room left at each side, so that the numbers under the ends of the
  /// scale stay inside the width of the rows below it.
  static const _inset = 24.0;

  /// The numbers written under the scale.
  static const _numbers = [-50, -25, 0, 25, 50];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final r = reading;
    final show = listening && r != null;
    final label = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    // The note and its verdict are read by the middle of the dial.
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _inset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Over the scale: which side is flat, which sharp, and what it
            // counts.
            Row(
              children: [
                Expanded(child: Text(l10n.flat, style: label)),
                Text(l10n.centsTitle, style: label),
                Expanded(
                  child: Text(
                    l10n.sharp,
                    style: label,
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
            SizedBox(
              // Leave room for both caption lines in the shared 64 dp row.
              height: 24,
              width: double.infinity,
              child: CustomPaint(
                painter: _CentsScalePainter(
                  cents: show ? r.cents : null,
                  // The verdict's colour: green in tune, yellow close, red
                  // far off; the colour of the borders while the note is
                  // only held.
                  needle: show && !held
                      ? _centsColor(theme, r.cents, tolerance)
                      : theme.colorScheme.outline,
                  axis: theme.colorScheme.outline,
                  minorTick: theme.colorScheme.outlineVariant,
                  tolerance: tolerance,
                ),
              ),
            ),
            // The numbers, each centred under its tick.
            LayoutBuilder(
              builder: (context, box) => SizedBox(
                width: box.maxWidth,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Holds the height of a line of numbers.
                    Opacity(opacity: 0, child: Text('0', style: label)),
                    for (final n in _numbers)
                      Positioned(
                        left: centsOnScale(n.toDouble()) * box.maxWidth,
                        child: FractionalTranslation(
                          translation: const Offset(-0.5, 0),
                          child: Text(
                            // A real minus sign: the hyphen is too short next
                            // to the plus.
                            n > 0 ? '+$n' : (n < 0 ? '−${-n}' : '0'),
                            style: label,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Where [cents] fall on the scale, from 0 (50 flat) to 1 (50 sharp); a
/// note further off stays at the end.
double centsOnScale(double cents) => (cents.clamp(-50, 50) + 50) / 100;

/// The radius of the dot on the scale: 5 at 50 cents off or further, growing
/// to twice that at 0.
double centsDotRadius(double cents) =>
    5 + 5 * (1 - cents.abs().clamp(0, 50) / 50);

class _CentsScalePainter extends CustomPainter {
  _CentsScalePainter({
    required this.cents,
    required this.needle,
    required this.axis,
    required this.minorTick,
    required this.tolerance,
  });

  final double tolerance;
  final double? cents;
  final Color needle;
  final Color axis;
  final Color minorTick;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    double x(double c) => centsOnScale(c) * size.width;
    void mark(double c, double half) => canvas.drawRect(
      Rect.fromLTRB(x(c) - 1, y - half, x(c) + 1, y + half),
      Paint()..color = axis,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(0, y - 1, size.width, y + 1, const Radius.circular(1)),
      Paint()..color = minorTick,
    );
    // The numbered marks, 0 the tallest, then the edges of the in-tune zone.
    mark(0, 9);
    for (final c in [-50.0, -25.0, 25.0, 50.0]) {
      mark(c, 7);
    }
    mark(-tolerance, 6);
    mark(tolerance, 6);
    final c = cents;
    if (c == null) return;
    final paint = Paint()..color = needle;
    // The axis in the dot's colour from 0 to the dot, however short.
    final from = math.min(x(0), x(c));
    final to = math.max(x(0), x(c));
    canvas.drawRect(Rect.fromLTRB(from, y - 2, to, y + 2), paint);
    canvas.drawCircle(Offset(x(c), y), centsDotRadius(c), paint);
  }

  @override
  bool shouldRepaint(_CentsScalePainter old) =>
      old.cents != cents ||
      old.needle != needle ||
      old.axis != axis ||
      old.minorTick != minorTick ||
      old.tolerance != tolerance;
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

/// Shrinks its child to the width it is given, as a [FittedBox] does, but
/// keeps the child's own height: a long line of words grows no shorter, so
/// the block it stands in scales the same whatever the words say.
class _NarrowToFit extends SingleChildRenderObjectWidget {
  const _NarrowToFit({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderNarrowToFit();
}

class _RenderNarrowToFit extends RenderProxyBox {
  double _scale = 1;

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(const BoxConstraints(), parentUsesSize: true);
    final natural = child.size;
    final width = constraints.maxWidth;
    _scale = natural.width > width && natural.width > 0
        ? width / natural.width
        : 1;
    size = constraints.constrain(Size(natural.width * _scale, natural.height));
  }

  Matrix4 get _transform {
    final child = this.child!;
    final dx = (size.width - child.size.width * _scale) / 2;
    final dy = (size.height - child.size.height * _scale) / 2;
    return Matrix4.translationValues(dx, dy, 0)
      ..scaleByDouble(_scale, _scale, 1, 1);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      (context, offset) => context.paintChild(child, offset),
      oldLayer: layer is TransformLayer ? layer as TransformLayer : null,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    return result.addWithPaintTransform(
      transform: _transform,
      position: position,
      hitTest: (result, position) => child.hitTest(result, position: position),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply(_transform);
  }
}
