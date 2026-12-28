// A trace of what HarmonyController asks of the piano and the tone, and shows
// on screen, through a set of scripted changes: it must stay byte for byte
// the same as test/harmony_trace.txt, so a change meant to tidy the code
// cannot change what is heard or seen. A change meant to be heard
// regenerates it with --update-goldens.
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/audio/click_output.dart';
import 'package:low_end/audio/loop_transport.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/piano_sound.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/metronome/metronome_controller.dart';
import 'package:low_end/features/metronome/time_signature.dart';

final log = StringBuffer();

class _Piano extends SilentPianoOutput {
  @override
  Future<LoopStart> play({
    required List<PianoChord> chords,
    required PianoStyle style,
    required int bpm,
    required TimeSignature signature,
    required double a4,
    required double volume,
    int phase = 0,
    List<PianoChord?> secondHalves = const [],
    bool fromTheTop = false,
    bool onTheBeat = false,
    bool patient = false,
    bool handOver = false,
    int Function(int bars)? landsOn,
  }) {
    log.writeln(
      '  piano.play $chords ${style.name} $bpm ${signature.label} $a4 '
      '$volume ph=$phase sh=$secondHalves top=$fromTheTop beat=$onTheBeat '
      'patient=$patient handOver=$handOver',
    );
    return super.play(
      chords: chords,
      style: style,
      bpm: bpm,
      signature: signature,
      a4: a4,
      volume: volume,
      phase: phase,
      secondHalves: secondHalves,
      fromTheTop: fromTheTop,
      onTheBeat: onTheBeat,
      patient: patient,
      handOver: handOver,
      landsOn: landsOn,
    );
  }

  @override
  Duration? beginHandOver({required Duration lead, bool letDown = true}) {
    final r = super.beginHandOver(lead: lead, letDown: letDown);
    log.writeln('  piano.beginHandOver lead=$lead letDown=$letDown -> $r');
    return r;
  }

  @override
  void letDownHandOver() {
    log.writeln('  piano.letDownHandOver');
    super.letDownHandOver();
  }

  @override
  void cancelHandOver() {
    log.writeln('  piano.cancelHandOver');
    super.cancelHandOver();
  }

  @override
  Future<void> stop() {
    log.writeln('  piano.stop');
    return super.stop();
  }

  @override
  Future<void> prerender({
    required List<PianoChord> chords,
    required PianoStyle style,
    required int bpm,
    required TimeSignature signature,
    required double a4,
    int phase = 0,
    List<PianoChord?> secondHalves = const [],
  }) {
    log.writeln(
      '  piano.prerender $chords ${style.name} $bpm ${signature.label} $a4 '
      'ph=$phase sh=$secondHalves',
    );
    return super.prerender(
      chords: chords,
      style: style,
      bpm: bpm,
      signature: signature,
      a4: a4,
      phase: phase,
      secondHalves: secondHalves,
    );
  }

  @override
  Future<void> prepare(List<PianoChord> chords, {bool bass = false}) {
    log.writeln('  piano.prepare $chords bass=$bass');
    return super.prepare(chords, bass: bass);
  }
}

class _Tone extends SilentToneOutput {
  @override
  Future<void> play(List<double> f, List<double> g, double v) {
    log.writeln('  tone.play ${f.map((x) => x.toStringAsFixed(2))} $g $v');
    return super.play(f, g, v);
  }

  @override
  Future<void> stop() {
    log.writeln('  tone.stop');
    return super.stop();
  }
}

String shown(HarmonyController d) =>
    'playing=${d.isPlaying} starting=${d.isStarting} step=${d.step} '
    'half=${d.half} heardHalf=${d.heardHalf} leaving=${d.leavingBar} '
    'goingTo=${d.goingToBar} beats=${d.beatsLeft} wait=${d.showsWait} '
    'chord=${d.currentChord?.root}/${d.currentChord?.quality.name} '
    'heard=${d.heardRoot} cont=${d.continuous} start=${d.music.startBar} '
    'style=${d.style.name} prog=${d.music.progression?.name}';

