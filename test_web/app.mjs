// What the web app's tests share (iphone_test.mjs, iphone_files_test.mjs,
// iphone_trouble_test.mjs):
// the test server, a browser with the iPhone's rules, and the helpers that
// open the app, find its controls and listen for its sound.
//
// The web app runs in Safari's engine (WebKit, through WebKitGTK's
// MiniBrowser), with the iPhone's rules on: sound only after a touch, for Web
// Audio and for audio elements, and the audio session that refuses the
// microphone while it says music only (iphone.js). Each test opens the app as
// a player does from the second opening on: under its service worker,
// cross-origin isolated.
//
// Safari takes the app in WebAssembly with Skwasm (web/flutter_bootstrap.js),
// but WebKitGTK cannot hand Skwasm its canvas (DataCloneError on the
// OffscreenCanvas), so these tests run the JavaScript build, the one an
// older Safari takes, and one test checks that Safari's engine is offered the
// WebAssembly build. How Skwasm draws in Safari only an iPhone tells
// (docs/web.md, check 10).
//
// Each test file is a process of its own, with its own server and browser:
// node --test runs the files side by side, so the tests take half the time.
//
// Usage (docs/web.md, "Tests in Safari's engine"):
//   flutter build web --wasm --release --no-web-resources-cdn --base-href /low-end/
//   dart run tool/web_offline.dart build/web
//   xvfb-run -a node --test test_web/iphone_test.mjs test_web/iphone_files_test.mjs test_web/iphone_trouble_test.mjs
// LOW_END_WEB_FEATURES=+Name,-Name switches more WebKit settings (MiniBrowser
// --features=help lists them). LOW_END_WEB=<dir> tests another build; LOW_END_WEB_SHOTS=<dir> keeps a
// screenshot and the page's notes of each failed test there.
import { before, after, afterEach } from 'node:test';
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Chrome, WebKit, sleep } from './webdriver.mjs';
export { sleep };

const here = path.dirname(fileURLToPath(import.meta.url));
const build = process.env.LOW_END_WEB ?? path.join(here, '..', 'build', 'web');
const shots = process.env.LOW_END_WEB_SHOTS;
// LOW_END_WEB_BROWSER=chrome runs the same tests in Chrome, as on an Android
// phone: without the iPhone's audio session, so its checks are left out.
export const iphone = process.env.LOW_END_WEB_BROWSER !== 'chrome';
export let app;
let site;

let server;
export let browser;

before(async () => {
  assert.ok(fs.existsSync(path.join(build, 'sw.js')),
    `No web build with its service worker in ${build}: see the usage above.`);
  // On a free port: a server left from another run would be tested instead.
  server = spawn(process.execPath, [path.join(here, 'server.mjs'), build], { stdio: ['ignore', 'pipe', 'inherit'] });
  const port = await new Promise((resolve, reject) => {
    server.stdout.on('data', (data) => {
      const found = /on (\d+)/.exec(String(data));
      if (found) resolve(found[1]);
    });
    server.on('exit', () => reject(new Error('The test server did not start.')));
  });
  site = `http://localhost:${port}/__site`;
  app = `http://localhost:${port}/low-end/`;
});

after(() => server?.kill());

afterEach(async (t) => {
  await setSite({ offline: 0, version: 1, holdWorker: 0, cached: 0, missing: '' });
  if (!browser) return;
  if (shots && t.passed === false) {
    fs.mkdirSync(shots, { recursive: true });
    const name = t.name.replace(/[^a-z0-9]+/gi, '_');
    await browser.screenshot(path.join(shots, `${name}.png`)).catch(() => {});
    const notes = { probe: await probe().catch(String), controls: await browser.run(labelsNow).catch(String) };
    fs.writeFileSync(path.join(shots, `${name}.json`), JSON.stringify(notes, null, 1));
  }
  await browser.quit();
  browser = null;
});

