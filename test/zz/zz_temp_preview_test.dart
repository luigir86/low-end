import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/app_navigation.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/click_output.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/temperament.dart';
import 'package:low_end/features/harmony/drone_controller.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/songs/example_song.dart';
import 'package:low_end/widgets/temperament_tag.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/audio/track_files.dart';
import 'package:low_end/audio/track_output.dart';
import 'package:low_end/features/tuner/tuner_tuning.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../material_ui_finders.dart';

Future<ByteData> _f(String p) async =>
    ByteData.sublistView(await File(p).readAsBytes());

Future<void> loadFonts() async {
  for (final (fam, files) in [
    ('Roboto', ['test/fonts/roboto-regular.ttf', 'test/fonts/roboto-bold.ttf', 'test/fonts/roboto-medium.ttf']),
    ('MaterialIcons', ['test/fonts/materialicons-regular.otf']),
    ('Edwin', ['assets/fonts/Edwin-Roman.otf', 'assets/fonts/Edwin-Bold.otf']),
    ('NotoMusic', ['assets/fonts/NotoMusic-Regular.ttf']),
  ]) {
    final l = FontLoader(fam);
    for (final f in files) {
      l.addFont(_f(f));
    }
    await l.load();
  }
}

Future<(AppSettings, FakeMicInput)> openApp(
  WidgetTester tester, {
  String lang = 'it',
  AppSection section = AppSection.tuner,
  double width = 360,
  double height = 760,
  double scale = 1,
  void Function(AppSettings)? setup,
  String ui = 'top',
  bool fix = false,
}) async {
  WidgetsApp.debugAllowBannerOverride = false;
  previewTemperament = Temperament.equal;
  previewStart = 0;
  previewUi = ui;
  previewFixSmall = fix;
  final mic = FakeMicInput();
  SharedPreferences.setMockInitialValues({'seen_guide': true});
  tester.view.physicalSize = Size(width, height) * 3;
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  tester.platformDispatcher.localesTestValue = [Locale(lang)];
  tester.platformDispatcher.localeTestValue = Locale(lang);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final settings = AppSettings()..rememberSection(section);
  setup?.call(settings);
  await tester.pumpWidget(
    LowEndApp(
      toneOutput: SilentToneOutput(),
      clickOutput: SilentClickOutput(),
      pianoOutput: SilentPianoOutput(),
      micInput: mic,
      trackOutput: SilentTrackOutput(),
      trackFiles: FakeTrackFiles(),
      settings: settings,
    ),
  );
  await tester.pumpAndSettle();
  return (settings, mic);
}

