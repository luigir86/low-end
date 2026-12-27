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
import '../../widgets/selected.dart';
import '../../widgets/style_icons.dart';
import '../../widgets/touch_gate.dart';
import '../metronome/note_icon.dart';
import '../metronome/tempo_dialog.dart';
import '../songs/song_book.dart';
import '../songs/song_editor.dart';
import '../songs/songs_sheet.dart';
import 'chord_row.dart';
import 'fifths_ring.dart';
import 'harmony.dart';
import 'harmony_controller.dart';
import 'harmony_key_sheets.dart';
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

/// The harmony: the twelve notes as segments of the dial, round the circle of
/// fifths. Touching a segment plays that note and keeps it lit; touching
/// another switches to it; touching the lit one again stops it.
class HarmonyPanel extends StatelessWidget {
  const HarmonyPanel({super.key});

  /// The chord shown in the middle at rest, in Chord mode.
  static const restSignKey = Key('harmonyRestSign');

  @override
  Widget build(BuildContext context) {
    final scope = AudioScope.of(context);
    final harmony = scope.harmony;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // The settings (names, the circle's order) rebuild it all; Harmony's
    // own changes only the parts that show them: the dial, the chord row
    // and the tabs at every bar, the rows under them only when what they
    // show changes (not at every bar of a progression).
    return ListenableBuilder(
      listenable: scope.settings,
      builder: (context, _) {
        final names = scope.settings.noteNames(Localizations.localeOf(context));
        final order = circleOrder(scope.settings.circleLayout);
        Widget onHarmony(Widget Function() build) => ListenableBuilder(
          listenable: harmony,
          builder: (context, _) => build(),
        );
        return DialLayout(
          // It listens to Harmony itself.
          dial: _FifthsDial(harmony: harmony, names: names, order: order),
          upper: _onChange(
            harmony,
            (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Like the metronome's first row: what plays, and the tempo it
                // plays at, the metronome's, so that it can be changed without
                // leaving Harmony; after them how it is played.
                Row(
                  children: [
                    Expanded(flex: 4, child: _VoicingSwitch(harmony: harmony)),
                    const SizedBox(width: rowGap),
                    const Expanded(flex: 3, child: _TempoField()),
                    _StyleButton(harmony: harmony),
                  ],
                ),
                if (harmony.audioFailed)
                  Semantics(
                    liveRegion: true,
                    // In a browser it is almost always a download that
                    // failed.
                    child: Text(
                      kIsWeb ? l10n.audioDownloadFailed : l10n.audioUnavailable,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
              ],
            ),
          ),
          // The bars of the progression, where the Player has its strip; a
          // layer of its own, as its cells change colour at every bar.
          header: RepaintBoundary(
            child: onHarmony(() => ChordRow(harmony: harmony, names: names)),
          ),
          // The menu also offers the song on screen.
          lower: ListenableBuilder(
            listenable: scope.songs,
            builder: (context, _) => _onChange(
              harmony,
              (context) => _ChordMenu(harmony: harmony, songs: scope.songs),
            ),
          ),
          dialOverlay: onHarmony(
            () => _RespellTabs(harmony: harmony, names: names, order: order),
          ),
        );
      },
    );
  }
}

/// Rebuilds [builder] when Harmony changes what the rows under the dial
/// show (what plays, the chord or progression, the style, a failure), not
/// at each bar.
Widget _onChange(HarmonyController harmony, WidgetBuilder builder) =>
    Selected<Object>(
      listenable: harmony,
      select: () => (
        harmony.music,
        _StyleLine.of(harmony),
        harmony.hasPiano,
        harmony.audioFailed,
      ),
      builder: builder,
    );

class _FifthsDial extends StatefulWidget {
  const _FifthsDial({
    required this.harmony,
    required this.names,
    required this.order,
  });

  final HarmonyController harmony;
  final NoteNames names;
  final List<int> order;

