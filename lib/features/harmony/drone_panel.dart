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

/// PREVIEW ONLY: A today, B fewer colours, C B without the second spelling.
String debugColours = 'A';

/// PREVIEW ONLY: the card behind, as a fraction of the radius.
double debugStrip = 0.085;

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
        );
      },
    );
  }
}

class _FifthsDial extends StatelessWidget {
  const _FifthsDial({
    required this.drone,
    required this.names,
    required this.order,
  });

  final DroneController drone;
  final NoteNames names;
  final List<int> order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final playing = drone.isPlaying ? drone.rootPitchClass : null;
    // Stopped, the note a touch on the hub will play (the key's tonic in a
    // progression) keeps a bronze outline, so the ring says what comes.
    final chosen = drone.isPlaying
        ? null
        : drone.showsKey
        ? drone.note.pitchClass
        : drone.rootPitchClass;
    // The Roman numerals of the progression by the note the chords stand
    // on: those notes are lit.
    final degrees = drone.degreeLabels;
    // On the circle, the seven degrees of the key, always the same: the
    // map of the key. Which of them the progression uses is what lights up.
    final scaleDegrees = drone.scaleDegrees;
    // With a progression, those notes are lit and the rest of the key a
    // little less; the chord sounding is outlined, its other notes tinted
    // towards sand. Without one, the rest of the chord is sand.
    final tonic = drone.showsKey ? drone.note.pitchClass : null;
    final keyNotes = drone.keyNotes;
    final others = drone.isPlaying ? drone.chordTones : const <int>{};
    final chord = drone.showsKey ? const <int>{} : others;
    final tinted = drone.showsKey ? others : const <int>{};
    // Everything sounding has an ivory edge, the root too: an edge means
    // heard now.
    final outlined = playing == null ? const <int>{} : {playing, ...others};
    // The notes that recede into the disc, still there to be touched: with
    // a progression, all but its roots and the chord sounding (the rest of
    // the key a step lighter); otherwise, while it sounds, all but those
    // sounding, so that a lit note always means one heard.
    final receding = <int>{
      for (var pc = 0; pc < 12; pc++)
        if (drone.showsKey
            ? !degrees.containsKey(pc) && pc != playing && !tinted.contains(pc)
            : playing != null && pc != playing && !chord.contains(pc))
          pc,
    };
    // In Chord mode, what each note sounding is in the chord: 3, 5, ♭7.
    final sounding = drone.isPlaying ? drone.currentChord : null;
    final intervals = drone.showsKey || sounding == null
        ? const <int, String>{}
        : {
            for (final (i, name) in sounding.quality.intervals.indexed)
              (sounding.root + sounding.quality.semitones[i]) % 12: name,
          };
    // A note in the key is written as the key writes it (C♭ in G♭ major);
    // one out of the key but in the chord sounding, as the chord writes it
    // in the hub (D♯ in B7, G♭ in A♭7); the others as chosen, and a hold on
    // C♯ or F♯ writes them the other way.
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

    bool canRespell(int pc) =>
        DroneController.respellable.contains(pc) &&
        (drone.keyLetterOf(pc) == null || pc == tonic);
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
                painter: _FifthsPainter(
                  backCards: debugColours == 'D'
                      ? {
                          for (final pc in order)
                            if (canRespell(pc)) pc,
                        }
                      : const {},
                  order: order,
                  playing: playing,
                  chord: chord,
                  tinted: tinted,
                  inKey: keyNotes,
                  outlined: outlined,
                  receding: receding,
                  chosen: chosen,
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
                  // From the key's centre outwards, one radius long: the
                  // name and its role keep fixed places along it.
                  outward:
                      Offset(
                        math.sin(i * math.pi / 6),
                        -math.cos(i * math.pi / 6),
                      ) *
                      dial.radius,
                  name: nameOf(order[i], flat: drone.spelledFlat(order[i])),
                  playing: playing == order[i],
                  chosen: chosen == order[i],
                  // Tinted or sand, it takes dark ink.
                  inChord:
                      chord.contains(order[i]) || tinted.contains(order[i]),
                  degree: null,
                  interval: null,
                  // Touching the numeral says what the degree is, with the
                  // chords of the progression on that note marked.
                  onDegreeTap: (_) =>
                      showKeySheet(context, numeral: degrees[order[i]]),
                  receding: receding.contains(order[i]),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    drone.tapNote(order[i]);
                  },
                  // C♯ or D♭, F♯ or G♭: the other name is written small
                  // under it, and holding the key switches to it, with the
                  // chords of its key.
                  respelling: canRespell(order[i])
                      ? Note(
                          order[i],
                          drone.octave,
                        ).name(names, flat: !drone.spelledFlat(order[i]))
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

/// The colours of the ring's segments, shared with the legend.
abstract final class RingShades {
  /// A note that recedes into the disc.
  static Color receded(ColorScheme colors, Color disc) =>
      Color.lerp(disc, colors.surface, 0.6)!;

