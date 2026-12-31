import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/app_navigation.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/install_app.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/harmony/giro_text.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/songs/song.dart';
import 'package:low_end/features/songs/song_link.dart';
import 'package:low_end/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import 'material_ui_finders.dart';

/// A browser as the test says: how it installs, phone or computer.
class _FakeBrowser implements InstallPlatform {
  _FakeBrowser(this.way, {this.onPhone = true});

  @override
  InstallWay way;

  @override
  bool onPhone;

  int windows = 0;
  bool accept = true;
  VoidCallback? _changed;

  void change(InstallWay to) {
    way = to;
    _changed?.call();
  }

  @override
  Future<bool> openBrowserWindow() async {
    windows++;
    if (accept) way = InstallWay.none;
    return accept;
  }

  @override
  void listen(VoidCallback changed) => _changed = changed;
}

void _portrait(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
}

final _ballad = Song(
  title: 'Ballad',
  pitchClass: 7,
  giro: giroFromText('I | V | vi | IV'),
  bpm: 72,
  style: HarmonyStyle.held,
);

Future<void> _open(
  WidgetTester tester,
  _FakeBrowser browser, {
  List<Song> songs = const [],
  AppSection section = AppSection.metronome,
}) async {
  final settings = AppSettings()..rememberSection(section);
  settings.songs.addAll(songs);
  await tester.pumpWidget(
    LowEndApp(
      toneOutput: SilentToneOutput(),
      micInput: FakeMicInput(),
      settings: settings,
      install: AppInstall(platform: browser),
    ),
  );
  await tester.pumpAndSettle();
}

final _icon = find.byKey(const Key('installApp'));

