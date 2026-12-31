{{flutter_js}}
{{flutter_build_config}}

// Diagnosis for a phone with no computer at hand (an iPhone needs a Mac to
// show its console): opened once with ?diagnosi=1, the page writes what its
// sound does at the top of the screen, over the app (touches go through
// it), until it is opened with ?diagnosi=0. Audio elements (the Player),
// microphone, audio session, AudioContexts and errors. A screenshot of it
// says what went wrong (docs/web.md, "Trying it on an iPhone").
(function () {
  let on = false;
  try {
    const asked = new URLSearchParams(location.search).get('diagnosi');
    if (asked === '1') localStorage.setItem('lowEndDiagnosis', '1');
    if (asked === '0') localStorage.removeItem('lowEndDiagnosis');
    on = localStorage.getItem('lowEndDiagnosis') === '1';
  } catch (_) {}
  if (!on) return;
  const lines = [];
  const start = performance.now();
  let box = null;
  function note(text) {
    lines.push(((performance.now() - start) / 1000).toFixed(1) + ' ' + String(text).slice(0, 140));
    if (lines.length > 18) lines.shift();
    if (!box && document.body) {
      box = document.createElement('pre');
      box.style.cssText = 'position:fixed;left:0;right:0;top:env(safe-area-inset-top,0);z-index:2147483647;' +
        'margin:0;padding:4px;font:10px/1.25 monospace;color:#F2E9DA;background:rgba(24,20,15,.82);' +
        'pointer-events:none;white-space:pre-wrap;word-break:break-all';
      document.body.appendChild(box);
    }
    if (box) box.textContent = lines.join('\n');
  }
  window.lowEndNote = note;
  note(navigator.userAgent.replace(/^Mozilla\/5\.0 /, ''));
  addEventListener('error', function (e) { note('error: ' + e.message); });
  addEventListener('unhandledrejection', function (e) { note('rejection: ' + (e.reason && e.reason.message || e.reason)); });
  const play = HTMLMediaElement.prototype.play;
  const ids = new WeakMap();
  let next = 0;
  function id(element) {
    if (!ids.has(element)) {
      ids.set(element, ++next);
      ['loadstart', 'loadedmetadata', 'durationchange', 'canplay', 'playing', 'pause', 'ended', 'stalled', 'error', 'emptied']
        .forEach(function (type) {
          element.addEventListener(type, function () {
            note('audio' + ids.get(element) + ' ' + type +
              (type === 'error' && element.error ? ' ' + element.error.code + ' ' + element.error.message : '') +
              (type === 'durationchange' ? ' ' + element.duration : '') +
              ' t=' + element.currentTime.toFixed(2) + ' rs=' + element.readyState);
          });
        });
    }
    return ids.get(element);
  }
  HTMLMediaElement.prototype.play = function () {
    const n = id(this);
    note('audio' + n + ' play() ' + String(this.src).slice(0, 30) + ' vol=' + this.volume + ' muted=' + this.muted);
    const result = play.call(this);
    if (result && result.then) {
      result.then(function () { note('audio' + n + ' play ok'); },
        function (error) { note('audio' + n + ' play REFUSED ' + error.name + ': ' + error.message); });
    }
    return result;
  };
  const load = HTMLMediaElement.prototype.load;
  HTMLMediaElement.prototype.load = function () {
    note('audio' + id(this) + ' load() ' + String(this.src).slice(0, 30));
    return load.call(this);
  };
  if (window.MediaDevices && MediaDevices.prototype.getUserMedia) {
    const getUserMedia = MediaDevices.prototype.getUserMedia;
    MediaDevices.prototype.getUserMedia = function (constraints) {
      const session = navigator.audioSession ? navigator.audioSession.type : 'none';
      return getUserMedia.call(this, constraints).then(function (stream) {
        note('mic open (session ' + session + ')');
        stream.getTracks().forEach(function (track) {
          track.addEventListener('ended', function () { note('mic ended'); });
        });
        return stream;
      }, function (error) {
        note('mic REFUSED ' + error.name + ' (session ' + session + ')');
        throw error;
      });
    };
  }
  if (navigator.audioSession) {
    navigator.audioSession.addEventListener && navigator.audioSession.addEventListener('statechange', function () {
      note('session ' + navigator.audioSession.type + ' ' + navigator.audioSession.state);
    });
  }
  if (window.AudioContext) {
    const Context = window.AudioContext;
    let contexts = 0;
    window.AudioContext = class extends Context {
      constructor(...args) {
        super(...args);
        const n = ++contexts;
        note('context' + n + ' new ' + this.state + ' ' + this.sampleRate);
        this.addEventListener('statechange', () => note('context' + n + ' ' + this.state));
      }
    };
  }
})();

