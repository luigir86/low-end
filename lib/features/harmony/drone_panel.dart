import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/decimal.dart';
import '../../app/settings.dart';
import '../../app/theme.dart';
import '../../audio/audio_scope.dart';
import '../../audio/pitch.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/choice_menu.dart';
import '../../widgets/cross_fade_paint.dart';
import '../../widgets/dial.dart';
import '../../widgets/row_controls.dart';
import '../../widgets/style_icons.dart';
import '../metronome/tempo_dialog.dart';
import 'drone_controller.dart';
import 'drone_key_sheets.dart';
import 'harmony.dart';
import 'harmony_names.dart';

/// The twelve notes in circle-of-fifths order, C at the top and clockwise:
/// each step is a fifth up, so the neighbours of a key are its closest
/// relatives.
const circleOfFifths = [0, 7, 2, 9, 4, 11, 6, 1, 8, 3, 10, 5];

/// The same twelve notes in semitones, C at the top: the order of the frets.
const chromaticCircle = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];

/// The notes round the dial, clockwise from the top, as the player chose.
List<int> circleOrder(CircleLayout layout) => switch (layout) {
  CircleLayout.fifths => circleOfFifths,
  CircleLayout.chromatic => chromaticCircle,
};

/// The drone: the twelve notes as segments of the dial, round the circle of
/// fifths. Touching a segment plays that note and keeps it lit; touching
/// another switches to it; touching the lit one again stops it.
class DronePanel extends StatelessWidget {
  const DronePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AudioScope.of(context);
    final drone = scope.drone;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([drone, scope.settings]),
      builder: (context, _) {
        final names = scope.settings.noteNames(Localizations.localeOf(context));
        return DialLayout(
          dial: _FifthsDial(
            drone: drone,
            names: names,
            order: circleOrder(scope.settings.circleLayout),
          ),
          upper: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Two halves like the metronome's first row: what plays, and
              // the tempo it plays at, the metronome's, so that it can be
              // changed without leaving Harmony.
              Row(
                children: [
                  Expanded(child: _VoicingSwitch(drone: drone)),
                  const SizedBox(width: rowGap),
                  const Expanded(child: _TempoField()),
                ],
              ),
              if (drone.audioFailed)
                Semantics(
                  liveRegion: true,
                  // In a browser it is almost always a download that failed.
                  child: Text(
                    kIsWeb ? l10n.audioDownloadFailed : l10n.audioUnavailable,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
            ],
          ),
          lower: _ChordMenu(drone: drone),
          dialOverlay: _RespellTabs(
            drone: drone,
            names: names,
            order: circleOrder(scope.settings.circleLayout),
          ),
        );
      },
    );
  }
}

class _FifthsDial extends StatefulWidget {
  const _FifthsDial({
    required this.drone,
    required this.names,
    required this.order,
  });

  final DroneController drone;
  final NoteNames names;
  final List<int> order;

  @override
  State<_FifthsDial> createState() => _FifthsDialState();
}