void main() {
  testWidgets('nothing to install: no icon, no button', (tester) async {
    _portrait(tester);
    await _open(tester, _FakeBrowser(InstallWay.none));
    expect(_icon, findsNothing);
    await tester.tap(find.tooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('shareApp')), 200);
    expect(find.byKey(const Key('installAppButton')), findsNothing);
  });

  testWidgets('the Android app and the tests offer nothing', (tester) async {
    expect(AppInstall().offered, false);
  });

  testWidgets('a phone at the top left, opening the browser window', (
    tester,
  ) async {
    _portrait(tester);
    final browser = _FakeBrowser(InstallWay.browser);
    await _open(tester, browser);
    expect(_icon, findsOneWidget);
    expect(
      find.descendant(
        of: _icon,
        matching: find.byIcon(Icons.install_mobile_outlined),
      ),
      findsOneWidget,
    );
    // At the top left, across from the settings.
    final icon = tester.getCenter(_icon);
    expect(icon.dx, lessThan(tester.getCenter(find.tooltip('Settings')).dx));
    expect(icon.dx, lessThan(100));
    expect(find.tooltip('Install the app'), findsOneWidget);

    await tester.tap(_icon);
    await tester.pumpAndSettle();
    expect(browser.windows, 1);
    // No window of ours: the browser's own.
    expect(find.byKey(const Key('installGuide')), findsNothing);
    // Installed: the icon goes.
    expect(_icon, findsNothing);
  });

  testWidgets('a screen with an arrow on a computer', (tester) async {
    _portrait(tester);
    await _open(tester, _FakeBrowser(InstallWay.browser, onPhone: false));
    expect(
      find.descendant(
        of: _icon,
        matching: find.byIcon(Icons.install_desktop_outlined),
      ),
      findsOneWidget,
    );
  });

  testWidgets('beside the settings in landscape, clear of the tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(2400, 1080);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await _open(tester, _FakeBrowser(InstallWay.browser));
    final icon = tester.getRect(_icon);
    final settings = tester.getRect(find.tooltip('Settings'));
    expect(icon.right, lessThanOrEqualTo(settings.left + 0.5));
    expect(icon.top, settings.top);
    expect(
      icon.overlaps(tester.getRect(find.byKey(const Key('tabRail')))),
      false,
    );
  });

  testWidgets('the icon comes when the browser can install', (tester) async {
    _portrait(tester);
    final browser = _FakeBrowser(InstallWay.none);
    await _open(tester, browser);
    expect(_icon, findsNothing);
    browser.change(InstallWay.browser);
    await tester.pump();
    expect(_icon, findsOneWidget);
  });

  for (final (way, steps) in [
    (InstallWay.homeScreen, 'Add to Home Screen'),
    (InstallWay.dock, 'Add to Dock'),
    (InstallWay.browserMenu, 'Install, or Add to Home screen'),
  ]) {
    testWidgets('${way.name}: the steps', (tester) async {
      _portrait(tester);
      final browser = _FakeBrowser(way, onPhone: way != InstallWay.dock);
      await _open(tester, browser);
      await tester.tap(_icon);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('installGuide')), findsOneWidget);
      expect(find.textContaining(steps), findsOneWidget);
      // Apple keeps the installed app's data apart.
      expect(
        find.textContaining('keeps its own settings'),
        way == InstallWay.browserMenu ? findsNothing : findsOneWidget,
      );
      expect(browser.windows, 0);
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('installGuide')), findsNothing);
      // Still not installed: the icon stays.
      expect(_icon, findsOneWidget);
    });
  }

  for (final way in [InstallWay.homeScreen, InstallWay.dock]) {
    testWidgets("${way.name}: the player's songs are copied to be carried to "
        'the installed app', (tester) async {
      _portrait(tester);
      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final other = _ballad.retitled('Other');
      await _open(tester, _FakeBrowser(way), songs: [_ballad, other]);
      await tester.tap(_icon);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Copy my songs'));
      await tester.tap(find.text('Copy my songs'));
      await tester.pumpAndSettle();
      expect(find.text('Copied'), findsOneWidget);
      expect(songsFromMessage(copied!), [_ballad, other]);
    });
  }

  for (final (way, warned) in [
    (InstallWay.homeScreen, true),
    (InstallWay.dock, true),
    (InstallWay.browser, false),
    (InstallWay.none, false),
  ]) {
    testWidgets('${way.name}: ${warned ? 'it says' : 'nothing says'} that the '
        'browser may delete the songs', (tester) async {
      _portrait(tester);
      await _open(
        tester,
        _FakeBrowser(way),
        songs: [_ballad],
        section: AppSection.harmony,
      );
      AudioScope.of(tester.element(find.byType(HomeShell))).harmony
          .setVoicing(HarmonyVoicing.progression);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('songsButton')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('My songs'));
      await tester.pumpAndSettle();
      expect(find.text('Ballad'), findsOneWidget);
      expect(
        find.byKey(const Key('songsSafariNote')),
        warned ? findsOneWidget : findsNothing,
      );
      if (!warned) return;
      await tester.tap(find.byKey(const Key('songsInstall')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('installGuide')), findsOneWidget);
      expect(find.byKey(const Key('installCopySongs')), findsOneWidget);
    });
  }

  testWidgets('the settings have the button next to Share', (tester) async {
    _portrait(tester);
    final browser = _FakeBrowser(InstallWay.homeScreen);
    await _open(tester, browser);
    await tester.tap(find.tooltip('Settings'));
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('installAppButton'));
    await tester.scrollUntilVisible(button, 200);
    expect(
      find.descendant(of: button, matching: find.text('Install the app')),
      findsOneWidget,
    );
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('installGuide')), findsOneWidget);
  });

  testWidgets('install_app: a window whose button opens the browser one', (
    tester,
  ) async {
    _portrait(tester);
    final browser = _FakeBrowser(InstallWay.browser);
    await _open(tester, browser);
    final actions = AudioScope.of(tester.element(find.byType(HomeShell)))
        .actions;
    expect(
      (await actions.call('get_state'))['state'],
      containsPair('install', 'browser'),
    );
    final answer = await actions.call('install_app');
    expect(answer['ok'], true);
    await tester.pumpAndSettle();
    // A browser opens its window only from a touch: the person presses.
    expect(browser.windows, 0);
    await tester.tap(find.byKey(const Key('installNow')));
    await tester.pumpAndSettle();
    expect(browser.windows, 1);
    expect(find.byKey(const Key('installGuide')), findsNothing);
  });

  testWidgets('install_app fails where there is nothing to install', (
    tester,
  ) async {
    _portrait(tester);
    await _open(tester, _FakeBrowser(InstallWay.none));
    final actions = AudioScope.of(tester.element(find.byType(HomeShell)))
        .actions;
    final answer = await actions.call('install_app');
    expect(answer['ok'], false);
    expect(answer['error'], contains('Nothing to install'));
  });

  test('the guides in every language name the menu steps', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      for (final text in [
        l10n.installHomeScreenSteps,
        l10n.installDockSteps,
        l10n.installBrowserMenuSteps,
      ]) {
        expect(text, startsWith('1. '), reason: '$locale');
        expect(text, contains('\n2. '), reason: '$locale');
      }
      expect(l10n.installHomeScreenSteps, contains('•••'), reason: '$locale');
      // The way to paste the songs names the menus as they are.
      for (final menu in [
        l10n.harmonyTab,
        l10n.songsTitle,
        l10n.songsMine,
        l10n.songImport,
        l10n.songImportLink,
      ]) {
        expect(l10n.installSongsNote, contains(menu), reason: '$locale');
      }
    }
  });
}
