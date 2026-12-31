// Writes sw.js into a web build: the service worker that keeps the web app's
// files on the phone, so that it opens fast and works with no network.
//   flutter build web --wasm --release --no-web-resources-cdn --base-href /low-end/
//   dart run tool/web_offline.dart build/web
// The deploy workflow (.github/workflows/web.yml) runs both.
import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  final root = Directory(args.isEmpty ? 'build/web' : args.first);
  if (!root.existsSync()) {
    stderr.writeln('No web build in ${root.path}: run flutter build web.');
    exit(1);
  }
  final files = <String>[];
  final sounds = <String>[];
  var hash = _fnvOffset;
  var soundsHash = _fnvOffset;
  final all = root.listSync(recursive: true).whereType<File>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final file in all) {
    final path = file.path
        .substring(root.path.length + 1)
        .replaceAll(Platform.pathSeparator, '/');
    if (!_kept(path)) {
      // Kept on first use, but a new one must still reach the phones: it
      // changes the version, and with it the worker, which drops the old.
      if (_keptLater(path)) {
        hash = _fnv(hash, utf8.encode(path));
        hash = _fnv(hash, file.readAsBytesSync());
      }
      continue;
    }
    if (_isSound(path)) {
      sounds.add(path);
      soundsHash = _fnv(soundsHash, utf8.encode(path));
      soundsHash = _fnv(soundsHash, file.readAsBytesSync());
      continue;
    }
    files.add(path);
    hash = _fnv(hash, utf8.encode(path));
    hash = _fnv(hash, file.readAsBytesSync());
  }
  // The builds the worker picks from count in the version too: the app's
  // own code is among them (main.dart.wasm, main.dart.js), and a new
  // version of it must replace the one kept on the phone.
  for (final path in _engines.values.expand((paths) => paths)) {
    final file = File('${root.path}/$path');
    if (!file.existsSync()) {
      stderr.writeln('$path is missing: the worker could not keep it.');
      exit(1);
    }
    hash = _fnv(hash, utf8.encode(path));
    hash = _fnv(hash, file.readAsBytesSync());
  }
  String hex(int h) => h.toRadixString(16).padLeft(8, '0');
  final version = hex(hash);
  File('${root.path}/sw.js').writeAsStringSync(
    _worker(version, ['./', ...files], hex(soundsHash), sounds),
  );
  stdout.writeln(
    'sw.js: version $version, ${files.length} files kept, '
    '${sounds.length} recordings after them.',
  );
}

/// Whether the phone keeps [path] as soon as the app is installed. Of the
/// drawing engine's builds (37 MB together) and of the app's two builds
/// (WebAssembly and JavaScript) only the browser's own are kept, chosen by
/// the worker itself (see _engines). The audio engine's
/// single-threaded build is used only before the worker takes over, when
/// the page is not isolated; if a browser ever keeps using it, the worker
/// keeps it the first time it is asked for. The sources and build scripts
/// that flutter_soloud ships next to its WebAssembly are never asked for.
///
/// The licences (assets/NOTICES, 1.5 MB, read only when the page of the
/// licences opens) and the holiday pictures of the loading screen (each
/// shown a few days a year) are kept the first time they are asked for,
/// not at install.
bool _kept(String path) =>
    !_keptLater(path) &&
    !path.startsWith('canvaskit/') &&
    !path.startsWith('main.dart.') &&
    !const {
      '.last_build_id',
      'flutter_service_worker.js',
      'sw.js',
      'assets/packages/flutter_soloud/web/libflutter_soloud_plugin.js',
      'assets/packages/flutter_soloud/web/libflutter_soloud_plugin.wasm',
    }.contains(path) &&
    !const ['.sh', '.bat', '.dart', '.deps', '.map'].any(path.endsWith);

/// Whether [path] is one of the recordings (piano, double bass and the
/// tuning fork's violin, 14 MB of the 18): kept after the app has taken over, not before, so that the
/// first opening reloads itself into its steady sound within seconds
/// instead of after all of them have come (22 s in 4G, 93 s in a slow 4G).
/// They are kept apart, so that a new version of the app keeps them.
bool _isSound(String path) =>
    path.startsWith('assets/assets/piano/') ||
    path.startsWith('assets/assets/bass/') ||
    path.startsWith('assets/assets/violin/');

/// The builds the worker picks from, as Flutter's loader does. Chrome, Edge
/// and Samsung Internet take the app compiled to WebAssembly and Skwasm, the
/// drawing engine that draws on its own thread: smoother, since the page's
/// thread is left to the app. Safari (every browser on the iPhone) takes
/// WebAssembly too, with the heavier Skwasm; Safari before 26.2 and Firefox
/// take the app in JavaScript and the full CanvasKit.
/// A Chrome too old for WebAssembly's garbage collector (before 119) falls
/// back to the JavaScript build, which the worker then keeps when asked.
const _engines = {
  'chromium': [
    'main.dart.mjs',
    'main.dart.wasm',
    'canvaskit/skwasm.js',
    'canvaskit/skwasm.wasm',
  ],
  // Safari in WebAssembly (and Firefox with ?motore=wasm, see
  // web/flutter_bootstrap.js): they lack Chrome's codecs and line breaker,
  // so Flutter's loader takes the heavier Skwasm that brings its own.
  'wasm-heavy': [
    'main.dart.mjs',
    'main.dart.wasm',
    'canvaskit/skwasm_heavy.js',
    'canvaskit/skwasm_heavy.wasm',
  ],
  'full': [
    'main.dart.js',
    'canvaskit/canvaskit.js',
    'canvaskit/canvaskit.wasm',
  ],
};