/// The ring's two movements, read by [_FifthsPainter] as it paints: the
/// dog-ear folding on the tonic of a progression (and unfolding on the one
/// before), and the two cards of C♯/D♭ or F♯/G♭ trading places.
class _FifthsDialState extends State<_FifthsDial>
    with TickerProviderStateMixin
    implements RingMotion {
  @override
  late final AnimationController fold = AnimationController(
    vsync: this,
    duration: RingMotion.foldTime,
    value: 1,
  );
  @override
  late final AnimationController swap =
      AnimationController(vsync: this, duration: RingMotion.swapTime, value: 1)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            setState(() => swapping = null);
          }
        });

  @override
  int? tonic;
  @override
  int? oldTonic;
  @override
  int? swapping;
  @override
  (String, String) swapNames = ('', '');

  /// How each of C♯ and F♯ was written, to see it change.
  Map<int, bool> _flat = const {};

  DroneController get drone => widget.drone;

  int? _tonicOf() => drone.showsKey ? drone.note.pitchClass : null;

  Map<int, bool> _flats() => {
    for (final pc in DroneController.respellable) pc: drone.spelledFlat(pc),
  };

  @override
  void initState() {
    super.initState();
    tonic = _tonicOf();
    _flat = _flats();
    drone.addListener(_changed);
  }

  @override
  void didUpdateWidget(_FifthsDial old) {
    super.didUpdateWidget(old);
    if (old.drone != drone) {
      old.drone.removeListener(_changed);
      drone.addListener(_changed);
    }
  }

  @override
  void dispose() {
    drone.removeListener(_changed);
    fold.dispose();
    swap.dispose();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    final still = MediaQuery.disableAnimationsOf(context);
    final now = _tonicOf();
    if (now != tonic) {
      oldTonic = tonic;
      tonic = now;
      if (still) {
        fold.value = 1;
      } else {
        fold.forward(from: 0);
      }
    }
    final flats = _flats();
    for (final pc in flats.keys) {
      if (flats[pc] != _flat[pc] && !still) {
        swapping = pc;
        swap.forward(from: 0);
      }
    }
    _flat = flats;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final drone = widget.drone;
    final names = widget.names;
    final order = widget.order;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final playing = drone.isPlaying ? drone.rootPitchClass : null;
    // Stopped, the note a touch on the hub will play: the chord's root has
    // a bronze outline; a progression's tonic has its dog-ear already.
    final selected = drone.isPlaying
        ? null
        : drone.showsKey
        ? drone.note.pitchClass
        : drone.rootPitchClass;
    final chosen = drone.showsKey ? null : selected;
    // With a progression the seven notes of the key are lit, its tonic
    // dog-eared; the chords it plays are in the hub, in Roman numerals.
    final keyNotes = drone.keyNotes;
    // The rest of the chord sounding, in sand; everything sounding has an
    // ivory edge, the root too: an edge means heard now.
    final chord = drone.isPlaying ? drone.chordTones : const <int>{};
    final outlined = playing == null ? const <int>{} : {playing, ...chord};
    // The notes that recede into the disc, still there to be touched: with
    // a progression, all but the key's notes and the chord sounding; otherwise,
    // while it sounds, all but those sounding, so that a lit note always
    // means one heard.
    final receding = <int>{
      for (var pc = 0; pc < 12; pc++)
        if (pc != playing &&
            !chord.contains(pc) &&
            (drone.showsKey ? !keyNotes.contains(pc) : playing != null))
          pc,
    };
    // A note in the key is written as the key writes it (C♭ in G♭ major);
    // one out of the key but in the chord sounding, as the chord writes it
    // in the hub (D♯ in B7, G♭ in A♭7); the others as chosen: the tab of
    // C♯ or F♯ writes them the other way.
    final sounding = drone.isPlaying ? drone.currentChord : null;
    final chordSpelling = sounding == null
        ? const <int, String>{}
        : {
            for (final (i, name) in _chordNotes(
              sounding,
              drone.rootLetter,
              names,
            ).indexed)
              (sounding.root +
                          (i == 0 ? 0 : sounding.quality.semitones[i - 1])) %
                      12:
                  name,
          };
    String nameOf(int pc, {bool flat = false}) {
      final letter = drone.keyLetterOf(pc);
      return letter != null
          ? spell(pc, letter, names)
          : chordSpelling[pc] ?? Note(pc, drone.octave).name(names, flat: flat);
    }

    final tabs = {
      for (final pc in order)
        if (canRespell(drone, pc)) pc,
    };
    final swapping = this.swapping;
    if (swapping != null) {
      // The name coming to the front, and the one going behind.
      swapNames = (
        nameOf(swapping, flat: drone.spelledFlat(swapping)),
        respellingOf(drone, names, swapping),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        // For a frame the dial can get almost no room (for instance while
        // the app rebuilds after a language change): draw nothing then.
        if (size.shortestSide < 120) return const SizedBox.shrink();
        final dial = DialGeometry(size);
        // A touch area per note, as wide as the ring is thick.
        final key = math.max(48.0, dial.ringWidth);
        return Stack(
          children: [
            Positioned.fill(
              child: CrossFadePaint(
                repaint: Listenable.merge([fold, swap]),
                painter: _FifthsPainter(
                  motion: this,
                  nameStyle: theme.textTheme.titleMedium!,
                  textScaler: MediaQuery.textScalerOf(context),
                  onActiveFill: LowEndColors.of(context).onActiveFill,
                  order: order,
                  playing: playing,
                  chord: chord,
                  outlined: outlined,
                  receding: receding,
                  chosen: chosen,
                  tabs: tabs,
                  colors: theme.colorScheme,
                  disc: LowEndColors.of(context).disc,
                  activeFill: LowEndColors.of(context).activeFill,
                ),
              ),
            ),
            for (var i = 0; i < 12; i++)
              Positioned.fromRect(
                rect: Rect.fromCenter(
                  center: dial.ringPoint(i * math.pi / 6),
                  width: key,
                  height: key,
                ),
                child: _NoteKey(
                  name: nameOf(order[i], flat: drone.spelledFlat(order[i])),
                  playing: playing == order[i],
                  chosen: selected == order[i],
                  tonic: tonic == order[i],
                  hidden: swapping == order[i],
                  // Sand, it takes dark ink.
                  inChord: chord.contains(order[i]),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    drone.tapNote(order[i]);
                  },
                  // C♯ or D♭, F♯ or G♭: holding the key switches to the
                  // other name, as its tab does (_RespellTabs).
                  respelling: tabs.contains(order[i])
                      ? respellingOf(drone, names, order[i])
                      : null,
                  onLongPress: () => drone.toggleSpelling(order[i]),
                ),
              ),
            // What is sounding, in the hub; large text shrinks to fit.
            // Touching the hub stops the drone, or plays the last note
            // again, like the metronome's ring.
            Center(
              child: SizedBox.square(
                dimension: dial.hub * 2,
                child: Semantics(
                  button: true,
                  label: drone.isPlaying
                      ? l10n.droneStop
                      : l10n.playSound(
                          spell(drone.note.pitchClass, drone.keyLetter, names),
                        ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        drone.toggle();
                      },
                      child: Center(
                        child: SizedBox.square(
                          dimension: dial.hub * math.sqrt2,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: dial.hub * math.sqrt2,
                              child: _DialCenter(drone: drone, names: names),
                            ),
                          ),
                        ),
                      ),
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

/// Whether [pc] may be written the other way now: C♯/D♭ or F♯/G♭, unless
/// the key shown writes it one way (C♯ in A major), but always the key's
/// own tonic.
bool canRespell(DroneController drone, int pc) =>
    DroneController.respellable.contains(pc) &&
    (drone.keyLetterOf(pc) == null || pc == drone.note.pitchClass);

/// The other name of [pc]: D♭ when it is written C♯, and back.
String respellingOf(DroneController drone, NoteNames names, int pc) =>
    Note(pc, drone.octave).name(names, flat: !drone.spelledFlat(pc));

/// The touch areas of the cards that peek out of the ring under C♯ and F♯
/// (painted by [_FifthsPainter]): touching one brings it to the front, so
/// the note is written the other way, D♭ or G♭, and plays nothing. Laid over the dial by
/// [DialLayout.dialOverlay], [DialLayout.overlayBleed] taller above and
/// below, since the tabs stick out of the dial's square.
class _RespellTabs extends StatelessWidget {
  const _RespellTabs({
    required this.drone,
    required this.names,
    required this.order,
  });

  final DroneController drone;
  final NoteNames names;
  final List<int> order;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width < 120) return const SizedBox.shrink();
        // The dial's own square, in the middle of this taller box.
        final dial = DialGeometry(Size.square(width));
        final top = (constraints.maxHeight - width) / 2;
        return Stack(
          children: [
            for (var i = 0; i < 12; i++)
              if (canRespell(drone, order[i]))
                Positioned.fromRect(
                  rect: Rect.fromCenter(
                    center:
                        dial.center.translate(0, top) +
                        Offset(
                              math.sin(i * math.pi / 6),
                              -math.cos(i * math.pi / 6),
                            ) *
                            (dial.ringOuter + RingShades.card - 4),
                    width: 48,
                    height: 48,
                  ),
                  child: Semantics(
                    button: true,
                    label: l10n.writeAs(respellingOf(drone, names, order[i])),
                    excludeSemantics: true,
                    child: GestureDetector(
                      key: ValueKey('respell-${order[i]}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        drone.toggleSpelling(order[i]);
                      },
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}

/// The colours of the ring's segments, shared with the legend: bronze for
/// the root sounding, sand for the rest of its chord, and two neutrals.
abstract final class RingShades {
  /// A note that recedes into the disc.
  static Color receded(ColorScheme colors, Color disc) =>
      Color.lerp(disc, colors.surface, 0.6)!;

  /// The card behind C♯ and F♯: between the disc and a key.
  static Color tabFill(ColorScheme colors, Color disc) =>
      Color.lerp(disc, colors.outlineVariant, 0.55)!;

  /// The back of a dog-eared corner, a little lighter than its front.
  static Color foldBack(ColorScheme colors, Color front) =>
      Color.lerp(front, colors.onSurface, 0.28)!;

  /// The width of the ivory edge of the notes sounding.
  static const edge = 3.0;

  /// How far the card behind sticks out of the ring, in dp.
  static const card = 18.0;

  /// How wide the card behind is, against the one in front.
  static const cardWidth = 0.92;

  /// The side of the dog-ear on the tonic, against the ring's width.
  static const ear = 0.3;
}

/// What moves on the ring while [_FifthsPainter] paints it.
abstract interface class RingMotion {
  /// How long the dog-ear takes to fold, and the cards to trade places.
  static const foldTime = Duration(milliseconds: 260);
  static const swapTime = Duration(milliseconds: 280);

  /// 0 flat, 1 folded on [tonic]; [oldTonic] unfolds meanwhile.
  Animation<double> get fold;
  int? get tonic;
  int? get oldTonic;

  /// 0 to 1 while the cards of [swapping] trade places.
  Animation<double> get swap;
  int? get swapping;

  /// The name coming to the front, and the one going behind.
  (String, String) get swapNames;
}

/// The ring of twelve segments: the root playing lit, the rest of a chord
/// in a second colour, all of it edged in ivory; under C♯ and F♯, the tab
/// of the card with their other name.
class _FifthsPainter extends CustomPainter {
  _FifthsPainter({
    required this.motion,
    required this.nameStyle,
    required this.textScaler,
    required this.onActiveFill,
    required this.order,
    required this.playing,
    required this.chord,
    required this.outlined,
    required this.receding,
    required this.chosen,
    required this.tabs,
    required this.colors,
    required this.disc,
    required this.activeFill,
  }) : super(repaint: Listenable.merge([motion.fold, motion.swap]));

  final RingMotion motion;
  final TextStyle nameStyle;
  final TextScaler textScaler;
  final Color onActiveFill;
  final List<int> order;
  final int? playing;

  /// The other notes of the chord sounding, in sand.
  final Set<int> chord;

  /// The notes sounding, edged in ivory.
  final Set<int> outlined;

  /// The notes that recede into the disc (still there to be touched).
  final Set<int> receding;

  /// The note outlined while nothing sounds, or null.
  final int? chosen;

  /// The notes with a tab sticking out: C♯ and F♯, when they may be written
  /// the other way.
  final Set<int> tabs;
  final ColorScheme colors;
  final Color disc;
  final Color activeFill;

  @override
  void paint(Canvas canvas, Size size) {
    final dial = DialGeometry(size);
    const step = math.pi / 6;
    const sweep = step - DialGeometry.gap;
    for (var i = 0; i < 12; i++) {
      final pc = order[i];
      final angle = i * step;
      final fill = playing == pc
          ? activeFill
          : chord.contains(pc)
          ? colors.secondary
          : receding.contains(pc)
          ? RingShades.receded(colors, disc)
          : colors.outlineVariant;
      final back = RingShades.tabFill(colors, disc);
      if (motion.swapping == pc && motion.swap.value < 1) {
        _paintSwap(canvas, dial, angle, sweep, fill, back);
        continue;
      }
      if (tabs.contains(pc)) {
        // The card behind: a little narrower, peeking out past the circle.
        _card(
          canvas,
          dial,
          angle,
          sweep * RingShades.cardWidth,
          RingShades.card,
          back,
        );
      }
      final ear = pc == motion.tonic
          ? motion.fold.value
          : pc == motion.oldTonic
          ? 1 - motion.fold.value
          : 0.0;
      if (ear <= 0) {
        _front(canvas, dial, pc, angle - sweep / 2, sweep, fill);
      } else {
        _dogEar(
          canvas,
          dial,
          pc,
          angle - sweep / 2,
          sweep,
          fill,
          Curves.easeInOut.transform(ear),
        );
      }
    }
  }

  /// The segment of [pc] with its edges: ivory while it sounds, bronze
  /// round the chord chosen while nothing sounds.
  void _front(
    Canvas canvas,
    DialGeometry dial,
    int pc,
    double start,
    double sweep,
    Color fill,
  ) {
    dial.paintSegment(
      canvas,
      startAngle: start,
      sweep: sweep,
      color: fill,
      border: colors.outline,
    );
    if (outlined.contains(pc)) {
      // Inside the edge, so the gap to the neighbours stays.
      const w = RingShades.edge;
      dial.paintSegment(
        canvas,
        startAngle: start,
        sweep: sweep,
        color: colors.onSurface,
        stroke: w,
        inner: dial.ringInner + w / 2,
        outer: dial.ringOuter - w / 2,
      );
    }
    if (pc == chosen) {
      dial.paintSegment(
        canvas,
        startAngle: start,
        sweep: sweep,
        color: activeFill,
        stroke: 3.5,
        inner: dial.ringInner + 2,
        outer: dial.ringOuter - 2,
      );
    }
  }

  Offset _at(DialGeometry dial, double angle, double r) =>
      dial.center + Offset(math.sin(angle), -math.cos(angle)) * r;

  /// The segment of [pc] with its outer clockwise corner folded over by
  /// [t] (0 flat, 1 folded down), as a page's corner in a book.
  void _dogEar(
    Canvas canvas,
    DialGeometry dial,
    int pc,
    double start,
    double sweep,
    Color fill,
    double t,
  ) {
    final side = dial.ringWidth * RingShades.ear;
    final end = start + sweep;
    final rOut = dial.ringOuter;
    final a = end - side / rOut;
    final pA = _at(dial, a, rOut);
    final pB = _at(dial, end, rOut - side);
    final pC = _at(dial, end, rOut);
    // The fold line, A to B, and the foot on it of the corner C.
    final ab = pB - pA;
    final k =
        ((pC - pA).dx * ab.dx + (pC - pA).dy * ab.dy) / ab.distanceSquared;
    final foot = pA + ab * k;
    // Cut off past the fold line, edge and all: a triangle on it, reaching
    // well beyond the corner.
    final along = ab / ab.distance * 4;
    final a2 = pA - along, b2 = pB + along, far = foot + (pC - foot) * 3;
    final corner = Path()
      ..moveTo(a2.dx, a2.dy)
      ..lineTo(far.dx, far.dy)
      ..lineTo(b2.dx, b2.dy)
      ..close();
    canvas.save();
    canvas.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Rect.fromCircle(center: dial.center, radius: dial.radius * 2))
        ..addPath(corner, Offset.zero),
    );
    _front(canvas, dial, pc, start, sweep, fill);
    canvas.restore();
    // The corner turns over the fold line, A to B.
    final tip = foot + (pC - foot) * math.cos(math.pi * t);
    final flap = Path()
      ..moveTo(pA.dx, pA.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(pB.dx, pB.dy)
      ..close();
    canvas.drawPath(
      flap,
      Paint()..color = t < 0.5 ? fill : RingShades.foldBack(colors, fill),
    );
    canvas.drawPath(
      flap,
      Paint()
        ..color = colors.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = DialGeometry.edgeWidth
        ..strokeJoin = StrokeJoin.round,
    );
  }

  /// A card [width] radians wide centred on [angle], moved [out] dp out of
  /// the ring along its middle, with [name] on it when given.
  void _card(
    Canvas canvas,
    DialGeometry dial,
    double angle,
    double width,
    double out,
    Color fill, {
    String? name,
    Color? ink,
  }) {
    canvas.save();
    final shift = Offset(math.sin(angle), -math.cos(angle)) * out;
    canvas.translate(shift.dx, shift.dy);
    dial.paintSegment(
      canvas,
      startAngle: angle - width / 2,
      sweep: width,
      color: fill,
      border: colors.outline,
    );
    if (name != null) {
      final text = TextPainter(
        text: TextSpan(
          text: name,
          style: nameStyle.copyWith(color: ink),
        ),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
      )..layout();
      text.paint(
        canvas,
        dial.ringPoint(angle) - Offset(text.width / 2, text.height / 2),
      );
      text.dispose();
    }
    canvas.restore();
  }

  /// The two cards of C♯/D♭ or F♯/G♭ trading places: the one behind is
  /// pulled out, laid on top and pushed in; the other slides behind.
  void _paintSwap(
    Canvas canvas,
    DialGeometry dial,
    double angle,
    double sweep,
    Color fill,
    Color back,
  ) {
    final t = motion.swap.value;
    final (comes, goes) = motion.swapNames;
    final pull = dial.ringWidth * 0.8;
    const peek = RingShades.card;
    final narrow = sweep * RingShades.cardWidth;
    final ink = fill == activeFill
        ? onActiveFill
        : fill == colors.secondary
        ? colors.onSecondary
        : colors.onSurface;
    if (t < 0.5) {
      final p = Curves.easeInOut.transform(t * 2);
      _card(
        canvas,
        dial,
        angle,
        narrow,
        peek + (pull - peek) * p,
        back,
        name: comes,
        ink: colors.onSurface,
      );
      _card(canvas, dial, angle, sweep, 0, fill, name: goes, ink: ink);
    } else {
      final p = Curves.easeInOut.transform(t * 2 - 1);
      _card(
        canvas,
        dial,
        angle,
        sweep + (narrow - sweep) * p,
        peek * p,
        Color.lerp(fill, back, p)!,
        name: goes,
        ink: p < 0.5 ? ink : colors.onSurface,
      );
      _card(
        canvas,
        dial,
        angle,
        narrow + (sweep - narrow) * p,
        pull * (1 - p),
        Color.lerp(back, fill, p)!,
        name: comes,
        ink: p < 0.5 ? colors.onSurface : ink,
      );
    }
  }

  @override
  bool shouldRepaint(_FifthsPainter old) =>
      !listEquals(old.order, order) ||
      old.playing != playing ||
      old.chosen != chosen ||
      !setEquals(old.chord, chord) ||
      !setEquals(old.outlined, outlined) ||
      !setEquals(old.receding, receding) ||
      !setEquals(old.tabs, tabs) ||
      old.colors != colors ||
      old.disc != disc ||
      old.activeFill != activeFill ||
      old.onActiveFill != onActiveFill ||
      old.nameStyle != nameStyle ||
      old.textScaler != textScaler;
}

/// The touch area and name of one segment; the segment itself is painted
/// by [_FifthsPainter]. One name only, in one of two inks: dark on bronze
/// and sand, ivory on the rest; bold for the root sounding.
class _NoteKey extends StatelessWidget {
  const _NoteKey({
    required this.name,
    required this.playing,
    required this.chosen,
    this.tonic = false,
    this.hidden = false,
    required this.inChord,
    required this.onTap,
    required this.respelling,
    required this.onLongPress,
  });

  final String name;
  final bool playing;

  /// Outlined while nothing sounds: what a touch on the hub plays.
  final bool chosen;

  /// The key's tonic, dog-eared on the ring.
  final bool tonic;

  /// While its cards trade places, the painter writes the names.
  final bool hidden;

  /// Sounding as part of the chord built on the note playing.
  final bool inChord;
  final VoidCallback onTap;

  /// The other way to write the note (D♭ for C♯), or null if there is none.
  final String? respelling;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final respelling = this.respelling;
    return Semantics(
      button: true,
      selected: playing || chosen,
      // Says what a touch will do, not just the note name.
      label: playing ? l10n.stopSound(name) : l10n.playSound(name),
      value: tonic ? l10n.tonic : null,
      onLongPressHint: respelling == null ? null : l10n.writeAs(respelling),
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          onLongPress: respelling == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onLongPress();
                },
          child: Center(
            child: FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Opacity(
                  opacity: hidden ? 0 : 1,
                  child: Text(
                    name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: playing
                          ? LowEndColors.of(context).onActiveFill
                          : inChord
                          ? colors.onSecondary
                          : colors.onSurface,
                      fontWeight: playing ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the hub says: the hint, or what sounds, or, while the piano waits for
/// the metronome's bar line, the seconds to go (as on the metronome).
class _DialCenter extends StatefulWidget {
  const _DialCenter({required this.drone, required this.names});

  final DroneController drone;
  final NoteNames names;

  @override
  State<_DialCenter> createState() => _DialCenterState();
}

class _DialCenterState extends State<_DialCenter> {
  /// Redraws the countdown, only while there is one.
  Timer? _timer;

  DroneController get drone => widget.drone;
  NoteNames get names => widget.names;

  void _sync(bool waiting) {
    if (waiting && _timer == null) {
      _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (!mounted) return;
        if (drone.waitLeft == null) {
          _timer?.cancel();
          _timer = null;
        }
        setState(() {});
      });
    } else if (!waiting) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    // In a progression, the key in words: "ii–V–I in La maggiore".
    final keyText = drone.showsKey ? keyLine(l10n, drone, names) : null;
    if (!drone.isPlaying) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (keyText != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                keyText,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          Text(l10n.droneHint, textAlign: TextAlign.center, style: muted),
        ],
      );
    }
    // The note in the ink of the text, as on the other dials: the tab's
    // colour is on the ring.
    final noteStyle = theme.textTheme.displayMedium?.copyWith(
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.onSurface,
    );
    // Spelled as in the key: D♯ in C♯ minor, G♭ in D♭.
    final rootName = spell(drone.rootPitchClass, drone.rootLetter, names);
    final chord = drone.currentChord;
    // Waiting for a bar line (the metronome's, or the loop's own while the
    // old one fades): the beats to go, in the muted ink, and under them what
    // is about to come in.
    final left = drone.waitLeft;
    final beats = drone.beatsLeft;
    final waiting = beats != null && left! >= const Duration(milliseconds: 300);
    _sync(left != null);
    if (waiting) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$beats',
            style: noteStyle?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            chord != null ? chordSign(chord, rootName) : rootName,
            semanticsLabel: chord != null
                ? chordSymbol(chord, rootName, names)
                : null,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
        ],
      );
    }
    // Touched, and not yet heard: the recordings (in a browser the audio
    // engine too) are still being read or downloaded. Something turns, and
    // says what is happening, so that the wait does not look like a fault.
    if (drone.showsWait) {
      return Semantics(
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox.square(
              dimension: 32,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(height: 12),
            Text(
              chord != null ? chordSign(chord, rootName) : rootName,
              semanticsLabel: chord != null
                  ? chordSymbol(chord, rootName, names)
                  : null,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              kIsWeb && drone.startsSlowly
                  ? l10n.soundsDownloadingSlowly
                  : l10n.soundsPreparing,
              textAlign: TextAlign.center,
              style: muted,
            ),
          ],
        ),
      );
    }
    final inProgression = drone.voicing == DroneVoicing.progression;
    // Every line stays on one line, and the hub shrinks as a whole when the
    // widest is too wide (large text, a long name): all lines keep their
    // sizes to each other, nothing breaks in two or is cut at the circle.
    return Semantics(
      liveRegion: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The name alone: Harmony always plays the root in the same
            // octave, so a number would say nothing (and the walking bass
            // and the piano sound in other octaves). A note alone shows its
            // hertz.
            // A new chord comes in softly, as the ring lights it.
            _SoftChange(
              id: chord != null ? chordSign(chord, rootName) : rootName,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (chord == null)
                    Text(
                      rootName,
                      style: noteStyle,
                      textAlign: TextAlign.center,
                    )
                  else
                    // A chord is written once, big, as on a lead sheet:
                    // "Sol⁷", not the root and then the chord again in
                    // small letters.
                    _ChordSign(
                      note: rootName,
                      suffix: chordSuffix(chord.quality),
                      spoken: chordSymbol(chord, rootName, names),
                      style: noteStyle,
                    ),
                  // The chord written out: Si Re Fa♯. Its root's frequency
                  // would mislead, so the hertz are only for a note alone.
                  if (chord != null && !inProgression)
                    // In Chord mode each note with its role in the chord
                    // under it: Do Mi Sol Si♭ over 1 3 5 ♭7.
                    _ChordTones(
                      notes: _chordNotes(chord, drone.rootLetter, names),
                      roles: ['1', ...chord.quality.intervals],
                      style: muted,
                    )
                  else if (chord != null)
                    Text(
                      _chordNotes(chord, drone.rootLetter, names).join(' '),
                      textAlign: TextAlign.center,
                      style: muted,
                    )
                  else
                    Text(
                      l10n.frequencyHz(decimalText(l10n, drone.frequency)),
                      style: muted,
                    ),
                ],
              ),
            ),
            if (inProgression) ...[
              // Which progression: "Blues in Fa". A progression named by its
              // numerals shows only the key ("Do minore"): the numerals are
              // in the bars just below.
              Text(
                hubKeyLine(l10n, drone, names),
                textAlign: TextAlign.center,
                style: muted,
              ),
              const SizedBox(height: 6),
              _BarGrid(
                numerals: [for (final s in drone.progression.steps) s.numeral],
                current: drone.step,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The notes of a chord with their roles under them, in columns: Do Mi Sol
/// Si♭ over 1 3 5 ♭7. The screen reader hears the notes only, as before:
/// the chord sign already says what they are.
class _ChordTones extends StatelessWidget {
  const _ChordTones({
    required this.notes,
    required this.roles,
    required this.style,
  });

  final List<String> notes;
  final List<String> roles;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: notes.join(' '),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, note) in notes.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                children: [
                  Text(note, style: style),
                  Text(
                    roles[i],
                    style: style?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// What the hub says about the chord, changing softly: the new one rises
/// from a little smaller as the old one fades, in the time the ring takes
/// to light it. With "remove animations" on, it simply changes.
class _SoftChange extends StatelessWidget {
  const _SoftChange({required this.id, required this.child});

  /// What changes it: the chord as written.
  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSwitcher(
      duration: CrossFadePaint.duration,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      // The screen reader hears only the chord coming in.
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.center,
        children: [
          for (final p in previous) ExcludeSemantics(child: p),
          ?current,
        ],
      ),
      // Heard at once, even while it is still faint: the screen reader
      // must not keep saying the chord before.
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        alwaysIncludeSemantics: true,
        child: ScaleTransition(
          scale: Tween(begin: 0.94, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(id), child: child),
    );
  }
}

/// The whole progression in Roman numerals, in rows of four bars as a lead
/// sheet is written (twelve-bar blues as three phrases of four), the bar
/// playing in the ink of the text and bold: where you are, and what comes.
/// Every row in the same muted ink, so that only the bar playing stands out.
class _BarGrid extends StatelessWidget {
  const _BarGrid({required this.numerals, required this.current});

  static const perRow = 4;

  final List<String> numerals;
  final int current;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final playing = muted?.copyWith(
      color: theme.colorScheme.onSurface,
      fontWeight: FontWeight.w700,
    );
    final rows = <Widget>[];
    for (var from = 0; from < numerals.length; from += perRow) {
      final to = math.min(from + perRow, numerals.length);
      rows.add(
        Text.rich(
          TextSpan(
            children: [
              for (var i = from; i < to; i++) ...[
                if (i > from) const TextSpan(text: '–'),
                TextSpan(
                  text: numerals[i],
                  style: i == current ? playing : null,
                ),
              ],
            ],
          ),
          textAlign: TextAlign.center,
          style: muted,
        ),
      );
    }
    // Heard as "Bar 6 of 12": the numerals read aloud letter by letter
    // would say nothing, and the chord is already said above.
    return Semantics(
      label: l10n.barOfBars(current + 1, numerals.length),
      excludeSemantics: true,
      child: Column(mainAxisSize: MainAxisSize.min, children: rows),
    );
  }
}

/// A chord in the hub, as a lead sheet writes it: the root in the size of
/// every dial's value, what kind of chord raised beside it in the size of a
/// headline ("Re−7", "Mi♭Δ7"). Read aloud in words: "Re minore 7" would be
/// lost on a screen reader as "Re minus 7".
class _ChordSign extends StatelessWidget {
  const _ChordSign({
    required this.note,
    required this.suffix,
    required this.spoken,
    required this.style,
  });

  final String note;
  final String suffix;
  final String spoken;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final suffixStyle = theme.textTheme.headlineSmall?.copyWith(
      fontWeight: FontWeight.w700,
      color: style?.color,
    );
    // As wide as the raised sign, measured as it will be drawn.
    final reserve = suffix.isEmpty
        ? 0.0
        : (TextPainter(
                text: TextSpan(text: suffix, style: suffixStyle),
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
              )..layout()).width +
              1;
    return Semantics(
      label: spoken,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The root stays on the axis of the lines below, whatever chord
          // it carries: Re, Re−7 and Re7 all start their root in the same
          // place. An empty space as wide as the sign on the left keeps it
          // centred, and keeps the sign inside the width the hub measures.
          SizedBox(width: reserve),
          Text(note, style: style),
          if (suffix.isNotEmpty)
            // Down to the height of the root's capitals, from the top of its
            // line, which leaves room for accents above them.
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 1),
              child: Text(suffix, style: suffixStyle),
            ),
        ],
      ),
    );
  }
}

/// Chord (the note alone being one of them) or Progression, full width, as
/// tall as the other sections' first row.
class _VoicingSwitch extends StatelessWidget {
  const _VoicingSwitch({required this.drone});

  final DroneController drone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final progression = drone.voicing == DroneVoicing.progression;
    // A field like the metronome's and the tuner's first row.
    return Builder(
      builder: (field) => LabeledField(
        key: const Key('voicingMenu'),
        label: l10n.voicingLabel,
        value: progression ? l10n.progressionLabel : l10n.chordLabel,
        onTap: () async {
          final p = await showChoiceMenu<bool>(
            anchor: field,
            selected: progression,
            choices: [
              Choice(
                value: false,
                title: l10n.chordLabel,
                subtitle: l10n.voicingChordHint,
              ),
              Choice(
                value: true,
                title: l10n.progressionLabel,
                subtitle: l10n.voicingProgressionHint,
              ),
            ],
          );
          if (p == null) return;
          // Back from a progression, the note alone or the chord last chosen.
          drone.setVoicing(p ? DroneVoicing.progression : drone.chordVoicing);
        },
      ),
    );
  }
}

/// The tempo Harmony plays at, which is the metronome's: "♩ = 80". A touch
/// opens the same sheet as the metronome's pencil, so the sound changes once,
/// on OK, and not at every step of the way.
class _TempoField extends StatelessWidget {
  const _TempoField();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final metronome = AudioScope.of(context).metronome;
    final style = Theme.of(context).textTheme.bodyLarge;
    return ListenableBuilder(
      listenable: metronome,
      builder: (context, _) => LabeledField(
        key: const Key('harmonyTempo'),
        label: l10n.tempoLabel,
        // Heard as "Tempo, 80 BPM".
        value: l10n.bpmValue('${metronome.bpm}'),
        // The note comes from the music font, taller than the text: the line
        // keeps the height of the text, so the field matches the one beside it.
        display: Text(
          '${metronome.signature.beatUnit.symbol} = ${metronome.bpm}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
          strutStyle: StrutStyle.fromTextStyle(style!, forceStrutHeight: true),
        ),
        onTap: () => showTempoDialog(context, metronome),
      ),
    );
  }
}