/// A new browser with the iPhone's touch rules (in Chrome, a phone's), and the
/// app opened in it.
/// With [firstOpening] the test goes on as soon as the app is on screen,
/// before its service worker is in; [storage] is put in the page's
/// localStorage first (iphoneMic: 'no' for a player who refuses the
/// microphone, see iphone.js). In WebKit the page takes the JavaScript build
/// unless [storage] says otherwise (see the top of this file). With [link], a
/// page of the site is opened in the app's place, and not waited for.
export async function openApp({ firstOpening = false, storage = {}, link = '' } = {}) {
  if (iphone) storage = { lowEndEngine: 'js', ...storage };
  browser = iphone
    ? await WebKit.start({ features: ['+RequiresUserGestureForAudioPlayback', '+RequiresUserGestureForMediaPlayback', ...(process.env.LOW_END_WEB_FEATURES ?? '').split(',').filter(Boolean)] })
    : await Chrome.start();
  await browser.setWindow(412, 915).catch(() => {});
  await browser.go(`${app}__blank.html`);
  await browser.run((storage) => {
    localStorage.clear();
    for (const [key, value] of Object.entries(storage)) localStorage.setItem(key, value);
    // English, with the first-opening guide and hints already seen.
    for (const [key, value] of Object.entries({ seen_guide: true, seen_swipe_hint: true, language: 'en' })) {
      localStorage.setItem(`flutter.${key}`, JSON.stringify(value));
    }
  }, storage);
  await browser.go(app + link);
  if (!link) await appOnScreen({ firstOpening });
  return browser;
}

/// Waits for the app on screen, under its service worker unless [firstOpening].
export async function appOnScreen({ firstOpening = false } = {}) {
  // The first opening reloads itself once its service worker is in.
  await waitFor('the app on screen', () => browser.run((firstOpening) =>
    (firstOpening || (window.crossOriginIsolated && !!navigator.serviceWorker.controller)) &&
    !document.getElementById('loading') && document.querySelectorAll('flt-semantics[role="tab"]').length === 4,
  firstOpening), 90000);
  await sleep(1000);
}

/// Changes the site, as server.mjs explains: offline, or a new version.
export async function setSite(state) {
  if (!site) return;
  await fetch(`${site}?${new URLSearchParams(state)}`);
}

/// The page's accessible controls: label, role and centre. Run in the page.
function labelsNow() {
  return [...document.querySelectorAll('flt-semantics')]
    .filter((e) => e.getAttribute('role') || e.getAttribute('aria-label'))
    .map((e) => {
      const r = e.getBoundingClientRect();
      return { label: (e.getAttribute('aria-label') || e.textContent || '').trim(), role: e.getAttribute('role'),
        x: r.x + r.width / 2, y: r.y + r.height / 2, w: r.width };
    })
    .filter((e) => e.w > 0);
}

export async function find(pattern, { role = 'button', last = false } = {}) {
  const all = await browser.run(labelsNow);
  const matches = all.filter((c) => (!role || c.role === role) && pattern.test(c.label));
  const found = last ? matches.at(-1) : matches[0];
  return found ?? null;
}

export async function tap(pattern, options) {
  const control = await waitFor(`a control ${pattern}`, () => find(pattern, options), 15000);
  await browser.tap(control.x, control.y);
  return control;
}

export async function waitFor(what, check, timeout = 20000) {
  const end = Date.now() + timeout;
  let last;
  while (Date.now() < end) {
    try {
      last = await check();
      if (last) return last;
    } catch (error) {
      last = error;
    }
    await sleep(200);
  }
  throw new Error(`Waited ${timeout / 1000} s for ${what}; last: ${String(last).slice(0, 300)}`);
}

export const probe = () => browser.run(() => JSON.parse(JSON.stringify(window.__iphone)));
/// Whether the audio session is of [type]: always, in Chrome, which has none.
export const sessionIs = async (type) => !iphone || (await browser.run(() => navigator.audioSession.type)) === type;

/// Opens a section from its tab, and waits for the slide to end: a touch
/// while the sections slide is taken for the slide.
export async function goTo(section) {
  await tap(new RegExp(`^${section}$`), { role: 'tab' });
  await sleep(1500);
}

export async function soundAfter(action) {
  const before = (await probe()).sound;
  await action();
  return waitFor('a sound', async () => (await probe()).sound > before, 20000);
}
/// Records a take of a few seconds in the Player, which opens it.
export async function recordTake() {
  await goTo('Player');
  await tap(/^Record$/);
  await waitFor('the microphone open', async () => (await probe()).mic.includes('open'), 15000);
  await sleep(2500);
  await tap(/^Stop$/, { role: null });
  await waitFor('the take in the Player', () => find(/^Temporary \d/), 15000);
}

/// Saves or shares the take under the name the dialog offers.
export async function exportTake(action) {
  await tap(new RegExp(`^${action}$`));
  await waitFor('the dialog with the name', () => find(/^/, { role: 'alertdialog' }), 10000);
  await sleep(1000);
  // The dialog's button, after the row's one it covers.
  await tap(new RegExp(`^${action}$`), { last: true });
}

/// The audio elements played, the last one played last: where each is and
/// whether it plays.
export const audioElements = () => browser.run(() => (window.__audioElements ?? [])
  .map((e) => ({ at: e.currentTime, paused: e.paused })));