  @override
  State<_FifthsDial> createState() => _FifthsDialState();
}

/// The ring's movement, read by [FifthsPainter] as it paints: the two
/// cards of C♯/D♭ or F♯/G♭ trading places.
class _FifthsDialState extends State<_FifthsDial>
    with TickerProviderStateMixin
    implements RingMotion {
  @override
  late final AnimationController swap =
      AnimationController(vsync: this, duration: RingMotion.swapTime, value: 1)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            setState(() => swapping = null);
          }
        });

  @override
  int? swapping;
  @override
  (String, String) swapNames = ('', '');

  /// How each of C♯ and F♯ was written, to see it change.
  Map<int, bool> _flat = const {};

  HarmonyController get harmony => widget.harmony;

  Map<int, bool> _flats() => {
    for (final pc in HarmonyController.respellable)
      pc: harmony.music.spelledFlat(pc),
  };

  @override
  void initState() {
    super.initState();
    _flat = _flats();
    harmony.addListener(_changed);
  }

  @override
  void didUpdateWidget(_FifthsDial old) {
    super.didUpdateWidget(old);
    if (old.harmony != harmony) {
      old.harmony.removeListener(_changed);
      harmony.addListener(_changed);
    }
  }

  @override
  void dispose() {
    harmony.removeListener(_changed);
    swap.dispose();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    final still = MediaQuery.disableAnimationsOf(context);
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
    final harmony = widget.harmony;
    final songs = AudioScope.of(context).songs;
    final names = widget.names;
    final order = widget.order;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    // What is heard: while the progression waits to go to another bar,
    // still the bar playing (the hub counts down to the one coming).
    final playing = harmony.isPlaying ? harmony.heardRoot : null;
    // Stopped, the note a touch on the hub will play: the chord's root has
    // an ivory outline; a progression's tonic has its bronze dot already.
    final selected = harmony.isPlaying
        ? null
        : harmony.music.showsKey
        ? harmony.music.note.pitchClass
        : harmony.rootPitchClass;
    final chosen = harmony.music.showsKey ? null : selected;
    // With a progression the seven notes of the key are lit, its tonic
    // marked by a small bronze dot; the chords it plays are in the hub, in
    // Roman numerals.
    final keyNotes = harmony.music.keyNotes;
    final tonic = harmony.music.showsKey ? harmony.music.note.pitchClass : null;
    // The rest of the chord sounding, in the second ivory: both ivories are
    // for the notes heard now, no other segment takes them.
    final chord = harmony.isPlaying ? harmony.heardTones : const <int>{};
    // The notes that recede into the disc, still there to be touched: with
    // a progression, all but the key's notes and the chord sounding; otherwise,
    // while it sounds, all but those sounding, so that a lit note always
    // means one heard.
    final receding = <int>{
      for (var pc = 0; pc < 12; pc++)
        if (pc != playing &&
            !chord.contains(pc) &&
            (harmony.music.showsKey ? !keyNotes.contains(pc) : playing != null))
          pc,
    };
    // Each note written as the key, the chord heard or the player's choice
    // writes it (HarmonyMusic.circleLetter): the tab of C♯ or F♯ writes
    // them the other way.
    String nameOf(int pc) => spell(pc, harmony.circleLetterOf(pc), names);

    final tabs = {
      for (final pc in order)
        if (harmony.music.canRespell(pc)) pc,
    };
    final swapping = this.swapping;
    if (swapping != null) {
      // The name coming to the front, and the one going behind.
      swapNames = (nameOf(swapping), respellingOf(harmony, names, swapping));
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        // For a frame the dial can get almost no room (for instance while
        // the app rebuilds after a language change): draw nothing then.
        if (size.shortestSide < 120) return const SizedBox.shrink();
        final dial = DialGeometry(size);
        // A touch area per note, as wide as the ring is thick (see TouchGate).
        final key = math.max(48.0, dial.ringWidth);
        return Stack(
          children: [
            Positioned.fill(
              child: CrossFadePaint(
                repaint: swap,
                painter: FifthsPainter(
                  motion: this,
                  tonic: tonic,
                  nameStyle: theme.textTheme.titleMedium!,
                  textScaler: MediaQuery.textScalerOf(context),
                  onActiveFill: LowEndColors.of(context).onActiveFill,
                  order: order,
                  playing: playing,
                  chord: chord,
                  receding: receding,
                  chosen: chosen,
                  tabs: tabs,
                  colors: theme.colorScheme,
                  disc: LowEndColors.of(context).disc,
                  activeFill: LowEndColors.of(context).activeFill,
                  tonicMark: LowEndColors.of(context).pressFill,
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
                // The squares of two neighbours overlap at their corners: a
                // touch there is for the note it falls on.
                child: TouchGate(
                  takes: (at) =>
                      dial.segmentAt(
                        at +
                            dial.ringPoint(i * math.pi / 6) -
                            Offset(key / 2, key / 2),
                        12,
                      ) ==
                      i,
                  child: RepaintBoundary(
                    child: _NoteKey(
                      name: nameOf(order[i]),
                      playing: playing == order[i],
                      chosen: selected == order[i],
                      tonic: tonic == order[i],
                      hidden: swapping == order[i],
                      // A light fill: it takes dark ink.
                      inChord: chord.contains(order[i]),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        harmony.tapNote(order[i]);
                      },
                      // C♯ or D♭, F♯ or G♭: holding the key switches to the
                      // other name, as its tab does (_RespellTabs).
                      respelling: tabs.contains(order[i])
                          ? respellingOf(harmony, names, order[i])
                          : null,
                      onLongPress: () => harmony.toggleSpelling(order[i]),
                    ),
                  ),
                ),
              ),
            // What is sounding, in the hub; large text shrinks to fit.
            // Touching the hub stops the harmony, or plays the last note
            // again, like the metronome's ring.
            Center(
              child: SizedBox.square(
                dimension: dial.hub * 2,
                child: Semantics(
                  container: true,
                  button: true,
                  label: harmony.isPlaying
                      ? l10n.harmonyStop
                      : l10n.playSound(
                          spell(
                            harmony.music.note.pitchClass,
                            harmony.music.keyLetter,
                            names,
                          ),
                        ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        harmony.toggle();
                      },
                      child: Center(
                        child: SizedBox.square(
                          dimension: dial.hub * math.sqrt2,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: dial.hub * math.sqrt2,
                              child: RepaintBoundary(
                                child: ListenableBuilder(
                                  listenable: songs,
                                  builder: (context, _) => _DialCenter(
                                    harmony: harmony,
                                    names: names,
                                    song: songs.playing(harmony.music)?.title,
                                    room: dial.hub * math.sqrt2,
                                  ),
                                ),
                              ),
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

/// The other name of [pc]: D♭ when it is written C♯, and back.
String respellingOf(HarmonyController harmony, NoteNames names, int pc) =>
    spell(pc, harmony.music.respellingLetter(pc), names);

/// The touch areas of the cards that peek out of the ring under C♯ and F♯
/// (painted by [FifthsPainter]): touching one brings it to the front, so
/// the note is written the other way, D♭ or G♭, and plays nothing. Laid over the dial by
/// [DialLayout.dialOverlay], [DialLayout.overlayBleed] taller above and
/// below, since the tabs stick out of the dial's square.
class _RespellTabs extends StatelessWidget {
  const _RespellTabs({
    required this.harmony,
    required this.names,
    required this.order,
  });

  final HarmonyController harmony;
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
              if (harmony.music.canRespell(order[i]))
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
                    label: l10n.writeAs(respellingOf(harmony, names, order[i])),
                    onTap: () => harmony.toggleSpelling(order[i]),
                    excludeSemantics: true,
                    child: GestureDetector(
                      key: ValueKey('respell-${order[i]}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        harmony.toggleSpelling(order[i]);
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

  /// The key's tonic, marked by a bronze dot on the ring.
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
      onTap: onTap,
      onLongPress: respelling == null ? null : onLongPress,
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
  const _DialCenter({
    required this.harmony,
    required this.names,
    required this.song,
    required this.room,
  });

  final HarmonyController harmony;
  final NoteNames names;

  /// How wide the middle is.
  final double room;

  /// The title of the song Harmony plays, or null (see SongBook.playing).
  final String? song;

  @override
  State<_DialCenter> createState() => _DialCenterState();
}

class _DialCenterState extends State<_DialCenter> {
  /// Redraws the countdown, only while there is one.
  Timer? _timer;

  HarmonyController get harmony => widget.harmony;
  NoteNames get names => widget.names;

  void _sync(bool waiting) {
    if (waiting && _timer == null) {
      _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (!mounted) return;
        if (harmony.waitLeft == null) {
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
    final song = harmony.music.showsKey ? widget.song : null;
    // Spelled as in the key: D♯ in C♯ minor, G♭ in D♭.
    final rootName = spell(harmony.rootPitchClass, harmony.rootLetter, names);
    final chord = harmony.currentChord;
    // The chord as a lead sheet writes it ("Sol⁷"), read aloud in words; a
    // note alone by its name.
    final sign = chord != null ? chordSign(chord, rootName) : rootName;
    final spoken = chord != null ? chordSpoken(chord, rootName, names) : null;
    if (!harmony.isPlaying) {
      final line = theme.textTheme.titleMedium?.copyWith(
        color: theme.colorScheme.onSurface,
      );
      // What will be practised over its key, each on a line of its own so
      // that they keep their size: "ii–V–I", "La maggiore"; a song by its
      // title; a giro the player wrote, whose chords are in the bars under
      // the circle, by its key alone.
      final giro = switch (harmony.music.progression) {
        final p? when song == null => progressionShort(l10n, p),
        _ => null,
      };
      final key = keyName(harmony, names);
      // The whole shrinks to fit only with large text or a long name.
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (song != null)
              _SongTitle(song, room: widget.room, lines: 2, style: line),
            if (harmony.music.showsKey)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Semantics(
                  label: giro == null ? key : l10n.keyLine(giro, key),
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      if (giro != null)
                        Text(giro, softWrap: false, style: line),
                      Text(key, softWrap: false, style: line),
                    ],
                  ),
                ),
              )
            else
              // In Chord mode, what will sound, as the other dials show their
              // value at rest ("80 Andante", "0:00 / 3:12").
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  sign,
                  key: HarmonyPanel.restSignKey,
                  softWrap: false,
                  semanticsLabel: spoken,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            Text(
              l10n.harmonyHint,
              textAlign: TextAlign.center,
              softWrap: false,
              style: muted,
            ),
          ],
        ),
      );
    }
    // The note in the ink of the text, as on the other dials: the tab's
    // colour is on the ring.
    final noteStyle = theme.textTheme.displayMedium?.copyWith(
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.onSurface,
    );
    // What is about to come in, small, under the beats to go or the wait.
    final coming = Text(
      sign,
      semanticsLabel: spoken,
      textAlign: TextAlign.center,
      style: theme.textTheme.titleMedium,
    );
    // Waiting for a bar line (the metronome's, or the loop's own while the
    // old one fades): the beats to go, in the muted ink, and under them what
    // is about to come in.
    final left = harmony.waitLeft;
    final beats = harmony.beatsLeft;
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
          coming,
        ],
      );
    }
    // Touched, and not yet heard: the recordings (in a browser the audio
    // engine too) are still being read or downloaded. Something turns, and
    // says what is happening, so that the wait does not look like a fault.
    if (harmony.showsWait) {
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
            coming,
            const SizedBox(height: 4),
            Text(
              kIsWeb && harmony.startsSlowly
                  ? l10n.soundsDownloadingSlowly
                  : l10n.soundsPreparing,
              textAlign: TextAlign.center,
              style: muted,
            ),
          ],
        ),
      );
    }
    final inProgression = harmony.music.voicing == HarmonyVoicing.progression;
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
              id: sign,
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
                      spoken: spoken!,
                      style: noteStyle,
                    ),
                  // The chord written out: Si Re Fa♯. Its root's frequency
                  // would mislead, so the hertz are only for a note alone.
                  if (chord != null && !inProgression)
                    // In Chord mode each note with its role in the chord
                    // under it: Do Mi Sol Si♭ over 1 3 5 ♭7.
                    _ChordTones(
                      notes: _chordNotes(chord, harmony.rootLetter, names),
                      roles: ['1', ...chord.quality.intervals],
                      style: muted,
                    )
                  else if (chord != null)
                    Text(
                      _chordNotes(chord, harmony.rootLetter, names).join(' '),
                      textAlign: TextAlign.center,
                      style: muted,
                    )
                  else
                    Text(
                      l10n.frequencyHz(decimalText(l10n, harmony.frequency)),
                      style: muted,
                    ),
                ],
              ),
            ),
            if (song != null)
              // The title alone, whole if it can be: the circle marks the key.
              _SongTitle(
                song,
                spoken: '$song · ${keyName(harmony, names)}',
                room: widget.room,
                style: muted,
              )
            else if (inProgression) ...[
              // Which progression: "Blues in Fa". A progression named by its
              // numerals shows only the key ("Do minore"): the numerals are
              // in the bars under the circle (see [ChordRow]).
              Text(
                hubKeyLine(l10n, harmony, names),
                textAlign: TextAlign.center,
                style: muted,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The title of a song in the middle of the dial, on one line or, where there
/// is room, two ([lines]). As wide as the middle ([room]) and no more, a long
/// one ending in "…": the player chose how long it is, and it must not shrink
/// what is beside it.
class _SongTitle extends StatelessWidget {
  const _SongTitle(
    this.title, {
    this.spoken,
    required this.room,
    this.lines = 1,
    this.style,
  });

  final String title;

  /// What a screen reader says, if more than the title.
  final String? spoken;
  final double room;
  final int lines;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.textScalerOf(context).scale(room),
    ),
    child: Text(
      title,
      semanticsLabel: spoken,
      maxLines: lines,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: style,
    ),
  );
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

/// Chord (the note alone being one of them) or Progression, as tall as the
/// other sections' first row.
class _VoicingSwitch extends StatelessWidget {
  const _VoicingSwitch({required this.harmony});

  final HarmonyController harmony;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final progression = harmony.music.voicing == HarmonyVoicing.progression;
    // A field like the metronome's and the tuner's first row.
    return Builder(
      builder: (field) => LabeledField(
        key: const Key('voicingMenu'),
        label: l10n.voicingLabel,
        value: progression ? l10n.progressionLabel : l10n.chordLabel,
        fitValue: true,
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
          harmony.setVoicing(
            p ? HarmonyVoicing.progression : harmony.music.chordVoicing,
          );
        },
      ),
    );
  }
}