void scenario(String name, {required bool withPiano}) {
  log.writeln('=== $name');
  fakeAsync((async) {
    final metronome = MetronomeController(SilentClickOutput());
    final piano = withPiano ? _Piano() : null;
    final d = HarmonyController(_Tone(), piano: piano, clock: metronome);
    var n = 0;
    d.addListener(() => n++);
    void step(String what, void Function() f) {
      log.writeln('> $what');
      f();
      async.flushMicrotasks();
      log.writeln('  ${shown(d)} notes=$n');
    }

    void run(Duration t) {
      final end = async.elapsed + t;
      while (async.elapsed < end) {
        async.elapse(const Duration(milliseconds: 125));
        log.writeln('  t=${async.elapsed.inMilliseconds} ${shown(d)}');
      }
    }

    _scripts[name]!(d, metronome, step, run);
    step('stop', d.stop);
    run(const Duration(milliseconds: 500));
    d.dispose();
    metronome.dispose();
    async.flushTimers();
  });
}

typedef _Step = void Function(String, void Function());
typedef _Run = void Function(Duration);
final _scripts =
    <
      String,
      void Function(HarmonyController, MetronomeController, _Step, _Run)
    >{
      'progression changes': (d, m, step, run) {
        const s = Duration(seconds: 1);
        step('progression', () => d.setVoicing(HarmonyVoicing.progression));
        step('start', () => d.start());
        run(s * 4);
        step('style held', () => d.setStyle(HarmonyStyle.held));
        run(const Duration(milliseconds: 375));
        step('progression blues', () => d.setProgression(Progression.blues));
        run(s * 5);
        step('goToBar 3', () => d.goToBar(3));
        run(const Duration(milliseconds: 250));
        step('goToBar 5', () => d.goToBar(5));
        run(s * 3);
        step('style walking', () => d.setStyle(HarmonyStyle.walking));
        run(const Duration(milliseconds: 250));
        step('style beat back', () => d.setStyle(HarmonyStyle.beat));
        run(s * 3);
        step('tempo 132', () => m.setBpm(132));
        run(s * 3);
        step('continuous on', () => d.setContinuous(true));
        run(s * 4);
        step('continuous off', () => d.setContinuous(false));
        run(s * 4);
        step('key D', () => d.setPitchClass(2));
        run(const Duration(milliseconds: 250));
        step('stop in hand-over', () => d.stop());
        step('start again', () => d.start());
        run(s * 2);
        step(
          'applyAll song',
          () => d.applyAll(() {
            d
              ..setProgression(Progression.oneSixFourFive)
              ..setStyle(HarmonyStyle.arpeggio)
              ..setPitchClass(7);
            m.setBpm(96);
          }),
        );
        run(s * 4);
        step('startBar 2', () => d.setStartBar(2));
        run(s * 3);
        step('reference 442', () => d.setReferencePitch(442));
        run(s * 2);
      },
      'chord on the beat': (d, m, step, run) {
        const s = Duration(seconds: 1);
        step('chord', () => d.setVoicing(HarmonyVoicing.chord));
        step('preparePiano', () => d.preparePiano());
        run(s);
        step('tap E', () => d.tapNote(4));
        run(s * 2);
        step('tap A', () => d.tapNote(9));
        run(const Duration(milliseconds: 375));
        step('minor', () => d.setChord(ChordQuality.minor));
        run(s * 2);
        step('root voicing', () => d.setVoicing(HarmonyVoicing.root));
        run(s * 2);
        step('style held', () => d.setStyle(HarmonyStyle.held));
        run(s * 2);
        step('signature 3/4', () => m.setSignature(TimeSignature.threeFour));
        run(s * 2);
        step('tap A again stops', () => d.tapNote(9));
        run(s);
      },
      'held tone progression': (d, m, step, run) {
        const s = Duration(seconds: 1);
        step('progression', () => d.setVoicing(HarmonyVoicing.progression));
        step('blues', () => d.setProgression(Progression.blues));
        step('start', () => d.start());
        run(s * 8);
        step('goToBar 4', () => d.goToBar(4));
        run(s * 4);
        step('style held', () => d.setStyle(HarmonyStyle.held));
        run(s * 3);
        step('metronome start', () => m.start());
        run(s * 6);
        step('key F', () => d.setPitchClass(5));
        run(s * 4);
      },
    };

void main() {
  test('the piano, the tone and the screen follow the trace', () {
    scenario('progression changes', withPiano: true);
    scenario('chord on the beat', withPiano: true);
    scenario('held tone progression', withPiano: false);
    final file = File('test/harmony_trace.txt');
    if (autoUpdateGoldenFiles) file.writeAsStringSync(log.toString());
    // Git on Windows may check the file out with CRLF line endings.
    expect(log.toString(), file.readAsStringSync().replaceAll('\r\n', '\n'));
  });
}