// The audio engine's own AudioContext, kept so that the page can wake it
// and put it to sleep (see lowEndWakeAudio below), and the app can ask the
// browser how late what it plays is heard (outputLatency,
// web_audio_engine_web.dart). The app raises lowEndCatchAudioContext just
// before the engine starts, and calls lowEndAudioEngineStarted once it has;
// the microphone's context, made at another time, is not taken for it.
// Starting, the engine opens and closes contexts of its own, and suspends
// them (the single-threaded build does on a first opening): only the one
// still open once it has started is its own. Taking the first one made, a
// suspended one was taken for the browser cutting the sound, and the
// harmony paused as soon as it started.
let audioContextsMade = [];
if (window.AudioContext) {
  window.AudioContext = class extends window.AudioContext {
    constructor(...args) {
      super(...args);
      if (window.lowEndCatchAudioContext) audioContextsMade.push(this);
    }
    // The microphone's own: a call or Siri holds it ("interrupted"), and no
    // more sound comes from it, with no error and no end. The app hears of
    // it (web_audio_engine_web.dart), or the tuner would seem to listen and
    // a take to record. Opened while the engine starts (the app opens on the
    // tuner), it is not the engine's either.
    createMediaStreamSource(stream) {
      audioContextsMade = audioContextsMade.filter((c) => c !== this);
      // Once each: another microphone may take over in the same context.
      this.onstatechange = () => {
        if (this.state === 'interrupted' && window.lowEndMicCut) window.lowEndMicCut();
      };
      return super.createMediaStreamSource(stream);
    }
  };
}

// The Player's audio element: the app is told when the browser stops it by
// itself (a call, another app's music, the headphones pulled out) or refuses
// to play it, or the Player would look as if it played. A pause the app asks
// for goes through pause(); the browser's own only sends the event.
(function () {
  const element = HTMLMediaElement.prototype;
  const play = element.play, pause = element.pause;
  const wanted = new WeakSet(), watched = new WeakSet();
  function cut(audio) {
    if (!wanted.has(audio)) return;
    wanted.delete(audio);
    if (window.lowEndTrackCut) window.lowEndTrackCut();
  }
  element.play = function () {
    const audio = this;
    wanted.add(audio);
    if (!watched.has(audio)) {
      watched.add(audio);
      // Already playing again, or at its end: not a cut.
      audio.addEventListener('pause', function () {
        if (audio.paused && !audio.ended) cut(audio);
      });
    }
    const answer = play.call(audio);
    if (answer && answer.catch) {
      answer.catch(function (error) {
        if (error && error.name === 'NotAllowedError') cut(audio);
      });
    }
    return answer;
  };
  element.pause = function () {
    wanted.delete(this);
    return pause.call(this);
  };
})();
window.lowEndAudioEngineStarted = function () {
  window.lowEndCatchAudioContext = false;
  const open = audioContextsMade.filter(function (c) { return c.state !== 'closed'; });
  audioContextsMade = [];
  const context = open[open.length - 1];
  if (!context || context === window.lowEndAudioContext) return;
  window.lowEndAudioContext = context;
  watchAudio(context);
};