/// What the chord menu offers: the note alone, or a chord built on it.
typedef _ChordChoice = ({DroneVoicing voicing, ChordQuality? quality});

/// Which chord (the note alone first) or which progression; the button for
/// the sound options beside it, and before a progression the example songs.
class _ChordMenu extends StatelessWidget {
  const _ChordMenu({required this.drone});

  final DroneController drone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const _ChordChoice alone = (voicing: DroneVoicing.root, quality: null);
    final _ChordChoice current = drone.voicing == DroneVoicing.chord
        ? (voicing: DroneVoicing.chord, quality: drone.chord)
        : alone;
    final inProgression = drone.voicing == DroneVoicing.progression;
    return Row(
      children: [
        // The example songs set the key, the progression and the tempo:
        // in sight beside the progressions, not inside the options.
        if (inProgression)
          RowIconButton(
            key: const Key('songsButton'),
            icon: Icons.library_music_outlined,
            tooltip: l10n.songsTitle,
            leads: true,
            onPressed: () => showSongsSheet(context),
          ),
        Expanded(
          // The field shows just the name once chosen (the song would not
          // fit); the menu lists it with its note under it.
          child: Builder(
            builder: (field) => inProgression
                ? LabeledField(
                    key: const Key('progressionMenu'),
                    label: l10n.progressionLabel,
                    // The switch above already names it.
                    showLabel: false,
                    value: progressionName(l10n, drone.progression),
                    onTap: () async {
                      final p = await showChoiceMenu(
                        anchor: field,
                        selected: drone.progression,
                        choices: [
                          for (final p in Progression.values)
                            Choice(
                              value: p,
                              title: progressionName(l10n, p),
                              subtitle: progressionNote(l10n, p),
                              section: progressionSectionName(l10n, p.section),
                            ),
                        ],
                      );
                      if (p != null) drone.setProgression(p);
                    },
                  )
                : LabeledField(
                    key: const Key('chordMenu'),
                    label: l10n.chordLabel,
                    // The switch above already names it.
                    showLabel: false,
                    value: current.quality == null
                        ? l10n.noteAlone
                        : chordName(l10n, current.quality!),
                    onTap: () async {
                      final c = await showChoiceMenu<_ChordChoice>(
                        anchor: field,
                        selected: current,
                        choices: [
                          Choice(value: alone, title: l10n.noteAlone),
                          for (final q in ChordQuality.values)
                            Choice(
                              value: (voicing: DroneVoicing.chord, quality: q),
                              title: chordName(l10n, q),
                            ),
                        ],
                      );
                      if (c == null) return;
                      // One change: the chord alone would strike the note
                      // again from the top, and the hand-over to the chord
                      // begun during that start would be lost.
                      drone.applyAll(() {
                        if (c.quality case final q?) drone.setChord(q);
                        drone.setVoicing(c.voicing);
                      });
                    },
                  ),
          ),
        ),
        _StyleButton(drone: drone),
      ],
    );
  }
}