  /// A note of the key that no chord of the progression stands on: a step
  /// lighter than the notes out of the key.
  static Color inKey(ColorScheme colors, Color disc) =>
      Color.lerp(receded(colors, disc), colors.outlineVariant, 0.7)!;

  /// A note of the chord sounding in a progression, other than its root:
  /// most of the way to sand, light enough for dark ink (4.9:1).
  static Color chordTone(ColorScheme colors) =>
      Color.lerp(colors.outlineVariant, colors.secondary, 0.75)!;

  /// The width of the ivory edge of the notes sounding.
  static const edge = 3.0;
}

/// The ring of twelve segments: the root playing lit, the rest of a chord
/// in a second colour, all of it edged in ivory. The Roman numerals of a
/// progression are written on the keys themselves ([_NoteKey]), not
/// painted here.
class _FifthsPainter extends CustomPainter {
  _FifthsPainter({
    this.backCards = const {},
    required this.order,
    required this.playing,
    required this.chord,
    required this.tinted,
    required this.inKey,
    required this.outlined,
    required this.receding,
    required this.chosen,
    required this.colors,
    required this.disc,
    required this.activeFill,
  });

  final List<int> order;
  final int? playing;
  final Set<int> chord;

  /// The other notes of the chord sounding in a progression, tinted.
  final Set<int> tinted;

  /// The key's notes, a step lighter when they recede.
  final Set<int> inKey;

  /// The notes sounding, edged in ivory.
  final Set<int> outlined;

  /// The notes that recede into the disc (still there to be touched).
  final Set<int> receding;

  /// The note outlined while nothing sounds, or null.
  final int? chosen;
  final ColorScheme colors;
  final Color disc;
  final Color activeFill;
  final Set<int> backCards;

