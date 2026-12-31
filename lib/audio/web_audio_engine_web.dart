import 'dart:async';
import 'dart:js_interop';

@JS('lowEndLoadAudioEngine')
external JSFunction? get _load;

@JS('lowEndAudioInUse')
external set _inUse(bool value);

@JS('lowEndCatchAudioContext')
external set _catchContext(bool value);

@JS('lowEndAudioEngineStarted')
external JSFunction? get _started;

@JS('crossOriginIsolated')
external bool? get _crossOriginIsolated;

@JS('lowEndAudioContext')
external _AudioContext? get _context;

@JS('lowEndWakeAudio')
external JSFunction? get _wake;

@JS('lowEndAudioIdle')
external JSFunction? get _idle;

@JS('lowEndAudioCut')
external set _cut(JSFunction? value);

@JS('lowEndAudioAwake')
external JSFunction? get _awake;

@JS('lowEndMicCut')
external set _micCut(JSFunction? value);

@JS('lowEndTrackCut')
external set _trackCut(JSFunction? value);

@JS('navigator.userActivation')
external _UserActivation? get _touches;

extension type _UserActivation(JSObject _) implements JSObject {
  external bool get hasBeenActive;
}

extension type _AudioContext(JSObject _) implements JSObject {
  external JSNumber? get baseLatency;
  external JSNumber? get outputLatency;
  external JSString get state;
}

/// Waits until the page has loaded the audio engine, starting it now if
/// the page has not yet (a sound asked for right after the first frame),
/// however long its download takes. Throws if it failed: the next call
/// downloads it again. Pages without the loader (none today) are not waited
/// for.
Future<void> webAudioEngineLoaded() async {
  markWebAudioInUse();
  final load = _load;
  if (load == null) return;
  final loaded = load.callAsFunction() as JSPromise<JSAny?>;
  await loaded.toDart;
  // The engine starts next: the page keeps its AudioContext.
  _catchContext = true;
}

/// Tells the page that the engine has started: of the AudioContexts made
/// meanwhile, the one still open is the engine's (web/flutter_bootstrap.js).
void markWebAudioEngineStarted() => _started?.callAsFunction();

/// How late the browser says the engine's sound is heard after it leaves
/// the engine (its baseLatency and outputLatency), or null before the
/// engine has started. A phone's browser can be much slower than its app.
Duration? webOutputLatency() {
  final context = _context;
  if (context == null) return null;
  final seconds =
      (context.baseLatency?.toDartDouble ?? 0) +
      (context.outputLatency?.toDartDouble ?? 0);
  return Duration(microseconds: (seconds * 1e6).round());
}

/// Tells the page that a sound or the microphone has started, so that it is
/// not reloaded under the player's hands (see web/flutter_bootstrap.js).
void markWebAudioInUse() => _inUse = true;

/// Whether the page is cross-origin isolated: opened under the service
/// worker (not the very first opening), with the audio engine on its own
/// thread (see web/flutter_bootstrap.js).
bool webPageIsolated() => _crossOriginIsolated ?? false;

/// Wakes the engine's sound if the browser holds it (until a touch, after
/// an interruption, or asleep while nothing played: web/flutter_bootstrap.js)
/// and waits until it plays, then [warmUp]: the output comes up again as it
/// wakes. Asked for in answer to a touch it wakes at once; with no touch
/// (a link) it may not, and the sound then waits for the next touch.
///
/// Throws when the page has been touched and the browser still gives no
/// sound (a call going on, or Safari back from the background with a context
/// that never answers): the section then says that the sound could not
/// start, instead of looking as if it played.
Future<void> webAudioAwake(Duration warmUp) async {
  bool awake() {
    final answer = _awake?.callAsFunction();
    return answer.isA<JSBoolean>() && (answer as JSBoolean).toDart;
  }

  _held = false;
  final wake = _wake;
  if (_context == null || wake == null || awake()) return;
  final asked = wake.callAsFunction() as JSPromise<JSAny?>?;
  if (asked == null) return;
  await asked.toDart.timeout(const Duration(seconds: 4), onTimeout: () => null);
  if (awake()) return Future<void>.delayed(warmUp);
  if (_touches?.hasBeenActive ?? false) {
    _held = true;
    throw StateError('The browser gives no sound: ${_context?.state.toDart}.');
  }
}

var _held = false;

/// Whether the last sound asked for could not start because the browser
/// held the engine (see [webAudioAwake]), and not for a failed download.
bool webSoundHeld() => _held;

/// Tells the page whether nothing plays, so that it puts the engine to
/// sleep a while after the last sound (web/flutter_bootstrap.js).
void setWebAudioIdle(bool idle) => _idle?.callAsFunction(null, idle.toJS);

/// Calls [cut] whenever the browser stops the engine's sound by itself, as
/// Safari does for a call or the locked screen.
void onWebAudioCut(void Function() cut) => _cut = cut.toJS;

/// Fires when the browser takes the microphone's sound by itself, as Safari
/// does for a call or Siri: nothing more is heard, with no error.
final Stream<void> webMicCuts = _cuts((call) => _micCut = call);

/// Fires when the browser stops the Player's audio element by itself, or
/// refuses to play it.
final Stream<void> webTrackCuts = _cuts((call) => _trackCut = call);

Stream<void> _cuts(void Function(JSFunction call) listen) {
  final cuts = StreamController<void>.broadcast();
  listen((() => cuts.add(null)).toJS);
  return cuts.stream;
}
