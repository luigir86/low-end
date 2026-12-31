@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/web_offline.dart' as web_offline;

/// tool/web_offline.dart on a tiny build: what a new file changes.
void main() {
  late Directory build;

  setUp(() {
    build = Directory.systemTemp.createTempSync('web_offline');
    for (final path in [
      'index.html',
      'main.dart.mjs',
      'main.dart.wasm',
      'main.dart.js',
      'canvaskit/skwasm.js',
      'canvaskit/skwasm.wasm',
      'canvaskit/skwasm_heavy.js',
      'canvaskit/skwasm_heavy.wasm',
      'canvaskit/canvaskit.js',
      'canvaskit/canvaskit.wasm',
      'brand-mark-christmas.png',
      'assets/NOTICES',
    ]) {
      File('${build.path}/$path')
        ..createSync(recursive: true)
        ..writeAsStringSync(path);
    }
  });
  tearDown(() => build.deleteSync(recursive: true));

  String worker() {
    web_offline.main([build.path]);
    return File('${build.path}/sw.js').readAsStringSync();
  }

  String version(String sw) =>
      RegExp(r"const CACHE = 'low-end-([0-9a-f]+)'").firstMatch(sw)!.group(1)!;

  test('the sounds kept for the next opening with no network are every kind, '
      'and nothing is taken from the browser\'s own cache', () {
    for (final kind in ['piano', 'violin']) {
      File('${build.path}/assets/assets/$kind/a.wav')
        ..createSync(recursive: true)
        ..writeAsStringSync(kind);
    }
    final sw = worker();
    expect(sw, contains('piano/a.wav'));
    expect(sw, contains('violin/a.wav'));
    expect(sw, contains("cache: 'no-cache'"));
  });

  test('a new holiday picture or licence changes the version, though '
      'neither is kept at install', () {
    final first = worker();
    expect(first, isNot(contains("'brand-mark-christmas.png'")));
    expect(first, isNot(contains("'assets/NOTICES'")));
    File('${build.path}/brand-mark-christmas.png').writeAsStringSync('new');
    final second = worker();
    expect(version(second), isNot(version(first)));
    File('${build.path}/assets/NOTICES').writeAsStringSync('new');
    expect(version(worker()), isNot(version(second)));
  });
}