/// The tempo Harmony plays at, which is the metronome's: "♩ = 80". A touch
/// opens a sheet to type it or choose one, so the sound changes once,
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
        typed: true,
        label: l10n.tempoLabel,
        // Heard as "Tempo, 80 BPM".
        value: l10n.bpmValue('${metronome.bpm}'),
        // The note comes from the music font, taller than the text: the line
        // keeps the height of the text, so the field matches the one beside it.
        display: NoteText(
          '${metronome.signature.beatUnit.symbol} = ${metronome.bpm}',
          maxLines: 1,
          style: style,
          strutStyle: StrutStyle.fromTextStyle(style!, forceStrutHeight: true),
        ),
        fitValue: true,
        onTap: () => showTempoDialog(context, metronome),
      ),
    );
  }
}

/// What the chord menu offers: the note alone, or a chord built on it.
typedef _ChordChoice = ({HarmonyVoicing voicing, ChordQuality? quality});

/// Which chord (the note alone first) or which progression; a progression has
/// the songs before it, and after it the pencil that writes one.
class _ChordMenu extends StatelessWidget {
  const _ChordMenu({required this.harmony, required this.songs});

  final HarmonyController harmony;
  final SongBook songs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const _ChordChoice alone = (voicing: HarmonyVoicing.root, quality: null);
    final _ChordChoice current = harmony.music.voicing == HarmonyVoicing.chord
        ? (voicing: HarmonyVoicing.chord, quality: harmony.music.chord)
        : alone;
    final inProgression = harmony.music.voicing == HarmonyVoicing.progression;
    return Row(
      children: [
        // The songs set the key, the progression and the tempo: in sight
        // beside the progressions, not inside the options.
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
                    // A name shrinks rather than being cut. A song of the
                    // player's own by its title; numerals of no song end in
                    // "…", they are in the bars.
                    value: switch (harmony.music.progression) {
                      final p? => progressionName(l10n, p),
                      null =>
                        songs.ownPlaying(harmony.music)?.title ??
                            giroName(l10n, harmony.music.giro),
                    },
                    fitValue: harmony.music.progression != null,
                    onTap: () => _chooseProgression(field),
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
                              value: (
                                voicing: HarmonyVoicing.chord,
                                quality: q,
                              ),
                              title: chordName(l10n, q),
                            ),
                        ],
                      );
                      if (c == null) return;
                      // One change: the chord alone would strike the note
                      // again from the top, and the hand-over to the chord
                      // begun during that start would be lost.
                      harmony.applyAll(() {
                        if (c.quality case final q?) harmony.setChord(q);
                        harmony.setVoicing(c.voicing);
                      });
                    },
                  ),
          ),
        ),
        if (inProgression)
          RowIconButton(
            key: const Key('editSongButton'),
            icon: Icons.edit_outlined,
            // From anything but a song of the player's own a new one starts.
            tooltip: songs.ownPlaying(harmony.music) == null
                ? l10n.songFromThis
                : l10n.songEdit,
            onPressed: () => openSongEditor(Navigator.of(context)),
          ),
      ],
    );
  }

  /// The menu of the progressions, and after them that of the player's song
  /// on screen, when it is none of them: chosen another, it is one touch
  /// away in the songs.
  Future<void> _chooseProgression(BuildContext field) async {
    final l10n = AppLocalizations.of(field);
    final own = songs.ownPlaying(harmony.music);
    final giro = await showChoiceMenu<Giro>(
      anchor: field,
      selected: harmony.music.giro,
      choices: [
        for (final p in Progression.values)
          Choice(
            value: p.giro,
            title: progressionName(l10n, p),
            subtitle: progressionNote(l10n, p),
            section: progressionSectionName(l10n, p.section),
          ),
        if (own != null && Progression.of(own.giro) == null)
          Choice(
            value: own.giro,
            title: own.title,
            subtitle: giroName(l10n, own.giro),
            section: l10n.songOpen,
          ),
      ],
    );
    if (giro == null || giro == harmony.music.giro) return;
    songs.leave();
    harmony.setGiro(giro);
  }
}