// The audio engine's memory, shared with its own thread, is asked for with
// room to grow to 2 GB. Safari on the iPhone has refused shared memories
// that large ("out of memory": https://bugs.webkit.org/show_bug.cgi?id=255103),
// which would leave the app silent from its second opening on. It is then
// asked for again with less room: the engine never needs that much.
(function () {
  // Without WebAssembly (the iPhone's Lockdown Mode) nothing starts, and the
  // page says so (index.html).
  if (!window.WebAssembly) return;
  const Memory = WebAssembly.Memory;
  function SmallerIfRefused(descriptor) {
    try {
      return new Memory(descriptor);
    } catch (error) {
      if (!descriptor || !descriptor.shared) throw error;
      for (const maximum of [16384, 8192, 4096]) {
        if (maximum >= descriptor.maximum || maximum < descriptor.initial) {
          continue;
        }
        try {
          const memory = new Memory(Object.assign({}, descriptor, { maximum }));
          console.warn('Shared memory refused: kept to ' + maximum / 16 + ' MB.');
          return memory;
        } catch (_) {}
      }
      throw error;
    }
  }
  SmallerIfRefused.prototype = Memory.prototype;
  WebAssembly.Memory = SmallerIfRefused;
})();

// Decodes a FLAC recording (a Uint8Array) to the 16-bit samples of its
// first channel, with the browser's own decoder: off the page's thread and
// some twenty times faster than the audio engine's. An offline context
// needs no touch of the screen and plays nothing. The app falls back to the
// engine if it fails (lib/audio/browser_flac_web.dart).
window.lowEndDecodeFlac = function (bytes) {
  const Offline = window.OfflineAudioContext || window.webkitOfflineAudioContext;
  if (!Offline) return Promise.reject(new Error('no OfflineAudioContext'));
  window.lowEndDecoder = window.lowEndDecoder || new Offline(1, 1, 48000);
  const data = bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength);
  return window.lowEndDecoder.decodeAudioData(data).then(function (audio) {
    const f = audio.getChannelData(0);
    const out = new Int16Array(f.length);
    for (let i = 0; i < f.length; i++) {
      const v = Math.round(f[i] * 32768);
      out[i] = v > 32767 ? 32767 : v < -32768 ? -32768 : v;
    }
    return out;
  });
};

// The peaks of an audio file (an ArrayBuffer), one every 10 ms, for the wave
// of the Player (Uint16Array, 0..32767), with the browser's own decoder in an
// offline context at a low sample rate: the browser resamples while
// decoding, and 15 minutes of stereo take some 58 MB instead of 320. The loop
// gives way every half a million samples, so that the screen does not stop
// (RNF-FLU-01). Fails if the browser cannot decode the file; the app then
// draws no wave (lib/audio/system_track_files_web.dart).
window.lowEndPeaks = async function (data) {
  const Offline = window.OfflineAudioContext || window.webkitOfflineAudioContext;
  if (!Offline) throw new Error('no OfflineAudioContext');
  let context;
  try { context = new Offline(1, 1, 8000); } catch (e) { context = new Offline(1, 1, 22050); }
  const audio = await context.decodeAudioData(data);
  const frame = Math.round(audio.sampleRate / 100);
  const out = new Uint16Array(Math.ceil(audio.length / frame));
  let work = 0;
  for (let c = 0; c < audio.numberOfChannels; c++) {
    const f = audio.getChannelData(c);
    for (let i = 0; i < out.length; i++) {
      let peak = out[i];
      const end = Math.min(f.length, (i + 1) * frame);
      for (let j = i * frame; j < end; j++) {
        const v = Math.min(32767, Math.round(Math.abs(f[j]) * 32767));
        if (v > peak) peak = v;
      }
      out[i] = peak;
      work += frame;
      if (work > 500000) { work = 0; await new Promise((r) => setTimeout(r, 0)); }
    }
  }
  return out;
};