// FNV-1a, 32 bits: enough to tell one build from the next.
const _fnvOffset = 0x811c9dc5;

int _fnv(int hash, List<int> bytes) {
  for (final b in bytes) {
    hash = ((hash ^ b) * 0x01000193) & 0xffffffff;
  }
  return hash;
}

String _worker(
  String version,
  List<String> files,
  String soundsVersion,
  List<String> sounds,
) =>
    '''
// Made by tool/web_offline.dart: do not edit.
// Keeps Low End's files on the phone. A new version of the app is kept
// whole before it takes over, and the old one is then thrown away. The
// recordings are kept afterwards, a few at a time, and stay from one
// version to the next while they do not change.
const CACHE = 'low-end-$version';
const SOUNDS = 'low-end-sounds-$soundsVersion';
const FILES = ${const JsonEncoder.withIndent('  ').convert(files)};
const SOUND_FILES = ${const JsonEncoder.withIndent('  ').convert(sounds)};

// The app and drawing engine this browser takes, as Flutter chooses them:
// WebAssembly and Skwasm in Chrome, Edge and Samsung Internet; WebAssembly
// and the heavier Skwasm where the page took them outside Chrome
// (sw.js?motore=wasm: Safari from 26.2, Firefox on request); otherwise
// JavaScript and the full CanvasKit (an older Safari, Firefox).
const ENGINE = /Chrome\\//.test(self.navigator.userAgent)
  ? ${jsonEncode(_engines['chromium'])}
  : new URL(self.location.href).searchParams.get('motore') === 'wasm'
    ? ${jsonEncode(_engines['wasm-heavy'])}
    : ${jsonEncode(_engines['full'])};

// Asked of the site again ("no-cache": a file that has not changed is not
// downloaded twice): GitHub Pages lets a browser keep a file for ten minutes,
// and a version published meanwhile kept files of the one before, for good.
const fresh = (file) => new Request(file, { cache: 'no-cache' });

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE)
      .then((cache) => cache.addAll([...FILES, ...ENGINE].map(fresh)))
      .then(() => self.skipWaiting()),
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys
        .filter((key) => key.startsWith('low-end-') &&
          key !== CACHE && key !== SOUNDS)
        .map((key) => caches.delete(key))))
      .then(() => self.clients.claim()),
  );
});

// The page asks for the recordings once it is up (web/flutter_bootstrap.js):
// those still missing come two at a time, leaving the network to the app.
// If the page closes first, the rest come at the next opening.
let keeping = null;
function keepSounds() {
  keeping ??= caches.open(SOUNDS).then(async (cache) => {
    const missing = [];
    for (const file of SOUND_FILES) {
      if (!(await cache.match(file))) missing.push(file);
    }
    const next = async () => {
      for (let file; (file = missing.shift());) {
        try {
          const response = await fetch(fresh(file));
          if (response.ok) await cache.put(file, response);
        } catch (_) {
          // No network: the next opening tries again.
        }
      }
    };
    await Promise.all([next(), next()]);
  }).finally(() => { keeping = null; });
  return keeping;
}

self.addEventListener('message', (event) => {
  if (event.data === 'keep-sounds') event.waitUntil(keepSounds());
});

// Every file is given the two headers that GitHub Pages cannot send
// (COOP and COEP): with them the page is "cross-origin isolated", and the
// audio engine mixes on its own thread (an AudioWorklet) instead of the
// screen's, where a busy frame could make it crackle. The first opening,
// before this worker runs, goes without.
function isolated(response) {
  if (response.type === 'opaque') return response;
  const headers = new Headers(response.headers);
  headers.set('Cross-Origin-Opener-Policy', 'same-origin');
  headers.set('Cross-Origin-Embedder-Policy', 'require-corp');
  return new Response(response.body, {
    status: response.status,
    statusText: response.statusText,
    headers,
  });
}

// Where each recording is, to look for it among the recordings.
const SOUND_PATHS = new Set(SOUND_FILES.map((file) =>
  new URL(file, self.location.href).pathname));

// What is kept comes from the phone; anything else from the site, and is
// kept for next time (a recording with the recordings). A browser that
// cannot open what it kept (Safari short of space) still gets the app from
// the site.
self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;
  const name = SOUND_PATHS.has(url.pathname) ? SOUNDS : CACHE;
  event.respondWith((async () => {
    let cache = null;
    try {
      cache = await caches.open(name);
      const kept = await cache.match(request, { ignoreSearch: true });
      if (kept) return isolated(kept);
    } catch (_) {
      cache = null;
    }
    const response = await fetch(request);
    if (response.ok && cache) {
      event.waitUntil(cache.put(request, response.clone()).catch(() => {}));
    }
    return isolated(response);
  })());
});
''';

/// The licences and the holiday pictures: kept the first time they are
/// asked for (see [_kept]), counted in the version all the same.
bool _keptLater(String path) =>
    path == 'assets/NOTICES' ||
    (path.startsWith('brand-mark-') && path.endsWith('.png'));