/// The lines of the style menu: the four ways the piano plays, at the
/// metronome's tempo, then the held tone and, apart, the legend.
enum _StyleLine {
  held(HarmonyStyle.held),
  beat(HarmonyStyle.beat),
  arpeggio(HarmonyStyle.arpeggio),
  walking(HarmonyStyle.walking),
  tone(null),
  legend(null);

  const _StyleLine(this.piano);

  /// The style of the piano, null for the held tone and the legend.
  final HarmonyStyle? piano;

  /// The line of what Harmony plays now.
  static _StyleLine of(HarmonyController harmony) => harmony.usesPiano
      ? values.firstWhere((l) => l.piano == harmony.style)
      : tone;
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

/// The button beside the tempo, in both modes: the picture of the style
/// playing, so that it is in sight, and under it the menu of the styles.
/// The screen reader hears its name ("Style: Walking bass").
class _StyleButton extends StatelessWidget {
  const _StyleButton({required this.harmony});

  final HarmonyController harmony;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final metronome = AudioScope.of(context).metronome;
    final current = _StyleLine.of(harmony);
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
                if (l.piano == null || harmony.hasPiano)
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
                        (l == _StyleLine.tone && harmony.hasPiano),
                  ),
            ],
          );
          if (line == null) return;
          if (line == _StyleLine.legend) {
            if (context.mounted) unawaited(showKeySheet(context));
            return;
          }
          if (line.piano case final piano?) harmony.setStyle(piano);
          harmony.setContinuous(line == _StyleLine.tone);
        },
      ),
    );
  }
}

/// The notes of [chord], root first, spelled by thirds from the letter of the
/// root (HarmonyMusic.spelledChord): C E G, D♭ F A♭.
List<String> _chordNotes(HarmonyChord chord, int rootLetter, NoteNames names) =>
    [
      for (final n in HarmonyMusic.spelledChord(chord, rootLetter))
        spell(n.pitchClass, n.letter, names),
    ];

/// The picture of a piano style, the same as in the style menu: what the
/// example songs show beside the style they set.
Widget styleIconOf(HarmonyStyle style) =>
    _styleIcon(_StyleLine.values.firstWhere((l) => l.piano == style));

/// The name of a piano style, as in the style menu.
String styleNameOf(AppLocalizations l10n, HarmonyStyle style) =>
    _styleName(l10n, _StyleLine.values.firstWhere((l) => l.piano == style));