// The audio engine (flutter_soloud, in WebAssembly) is loaded once the app
// is on screen, not before: it is not needed for the first frame, and
// loading it earlier slowed the first screen down. The app waits for the
// promise this gives, which ends once the engine is ready to start
// (web_audio_engine_web.dart), however long that takes: on a slow network
// the very first opening downloads it then (some 2 MB), and the engine's
// own wait of 15 seconds would give up and leave the app silent. If the
// download fails, the promise fails, and the next sound asked for loads it
// again.
let audioEngine = null;
window.lowEndLoadAudioEngine = function () {
  if (audioEngine) return audioEngine;
  const script = document.createElement('script');
  audioEngine = new Promise(function (resolve, reject) {
    // A fresh promise from the engine's loader, not one left by an
    // attempt that failed.
    self.flutter_soloud_ready = undefined;
    script.src = 'assets/packages/flutter_soloud/web/init_soloud.js';
    // The loader sets its promise as it runs; looked for a few times in
    // case it runs a moment after it has loaded.
    script.onload = function () {
      let tries = 0;
      (function ready() {
        const promise = self.flutter_soloud_ready;
        if (promise) return promise.then(resolve, reject);
        if (++tries > 40) return reject(new Error('The audio engine did not load.'));
        setTimeout(ready, 50);
      })();
    };
    script.onerror = function () {
      reject(new Error('The audio engine could not be downloaded.'));
    };
    document.head.appendChild(script);
  }).catch(function (error) {
    audioEngine = null;
    script.remove();
    throw error;
  });
  return audioEngine;
};

// Everything comes from this site, nothing from Google's servers: the
// drawing engine (CanvasKit) included, and Flutter's own service worker,
// deprecated, is left out for ours (sw.js, made by tool/web_offline.dart).
// Safari in WebAssembly: Safari (every browser on the iPhone) takes the
// app compiled to WebAssembly with Skwasm, as Chrome does; Flutter 3.50
// runs it from Safari 26.2, and an older Safari falls back to JavaScript by
// itself. Opened once with ?motore=js, the browser keeps the JavaScript
// build until it is opened with ?motore=wasm, which also lets Firefox try
// WebAssembly (docs/web.md).
const engineChoice = (function () {
  try {
    const asked = new URLSearchParams(location.search).get('motore');
    if (asked === 'wasm' || asked === 'js') {
      localStorage.setItem('lowEndEngine', asked);
    }
    return localStorage.getItem('lowEndEngine');
  } catch (_) {
    return null;
  }
})();

_flutter.loader.load({
  config: {
    canvasKitBaseUrl: 'canvaskit/',
    wasmAllowList: {
      webkit: engineChoice !== 'js',
      gecko: engineChoice === 'wasm',
    },
  },
  onEntrypointLoaded: async function (engineInitializer) {
    const appRunner = await engineInitializer.initializeEngine();
    await appRunner.runApp();
    // The lion goes, and the message of a slow start (index.html).
    window.lowEndStarted();
    // After the first frame.
    requestAnimationFrame(function () {
      requestAnimationFrame(function () {
        // On the very first opening the page will soon be opened again
        // (see controllerchange below): the engine then waits for the
        // first sound, if one comes before.
        const firstOpening = 'serviceWorker' in navigator &&
          !navigator.serviceWorker.controller;
        if (!firstOpening) window.lowEndLoadAudioEngine().catch(function () {});
        keepOffline();
      });
    });
  },
});