/// The lines of the style menu: the four ways the piano plays, at the
/// metronome's tempo, then the held tone and, apart, the legend.
enum _StyleLine {
  held(DroneStyle.held),
  beat(DroneStyle.beat),
  arpeggio(DroneStyle.arpeggio),
  walking(DroneStyle.walking),
  tone(null),
  legend(null);

  const _StyleLine(this.piano);

  /// The style of the piano, null for the held tone and the legend.
  final DroneStyle? piano;

  /// The line of what Harmony plays now.
  static _StyleLine of(DroneController drone) =>
      drone.usesPiano ? values.firstWhere((l) => l.piano == drone.style) : tone;
}

/// The picture of a line: the piano's chord written as in a score (whole
/// notes held a bar, quarter notes on every beat, quarter notes one after
/// the other for the arpeggio), footprints for the walking bass, a wave for
/// the held tone.
Widget _styleIcon(_StyleLine line) => switch (line) {
  _StyleLine.held => const StyleIcon(StyleGlyph.heldChord),
  _StyleLine.beat => const StyleIcon(StyleGlyph.struckChord),
  _StyleLine.arpeggio => const StyleIcon(StyleGlyph.arpeggio),
  _StyleLine.walking => const StyleIcon(StyleGlyph.footprints),
  _StyleLine.tone => const StyleIcon(StyleGlyph.wave),
  _StyleLine.legend => const Icon(Icons.info_outline),
};