Future<void> feed(WidgetTester tester, FakeMicInput mic, double hz) async {
  for (var k = 0; k < 30; k++) {
    final buf = Float64List(1600);
    for (var i = 0; i < buf.length; i++) {
      final t = (k * 1600 + i) / 16000;
      buf[i] = 0.5 * math.sin(2 * math.pi * hz * t);
    }
    mic.add(buf);
    await tester.pump(const Duration(milliseconds: 50));
  }
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> shot(WidgetTester tester, String name) async {
  await expectLater(find.byType(LowEndApp), matchesGoldenFile('out/$name.png'));
}

Future<void> openSettings(WidgetTester tester, {String key = 'referencePitchMenu'}) async {
  await tester.tap(find.tooltip('Impostazioni'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(find.byKey(Key(key)), 200, scrollable: find.byType(Scrollable).first);
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 60));
  await tester.pumpAndSettle();
}

Future<void> stopAll(WidgetTester tester) async {
  final scope = AudioScope.of(tester.element(find.byType(HomeShell)));
  await tester.runAsync(() => scope.tuner.stop());
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  setUpAll(loadFonts);

  testWidgets('00_oggi_impostazioni', (tester) async {
    await openApp(tester);
    await openSettings(tester);
    await shot(tester, '00_oggi_impostazioni');
  });
  testWidgets('00_oggi_accordatore', (tester) async {
    final (_, mic) = await openApp(tester);
    await feed(tester, mic, 329.63);
    await shot(tester, '00_oggi_accordatore');
    await stopAll(tester);
  });
  testWidgets('00_oggi_armonia', (tester) async {
    await openApp(tester, section: AppSection.drone);
    await shot(tester, '00_oggi_armonia');
  });

  void temper(AppSettings s, Temperament t, [int start = 0]) {
    s.setTemperament(t);
    s.setTemperamentStart(start);
  }

  // ---- Impostazioni
  testWidgets('S1_impostazioni_equabile', (tester) async {
    await openApp(tester);
    await openSettings(tester);
    await shot(tester, 'S1_impostazioni_equabile');
  });
  testWidgets('S2_impostazioni_vallotti', (tester) async {
    await openApp(tester, setup: (s) => temper(s, Temperament.vallotti));
    await openSettings(tester);
    await shot(tester, 'S2_impostazioni_vallotti');
  });
  testWidgets('S3_menu_temperamento', (tester) async {
    await openApp(tester, setup: (s) => temper(s, Temperament.vallotti));
    await openSettings(tester);
    await tester.tap(find.byKey(const Key('temperamentMenu')));
    await tester.pumpAndSettle();
    await shot(tester, 'S3_menu_temperamento');
  });
  testWidgets('S4_menu_nota_di_partenza', (tester) async {
    await openApp(tester, setup: (s) => temper(s, Temperament.vallotti));
    await openSettings(tester);
    await tester.tap(find.byKey(const Key('temperamentStartMenu')));
    await tester.pumpAndSettle();
    await shot(tester, 'S4_menu_nota_di_partenza');
  });
  testWidgets('S5_impostazioni_testo_grande', (tester) async {
    await openApp(tester, scale: 1.3, setup: (s) => temper(s, Temperament.vallotti));
    await openSettings(tester, key: 'temperamentMenu');
    await shot(tester, 'S5_impostazioni_testo_grande');
  });
  testWidgets('S6_impostazioni_320dp', (tester) async {
    await openApp(tester, width: 320, height: 640, setup: (s) => temper(s, Temperament.werckmeister3));
    await openSettings(tester, key: 'temperamentStartMenu');
    await shot(tester, 'S6_impostazioni_320dp');
  });

  // ---- Accordatore: lo stesso Do suonato, letto in due temperamenti
  testWidgets('T1_equabile_do_intonato', (tester) async {
    final (_, mic) = await openApp(tester);
    await feed(tester, mic, 261.63);
    await shot(tester, 'T1_equabile_do_intonato');
    await stopAll(tester);
  });
  for (final ui in ['top', 'warn', 'hub', 'cents']) {
    testWidgets('T2_werckmeister_do_equabile_$ui', (tester) async {
      final (_, mic) = await openApp(tester, ui: ui, setup: (s) => temper(s, Temperament.werckmeister3));
      await feed(tester, mic, 261.63);
      await shot(tester, 'T2_werckmeister_do_equabile_$ui');
      await stopAll(tester);
    });
  }
  testWidgets('T3_werckmeister_do_giusto', (tester) async {
    final (_, mic) = await openApp(tester, setup: (s) => temper(s, Temperament.werckmeister3));
    await feed(tester, mic, 261.63 * 1.006799);
    await shot(tester, 'T3_werckmeister_do_giusto');
    await stopAll(tester);
  });
  testWidgets('T4_mesotonico_sol_diesis', (tester) async {
    final (_, mic) = await openApp(tester, setup: (s) => temper(s, Temperament.meantone));
    await feed(tester, mic, 415.30);
    await shot(tester, 'T4_mesotonico_sol_diesis');
    await stopAll(tester);
  });
  testWidgets('T5_pausa_top', (tester) async {
    await openApp(tester, setup: (s) => temper(s, Temperament.werckmeister3));
    final scope = AudioScope.of(tester.element(find.byType(HomeShell)));
    await tester.runAsync(() => scope.tuner.pause());
    await tester.pump(const Duration(seconds: 1));
    await shot(tester, 'T5_pausa_top');
  });
  testWidgets('T6_chitarra_top', (tester) async {
    final (_, mic) = await openApp(tester, setup: (s) {
      temper(s, Temperament.werckmeister3);
      s.setTunerInstrument(TunerTuning.guitar);
    });
    await feed(tester, mic, 110.0);
    await shot(tester, 'T6_chitarra_top');
    await stopAll(tester);
  });

  // ---- Armonia
  Future<void> standByMe(WidgetTester tester) async {
    final scope = AudioScope.of(tester.element(find.byType(HomeShell)));
    final d = scope.drone;
    applySong(exampleSongs.first, drone: d, metronome: scope.metronome);
    await tester.runAsync(() => d.start());
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  Future<void> stopDrone(WidgetTester tester) async {
    final scope = AudioScope.of(tester.element(find.byType(HomeShell)));
    await tester.runAsync(() => scope.drone.stop());
    await tester.pump(const Duration(seconds: 2));
  }
  for (final ui in ['top', 'warn', 'hub']) {
    testWidgets('H1_ferma_$ui', (tester) async {
      await openApp(tester, ui: ui, section: AppSection.drone, setup: (s) => temper(s, Temperament.vallotti));
      await shot(tester, 'H1_ferma_$ui');
    });
  }
  for (final ui in ['none', 'top', 'warn', 'hub']) {
    testWidgets('H2_stand_by_me_$ui', (tester) async {
      await openApp(tester, ui: ui, section: AppSection.drone, setup: (s) => temper(s, Temperament.vallotti));
      await standByMe(tester);
      await shot(tester, 'H2_stand_by_me_$ui');
      await stopDrone(tester);
    });
  }
  for (final (name, t) in [('equabile', Temperament.equal), ('werckmeister', Temperament.werckmeister3)]) {
    testWidgets('H3_solo_do_$name', (tester) async {
      await openApp(tester, section: AppSection.drone, setup: (s) => temper(s, t));
      previewUi = 'top';
      final scope = AudioScope.of(tester.element(find.byType(HomeShell)));
      final d = scope.drone;
      d.applyAll(() {
        d.setVoicing(DroneVoicing.root);
        d.setPitchClass(0);
      });
      await tester.runAsync(() => d.start());
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await shot(tester, 'H3_solo_do_$name');
      await stopDrone(tester);
    });
  }
  testWidgets('H4_stand_by_me_320dp_testo_grande', (tester) async {
    await openApp(tester, section: AppSection.drone, width: 320, height: 640, scale: 1.3, setup: (s) => temper(s, Temperament.vallotti));
    previewUi = 'top';
    await standByMe(tester);
    await shot(tester, 'H4_stand_by_me_320dp_testo_grande');
    await stopDrone(tester);
  });
  testWidgets('H5_stand_by_me_partenza_la', (tester) async {
    await openApp(tester, section: AppSection.drone, setup: (s) => temper(s, Temperament.meantone, 9));
    previewUi = 'top';
    await standByMe(tester);
    await shot(tester, 'H5_stand_by_me_partenza_la');
    await stopDrone(tester);
  });
  testWidgets('H6_inglese', (tester) async {
    await openApp(tester, lang: 'en', section: AppSection.drone, setup: (s) => temper(s, Temperament.vallotti));
    previewUi = 'top';
    await standByMe(tester);
    await shot(tester, 'H6_inglese');
    await stopDrone(tester);
  });

  testWidgets('T7_orizzontale', (tester) async {
    final (_, mic) = await openApp(tester, width: 760, height: 360, setup: (s) => temper(s, Temperament.werckmeister3));
    await feed(tester, mic, 261.63);
    await shot(tester, 'T7_orizzontale');
    await stopAll(tester);
  });
  testWidgets('T8_320dp_testo_grande', (tester) async {
    final (_, mic) = await openApp(tester, width: 320, height: 640, scale: 1.3, setup: (s) => temper(s, Temperament.werckmeister3));
    await feed(tester, mic, 261.63);
    await shot(tester, 'T8_320dp_testo_grande');
    await stopAll(tester);
  });

  testWidgets('T9_320dp_testo_normale', (tester) async {
    final (_, mic) = await openApp(tester, width: 320, height: 640, setup: (s) => temper(s, Temperament.werckmeister3));
    await feed(tester, mic, 261.63);
    await shot(tester, 'T9_320dp_testo_normale');
    await stopAll(tester);
  });
  testWidgets('X1_corretto_orizzontale', (tester) async {
    final (_, mic) = await openApp(tester, fix: true, width: 760, height: 360, setup: (s) => temper(s, Temperament.werckmeister3));
    await feed(tester, mic, 261.63);
    await shot(tester, 'X1_corretto_orizzontale');
    await stopAll(tester);
  });
  testWidgets('X2_corretto_320dp_accordatore', (tester) async {
    final (_, mic) = await openApp(tester, fix: true, width: 320, height: 640, scale: 1.3, setup: (s) => temper(s, Temperament.werckmeister3));
    await feed(tester, mic, 261.63);
    await shot(tester, 'X2_corretto_320dp_accordatore');
    await stopAll(tester);
  });
  testWidgets('X3_corretto_320dp_armonia', (tester) async {
    await openApp(tester, fix: true, section: AppSection.drone, width: 320, height: 640, scale: 1.3, setup: (s) => temper(s, Temperament.vallotti));
    await standByMe(tester);
    await shot(tester, 'X3_corretto_320dp_armonia');
    await stopDrone(tester);
  });
  testWidgets('X4_corretto_360dp_armonia', (tester) async {
    await openApp(tester, fix: true, section: AppSection.drone, setup: (s) => temper(s, Temperament.vallotti));
    await standByMe(tester);
    await shot(tester, 'X4_corretto_360dp_armonia');
    await stopDrone(tester);
  });
  testWidgets('X5_corretto_320dp_metronomo', (tester) async {
    await openApp(tester, fix: true, section: AppSection.metronome, width: 320, height: 640, scale: 1.3, setup: (s) => temper(s, Temperament.vallotti));
    await shot(tester, 'X5_corretto_320dp_metronomo');
  });
}