// Keeps the app's files on the phone, so that it opens fast and works with
// no network. Only in the published app: sw.js is not there in debug.
// Started after the first frame, so that on the first opening its download
// does not slow the app's own. The worker keeps the app first (3 MB, most
// already in the browser's cache) and takes over at once; the recordings
// (13 MB) come after, a few at a time, asked for a few seconds after each
// opening until all are kept (see tool/web_offline.dart).
function keepOffline() {
  if (!('serviceWorker' in navigator)) return;
  fetch('sw.js', { method: 'HEAD' })
    .then(function (response) {
      if (!response.ok) return;
      // The worker keeps the build this browser took (see engineChoice).
      navigator.serviceWorker.register(tookWasmOutsideChrome() ? 'sw.js?motore=wasm' : 'sw.js');
      keepFiles();
      return navigator.serviceWorker.ready.then(function (registration) {
        // A forced reload (Ctrl+Shift+R) opens the page past the worker,
        // so without its headers, and the worker, already in, never takes
        // it over by itself: the engine would mix on the page's thread and
        // crackle while the screen works. Opened again, as at the first
        // opening; as a new opening, not a reload, so only once.
        if (!navigator.serviceWorker.controller && forcedReload()) {
          openUnderWorker(true);
        }
        setTimeout(function () {
          registration.active?.postMessage('keep-sounds');
        }, 3000);
      });
    })
    .catch(function () {});
}