  @override
  void paint(Canvas canvas, Size size) {
    final dial = DialGeometry(size);
    const step = math.pi / 6;
    for (var i = 0; i < 12; i++) {
      final pc = order[i];
      final lit = playing == pc;
      final inChord = chord.contains(pc);
      final recedes = receding.contains(pc);
      final start = i * step - step / 2 + DialGeometry.gap / 2;
      const sweep = step - DialGeometry.gap;
      final back = backCards.contains(pc);
      final strip = dial.radius * debugStrip;
      final front = back ? dial.ringOuter - strip : dial.ringOuter;
      if (back) {
        dial.paintSegment(
          canvas,
          startAngle: start,
          sweep: sweep,
          inner: front - 6,
          color: Color.lerp(disc, colors.outlineVariant, 0.55)!,
          border: colors.outline,
        );
      }
      dial.paintSegment(
        outer: front,
        canvas,
        startAngle: start,
        sweep: sweep,
        color: lit
            ? activeFill
            : inChord
            ? colors.secondary
            : tinted.contains(pc)
            ? (debugColours == 'A'
                  ? RingShades.chordTone(colors)
                  : colors.secondary)
            : recedes
            ? inKey.contains(pc) && debugColours == 'A'
                  ? RingShades.inKey(colors, disc)
                  : RingShades.receded(colors, disc)
            : colors.outlineVariant,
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
          outer: front - w / 2,
        );
      }
      if (pc == chosen) {
        // Inside the edge, so the gap to the neighbours stays.
        dial.paintSegment(
          canvas,
          startAngle: start,
          sweep: sweep,
          color: activeFill,
          stroke: 3.5,
          inner: dial.ringInner + 2,
          outer: front - 2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_FifthsPainter old) =>
      !listEquals(old.order, order) ||
      old.playing != playing ||
      old.chosen != chosen ||
      !setEquals(old.chord, chord) ||
      !setEquals(old.tinted, tinted) ||
      !setEquals(old.inKey, inKey) ||
      !setEquals(old.outlined, outlined) ||
      !setEquals(old.receding, receding) ||
      old.colors != colors ||
      old.disc != disc ||
      old.activeFill != activeFill;
}

/// The touch area and label of one segment; the segment itself is painted
/// by [_FifthsPainter].
class _NoteKey extends StatelessWidget {
  const _NoteKey({
    required this.outward,
    required this.name,
    required this.playing,
    required this.chosen,
    required this.inChord,
    required this.degree,
    required this.interval,
    required this.onDegreeTap,
    required this.receding,
    required this.onTap,
    required this.respelling,
    required this.onLongPress,
  });

  final String name;
  final bool playing;

  /// Outlined while nothing sounds: what a touch on the hub plays.
  final bool chosen;

  /// The note recedes: out of the key shown, or not sounding while others
  /// do.
  final bool receding;

  /// Sounding as part of the chord built on the note playing.
  final bool inChord;
  final VoidCallback onTap;

  /// The degree of the key on this note ("V", "viiø"), or null.
  final String? degree;

  /// In Chord mode, what the note is in the chord sounding ("♭7"), or null.
  final String? interval;

  /// Called with the numeral when it is touched, rather than the note.
  final void Function(String numeral) onDegreeTap;

  /// The other way to write the note (D♭ for C♯), or null if there is none.
  final String? respelling;
  final VoidCallback onLongPress;

  /// From the key's centre outwards, as long as the dial's radius.
  final Offset outward;

  /// Where the name sits, as a fraction of the radius: always there, in the
  /// outer part of the segment, so the names never move.
  static const nameAt = 0.865;

  /// Where the role sits (numeral, interval, or the other spelling): always
  /// there, in the inner part of the segment.
  static const roleAt = 0.715;

  /// Where the key's centre is (the middle of the ring).
  static const centreAt = (0.64 + 0.97) / 2;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final respelling = this.respelling;
    final ink = playing
        ? LowEndColors.of(context).onActiveFill
        : inChord
        ? colors.onSecondary
        : null;
    // Each label in a fixed slot along the radius, as tall as an eighth of
    // the radius; large text shrinks to fit the slot rather than move.
    final slot = outward.distance * 0.135;
    // Where the radius runs sideways (3 and 9 o'clock) the role sits beside
    // the name, so it gets less width: "vi·VI" shrinks rather than touch it.
    final sideways = outward.dx.abs() > outward.dy.abs();
    Widget at(double f, Widget child, {double? width}) => Positioned.fill(
      child: Transform.translate(
        offset: outward * (f - centreAt),
        child: Center(
          child: SizedBox(
            height: slot,
            width: width,
            child: FittedBox(fit: BoxFit.scaleDown, child: child),
          ),
        ),
      ),
    );
    final role = switch ((degree, interval)) {
      (final degree?, _) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onDegreeTap(degree),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            degree,
            style: theme.textTheme.titleSmall?.copyWith(
              height: 1,
              color: ink ?? colors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      (_, final interval?) => Text(
        interval,
        style: theme.textTheme.titleSmall?.copyWith(
          height: 1,
          color: ink ?? colors.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
      _ => null,
    };
    return Semantics(
      button: true,
      selected: playing || chosen,
      // Says what a touch will do, not just the note name.
      label: playing ? l10n.stopSound(name) : l10n.playSound(name),
      onLongPressHint: respelling == null ? null : l10n.writeAs(respelling),
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                onLongPress: respelling == null
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        onLongPress();
                      },
              ),
            ),
            // A note written two ways and with no role keeps both names
            // together in the middle, F♯ over G♭, read the right way up.
            if (role == null && respelling != null && debugColours == 'D') ...[
              at(
                (0.64 + 0.97 - debugStrip) / 2,
                IgnorePointer(
                  child: Text(
                    name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      height: 1,
                      color: ink ?? colors.onSurface,
                      fontWeight: playing ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
              ),
              // The card behind: touching it brings it in front.
              Positioned.fill(
                child: Transform.translate(
                  offset: outward * (0.97 - debugStrip / 2 - centreAt),
                  child: Center(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onLongPress,
                      child: SizedBox(
                        width: 44,
                        height: outward.distance * debugStrip,
                        child: Center(
                          child: FittedBox(
                            child: Text(
                              respelling,
                              style: theme.textTheme.labelMedium?.copyWith(
                                height: 1,
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ] else if (role == null)
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: FittedBox(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color:
                                  ink ??
                                  (receding && debugColours == 'A'
                                      ? colors.onSurfaceVariant
                                      : colors.onSurface),
                              fontWeight:
                                  playing || (chosen && debugColours == 'A')
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                          if (respelling != null && debugColours != 'C')
                            Text(
                              respelling,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color:
                                    ink ??
                                    (debugColours == 'A'
                                        ? colors.onSurfaceVariant
                                        : colors.onSurface),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            else
              at(
                nameAt,
                IgnorePointer(
                  child: Text(
                    name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      height: 1,
                      color:
                          ink ??
                          (receding
                              ? colors.onSurfaceVariant
                              : colors.onSurface),
                      // Bold for the root, and for the note outlined when
                      // stopped, so it stands out by more than colour alone.
                      fontWeight: playing || chosen
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            if (role != null)
              at(
                roleAt,
                role,
                width: sideways ? outward.distance * 0.17 : null,
              ),
          ],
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
                    // In Chord mode each note with its role under it:
                    // Do Mi Sol Si♭ over 1 3 5 ♭7.
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final (i, note) in _chordNotes(
                          chord,
                          drone.rootLetter,
                          names,
                        ).indexed)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(
                              children: [
                                Text(note, style: muted),
                                Text(
                                  i == 0 ? '1' : chord.quality.intervals[i - 1],
                                  style: muted?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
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
