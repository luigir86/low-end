// The page a shared song opens in a browser (web/song.html): it is plain
// HTML, outside the app, so what it has in common with the app is checked
// here.

import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/about.dart';
import 'package:low_end/app/brand.dart';
import 'package:low_end/app/share_app.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/songs/song.dart';
import 'package:low_end/l10n/app_localizations.dart';

void main() {
  final html = File('web/song.html').readAsStringSync();
  final texts = jsonDecode(
    RegExp(r'<script type="application/json" id="texts">([\s\S]*?)</script>')
        .firstMatch(html)![1]!,
  ) as Map<String, dynamic>;

  test(
    'it speaks every language of the app, with the names of its buttons',
    () {
      expect(texts.keys.toSet(), {
        for (final l in AppLocalizations.supportedLocales) l.languageCode,
      });
      final keys = (texts['en'] as Map).keys.toSet();
      for (final MapEntry(key: language, :value) in texts.entries) {
        final own = value as Map;
        expect(own.keys.toSet(), keys, reason: language);
        final l10n = lookupAppLocalizations(Locale(language));
        expect(
          own['hint'],
          stringContainsInOrder([
            l10n.harmonyTab,
            l10n.songsTitle,
            l10n.songsMine,
            l10n.songImport,
            l10n.songImportLink,
          ]),
          reason: language,
        );
      }
    },
  );

  test('it passes on every field of a song, and nothing else', () {
    final song = Song(
      title: 'x',
      artist: 'y',
      pitchClass: 0,
      giro: Progression.blues.giro,
      bpm: 100,
    );
    final names = [for (final name in song.toFields().keys) "'$name'"];
    expect(html, contains('[${names.join(', ')}]'));
  });

  test('its addresses and colours are those of the app', () {
    expect(html, contains("'$playStoreUrl'"));
    expect(html, contains('content="${webAppUrl}icons/'));
    String css(Color c) =>
        '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).toUpperCase().padLeft(6, '0')}';
    expect(html, contains('background: ${css(LowEndBrand.palette.dark)}'));
    expect(html, contains('background: ${css(LowEndBrand.palette.accent)}'));
  });
}