// Whether the loader gave this page the WebAssembly build in a browser that
// is not Chrome (Safari, Firefox): the JavaScript build comes in a script
// tag, the WebAssembly one does not. Asked of the page, not of the browser's
// version, so that an older Safari that fell back to JavaScript keeps the
// JavaScript build for when there is no network.
function tookWasmOutsideChrome() {
  if (/Chrome\//.test(navigator.userAgent)) return false;
  return !document.querySelector('script[src*="main.dart.js"]');
}

// The page asks the browser to keep its files, and the player's songs, even
// when the phone runs short of space. Safari and Chrome answer by themselves,
// Safari with a yes to the app on the Home Screen; Firefox would put a
// question to the player, so there only the installed app asks.
function keepFiles() {
  const standalone = navigator.standalone === true ||
    window.matchMedia('(display-mode: standalone)').matches;
  const asksThePlayer = /Firefox\//.test(navigator.userAgent);
  if (!standalone && asksThePlayer) return;
  if (!navigator.storage || !navigator.storage.persist) return;
  navigator.storage.persisted()
    .then(function (kept) { if (!kept) return navigator.storage.persist(); })
    .catch(function () {});
}

// A page may make sound only in answer to a touch. The engine is got ready
// before one, held silent by the browser ("suspended"), and Safari on the
// iPhone also cuts its sound for a call, Siri, an alarm or the locked
// screen ("interrupted"). Any touch wakes it from either, as it happens:
// then the browser counts it as asked for. The app asks too before each
// sound (lowEndWakeAudio), and waits until the engine is awake.
function wakeAudio() {
  const context = window.lowEndAudioContext;
  if (!context || context.state === 'closed') {
    return Promise.resolve(context ? context.state : 'none');
  }
  // Asked at every call, while the touch that brought it still counts.
  if (!resting && context.state !== 'running') context.resume().catch(function () {});
  waking = waking || wakeUp(context).finally(function () { waking = null; });
  return waking;
}
let waking = null;

async function wakeUp(context) {
  await resting;
  const awake = function () { return context.state === 'running'; };
  if (!awake()) await answered(context.resume(), 1000);
  // Some versions of Safari never answer after the background (WebKit bug
  // 291892): put to sleep and woken once more.
  if (!awake() && context.state !== 'closed') {
    audioAsleep = true;
    await answered(context.suspend(), 200);
    await answered(context.resume(), 800);
  }
  if (awake()) audioAsleep = false;
  return context.state;
}

// Waits for [promise], whatever it says, [most] milliseconds at most.
function answered(promise, most) {
  return Promise.race([
    promise.catch(function () {}),
    new Promise(function (resolve) { setTimeout(resolve, most); }),
  ]);
}
window.lowEndWakeAudio = wakeAudio;
// Whether the engine sounds now, and is not just being put to sleep.
window.lowEndAudioAwake = function () {
  const context = window.lowEndAudioContext;
  return !!context && context.state === 'running' && !audioAsleep;
};
['pointerup', 'touchend', 'keydown'].forEach(function (type) {
  document.addEventListener(type, wakeAudio, true);
});

// With nothing to play the engine still mixes silence, all the time: some
// seconds after the last sound it is put to sleep, and the next touch wakes
// it. The app says whether something plays (lowEndAudioIdle, see
// web_audio_engine_web.dart).
let audioIdle = true, audioAsleep = false, audioSleep = 0;
// While the engine is being put to sleep: a touch meanwhile waits for it.
let resting = null;
function restAudio() {
  const context = window.lowEndAudioContext;
  clearTimeout(audioSleep);
  if (!audioIdle || resting || !context || context.state !== 'running') return;
  audioAsleep = true;
  resting = answered(context.suspend(), 500).then(function () { resting = null; });
}
function sleepAudioLater() {
  clearTimeout(audioSleep);
  audioSleep = setTimeout(restAudio, 20000);
}
window.lowEndAudioIdle = function (idle) {
  audioIdle = idle;
  clearTimeout(audioSleep);
  if (!idle) return;
  if (document.hidden) restAudio(); else sleepAudioLater();
};

// Out of sight with nothing playing it sleeps at once, and again as it comes
// back if the phone had woken it by itself (the end of a call): Safari can
// come back from the background with a context that says "running" and is
// mute, until it is put to sleep and woken (WebKit bugs 276687, 263627 and
// 291892). What plays on out of sight (a computer) is left alone.
document.addEventListener('visibilitychange', restAudio);

// The app hears when the browser stops the engine's sound by itself (an
// interruption, not our sleep), so as not to look as if it played on
// unheard (lowEndAudioCut, set by web_audio_engine_web.dart).
function watchAudio(context) {
  let wasCut = false;
  context.addEventListener('statechange', function () {
    if (context.state === 'running') {
      // Woken with nothing to play (a touch, or the end of a call), it
      // goes back to sleep in a while.
      audioAsleep = false;
      // Back by itself after a call: at rest at once (see above).
      if (audioIdle && wasCut && !waking) restAudio();
      else if (audioIdle) sleepAudioLater();
      wasCut = false;
      return;
    }
    if (context.state === 'closed' || audioAsleep) return;
    wasCut = true;
    if (window.lowEndAudioCut) window.lowEndAudioCut();
  });
  if (audioIdle) sleepAudioLater();
}

if ('serviceWorker' in navigator) {
  // The first opening runs without the service worker, so without the
  // headers it adds: the audio engine mixes on the page's thread, where it
  // can skip beats. As soon as the worker takes over, the page is opened
  // again with them, unless a sound or the microphone has already started
  // (lowEndAudioInUse, set by the app); once per session, so that a browser
  // that ignores the headers is not reloaded again and again.
  navigator.serviceWorker.addEventListener('controllerchange', function () {
    openUnderWorker(false);
  });
}

// While the app holds it (lowEndHoldReload, set by the app while the
// first-launch question is open), the reload waits: the question would
// close with the page. Let go, it happens then (lowEndReleaseReload),
// which says whether the page is going: what the app would show next
// waits for the page opened again.
var reloadWaiting = null;
window.lowEndReleaseReload = function () {
  const forced = reloadWaiting;
  reloadWaiting = null;
  return forced !== null && openUnderWorker(forced);
};

// Opens the page again under the worker; true if it does.
function openUnderWorker(forced) {
  if (window.crossOriginIsolated || window.lowEndAudioInUse) return false;
  if (window.lowEndHoldReload) {
    reloadWaiting = reloadWaiting === true || forced;
    return false;
  }
  if (forced) {
    location.replace(location.href);
    return true;
  }
  try {
    if (sessionStorage.getItem('lowEndReloaded')) return false;
    sessionStorage.setItem('lowEndReloaded', '1');
  } catch (_) {
    return false;
  }
  location.reload();
  return true;
}

// Whether this page came from a reload (a forced one when the worker, in,
// does not keep it).
function forcedReload() {
  const entry = performance.getEntriesByType('navigation')[0];
  return !!entry && entry.type === 'reload';
}