String _styleName(AppLocalizations l10n, _StyleLine line) => switch (line) {
  _StyleLine.held => l10n.styleHeld,
  _StyleLine.beat => l10n.styleBeat,
  _StyleLine.arpeggio => l10n.styleArpeggio,
  _StyleLine.walking => l10n.styleWalking,
  _StyleLine.tone => l10n.continuousToneTitle,
  _StyleLine.legend => l10n.legendButton,
};

/// The button at the end of the chord row: the picture of the style
/// playing, so that it is in sight, and under it the menu of the styles.
/// The screen reader hears its name ("Style: Walking bass").
class _StyleButton extends StatelessWidget {
  const _StyleButton({required this.drone});

  final DroneController drone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final metronome = AudioScope.of(context).metronome;
    final current = _StyleLine.of(drone);
    return Builder(
      builder: (button) => RowIconButton(
        key: const Key('styleButton'),
        picture: _styleIcon(current),
        tooltip: l10n.styleButton(_styleName(l10n, current)),
        onPressed: () async {
          // The piano keeps the metronome's time, wherever it is set: said
          // over its four styles.
          final tempo = l10n.styleTempo(
            '${metronome.signature.beatUnit.symbol} = ${metronome.bpm}',
            metronome.signature.label,
          );
          final line = await showChoiceMenu<_StyleLine>(
            anchor: button,
            selected: current,
            choices: [
              for (final l in _StyleLine.values)
                if (l.piano == null || drone.hasPiano)
                  Choice(
                    value: l,
                    title: _styleName(l10n, l),
                    subtitle: l == _StyleLine.tone
                        ? l10n.continuousToneSubtitle
                        : null,
                    leading: _styleIcon(l),
                    section: l.piano != null ? tempo : null,
                    // The held tone after the piano, the legend after all.
                    divided:
                        l == _StyleLine.legend ||
                        (l == _StyleLine.tone && drone.hasPiano),
                  ),
            ],
          );
          if (line == null) return;
          if (line == _StyleLine.legend) {
            if (context.mounted) unawaited(showKeySheet(context));
            return;
          }
          if (line.piano case final piano?) drone.setStyle(piano);
          drone.setContinuous(line == _StyleLine.tone);
        },
      ),
    );
  }
}

/// The notes of [chord], root first, spelled by thirds from the letter of the
/// root: C E G, D♭ F A♭.
List<String> _chordNotes(DroneChord chord, int rootLetter, NoteNames names) => [
  spell(chord.root, rootLetter, names),
  for (final (i, s) in chord.quality.semitones.indexed)
    spell(
      (chord.root + s) % 12,
      (rootLetter + chord.quality.letterSteps[i]) % 7,
      names,
    ),
];

/// The picture of a piano style, the same as in the style menu: what the
/// example songs show beside the style they set.
Widget styleIconOf(DroneStyle style) =>
    _styleIcon(_StyleLine.values.firstWhere((l) => l.piano == style));

/// The name of a piano style, as in the style menu.
String styleNameOf(AppLocalizations l10n, DroneStyle style) =>
    _styleName(l10n, _StyleLine.values.firstWhere((l) => l.piano == style));
