// The web app in Safari's engine with the iPhone's rules (app.mjs explains
// how): the Player's takes and tracks, and the app kept on the phone for
// no network and for a new version. Runs beside iphone_test.mjs.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  app, appOnScreen, audioElements, browser, exportTake, find, goTo, openApp, probe, recordTake,
  sessionIs, setSite, sleep, soundAfter, tap, waitFor,
} from './app.mjs';

test('the Player records a take with REC and plays it', async () => {
  await openApp();
  await goTo('Player');
  await tap(/^Record$/);
  await waitFor('the microphone open', async () => (await probe()).mic.includes('open'), 15000);
  assert.deepEqual((await probe()).mic.filter((m) => m !== 'open'), [], 'the microphone was refused');
  await sleep(2500);
  await tap(/^Stop$/, { role: null });
  // The take opens in the Player, ready to play.
  await waitFor('the take in the Player', () => find(/^Temporary \d/), 15000);
  assert.ok(await sessionIs('playback'));
  await tap(/^Play$/);
  await waitFor('the take playing', async () => (await probe()).plays.length > 0, 15000);
  assert.deepEqual((await probe()).plays.filter((p) => p !== 'playing'), [], 'the audio element was refused');
  assert.deepEqual((await probe()).errors, []);
});

test('Choose a track asks for audio files, not for photos and videos', async () => {
  await openApp();
  await goTo('Player');
  await tap(/^Choose a track$/);
  const accept = await waitFor('the file chooser', async () => (await probe()).choosers[0], 10000);
  assert.ok(!/audio\/\*/.test(accept), `accept="${accept}" makes Safari on the iPhone offer photos and videos`);
  for (const extension of ['.mp3', '.m4a', '.wav']) assert.ok(accept.includes(extension), `${extension} missing from "${accept}"`);
});

test('with no network it opens again from the phone, and plays', async () => {
  await openApp();
  await setSite({ offline: 1 });
  await browser.go(app);
  await appOnScreen();
  await goTo('Metronome');
  await soundAfter(() => tap(/^Start the metronome/));
  await goTo('Tuner');
  // The metronome plays: the tuner waits for a touch to listen.
  await tap(/^Listen/);
  await waitFor('the microphone open', async () => (await probe()).mic.includes('open'), 15000);
  await waitFor('a note on the dial', () => find(/^[A-G][♯♭#b]?\d/, { role: null }), 15000);
  assert.deepEqual((await probe()).errors, []);
});

test('a new version is kept whole, then opens in place of the old one', async () => {
  await openApp();
  const keys = () => browser.runAsync(() => caches.keys());
  const old = (await keys()).filter((key) => !key.startsWith('low-end-sounds-'));
  // The piano recordings start being kept once the app is up.
  const sounds = await waitFor('the recordings being kept', async () =>
    (await keys()).find((key) => key.startsWith('low-end-sounds-')), 30000);
  assert.equal(old.length, 1, `one version kept, not ${old}`);
  await setSite({ version: 2 });
  // The browser looks for a new worker at each opening; the page open
  // meanwhile goes on.
  await browser.go(app);
  await appOnScreen();
  await waitFor('the new version kept, the old one thrown away', async () => {
    const now = await keys();
    return now.some((key) => key.startsWith('low-end-v2-')) && !now.includes(old[0]);
  }, 90000);
  assert.ok((await keys()).includes(sounds), 'the recordings were thrown away too');
  await browser.go(app);
  await appOnScreen();
  const version = () => document.querySelector('meta[name="low-end-test-version"]').content;
  assert.equal(await browser.run(version), '2');
  await goTo('Metronome');
  await soundAfter(() => tap(/^Start the metronome/));
  assert.deepEqual((await probe()).errors, []);
});

test('a take is saved as a sound file, under its name', async () => {
  await openApp();
  await recordTake();
  await exportTake('Save');
  const saved = await waitFor('the file saved', async () => {
    const file = (await probe()).downloads[0];
    return file && file.size !== null ? file : null;
  }, 10000);
  assert.match(saved.name, /\.wav$/);
  assert.equal(saved.type, 'audio/wav');
  assert.ok(saved.size > 44 + 1000, `${saved.size} bytes: an empty take`);
  await waitFor('the take marked saved', () => find(/^Saved/), 10000);
  assert.deepEqual((await probe()).errors, []);
});

test('a take is shared as a sound file, from the touch', async () => {
  await openApp();
  await recordTake();
  await exportTake('Share');
  const shared = await waitFor('the take shared', async () => (await probe()).shares[0], 10000);
  assert.notEqual(shared.active, false, 'shared after the touch had ended: Safari refuses it');
  assert.equal(shared.files.length, 1);
  assert.match(shared.files[0].name, /\.wav$/);
  assert.equal(shared.files[0].type, 'audio/wav');
  assert.ok(shared.files[0].size > 44 + 1000, `${shared.files[0].size} bytes: an empty take`);
  assert.deepEqual((await probe()).errors, []);
});

test('a browser that cannot share says to save the file instead', async () => {
  await openApp({ storage: { iphoneShare: 'no' } });
  await recordTake();
  await exportTake('Share');
  // A notice at the top, read out by VoiceOver: in the page's text.
  await waitFor('the message', () => browser.run(() =>
    document.body.innerText.includes('cannot share audio files') ||
    [...document.querySelectorAll('flt-semantics')].some((e) => /cannot share audio files/.test(e.textContent + (e.getAttribute('aria-label') || '')))), 10000);
  assert.deepEqual((await probe()).errors, []);
});

test('the QR code of a song is sent as a picture, and read back from one', async () => {
  await openApp({ link: '#/song?title=Ballad&artist=Low%20End&key=G&chords=I-vi-IV.V-I&bpm=72' });
  // The first opening reloads itself once its service worker is in.
  await waitFor('the page of the song under the worker', async () =>
    (await browser.run(() => window.crossOriginIsolated && !!navigator.serviceWorker.controller)) && find(/^Save$/), 90000);
  await sleep(1000);
  // The picture shared is kept, and is what the chooser then gives.
  await browser.run(() => {
    const share = navigator.share;
    navigator.share = function (data) {
      window.__sent = data;
      return share.call(this, data);
    };
    const click = HTMLInputElement.prototype.click;
    HTMLInputElement.prototype.click = function () {
      click.call(this);
      if (this.type !== 'file') return;
      const chosen = new DataTransfer();
      chosen.items.add(window.__sent.files[0]);
      this.files = chosen.files;
      this.dispatchEvent(new Event('change'));
    };
  });
  await tap(/^Share$/);
  await waitFor('the button that sends', () => find(/^Send$/), 10000);
  // The picture is drawn as the page opens.
  await sleep(2000);
  await tap(/^Send$/);
  const shared = await waitFor('the picture shared', async () => (await probe()).shares[0], 10000);
  assert.notEqual(shared.active, false, 'shared after the touch had ended: Safari refuses it');
  assert.equal(shared.files[0].name, 'Ballad.png');
  assert.equal(shared.files[0].type, 'image/png');
  assert.match(await browser.run(() => window.__sent.text), /^Ballad – Low End\n[\s\S]*song\.html#title=Ballad/);
  await tap(/^Back$/);
  await tap(/^Close$/);
  await appOnScreen();
  await tap(/^Songs$/);
  // The sheet, its page and the menu each stop before they are touched.
  await sleep(800);
  await tap(/^My songs/, { role: 'tab' });
  await sleep(800);
  await tap(/^Import$/);
  await sleep(500);
  await tap(/^From a picture/, { role: null });
  assert.equal(await waitFor('the chooser', async () => (await probe()).choosers[0], 10000), 'image/*');
  await waitFor('the page of the song read', () => find(/^Save$/), 20000);
  await tap(/^Save$/);
  await appOnScreen();
  await tap(/^Songs$/);
  await waitFor('the song in the list', () => find(/^Ballad/), 10000);
  assert.deepEqual((await probe()).errors, []);
});

test('a take played to its end then loops between A and B', async () => {
  await openApp();
  // The audio elements the page plays, to see where the take is.
  await browser.run(() => {
    const play = HTMLMediaElement.prototype.play;
    window.__audioElements = [];
    HTMLMediaElement.prototype.play = function () {
      if (!window.__audioElements.includes(this)) window.__audioElements.push(this);
      return play.call(this);
    };
    // Nothing here is the phone stopping the track (bootstrap).
    const cut = window.lowEndTrackCut;
    window.__cuts = 0;
    window.lowEndTrackCut = () => { window.__cuts++; cut(); };
  });
  await goTo('Player');
  await tap(/^Record$/);
  await waitFor('the microphone open', async () => (await probe()).mic.includes('open'), 15000);
  await sleep(4000);
  await tap(/^Stop$/, { role: null });
  await waitFor('the take in the Player', () => find(/^Temporary \d/), 15000);
  // Heard to its end once, A marked on the way.
  await tap(/^Play$/);
  await sleep(1000);
  await tap(/^Mark start$/);
  await waitFor('the end of the take', () => find(/^Play$/), 15000);
  await tap(/^Mark end$/);
  await waitFor('the passage', () => find(/^Loop active$/, { role: 'switch' }), 5000);
  const end = await find(/^End /, { role: null });
  const b = Number(/(\d+):(\d+\.\d+)/.exec(end.label).slice(1).reduce((m, s) => m * 60 + Number(s), 0));
  await tap(/^Play$/);
  // Safari left the player still after the end: the passage played on past
  // B to the end of the take, and then nothing.
  await waitFor('the passage playing', async () => !(await audioElements()).at(-1).paused, 5000);
  let turned = false;
  let last = 0;
  for (let i = 0; i < 16; i++) {
    await sleep(250);
    const take = (await audioElements()).at(-1);
    assert.ok(!take.paused, `the take stopped at ${take.at} s`);
    assert.ok(take.at < b + 0.5, `the take went on past B (${b} s) to ${take.at} s`);
    if (take.at < last) turned = true;
    last = take.at;
  }
  assert.ok(turned, 'the passage never started again from A');
  assert.equal(await browser.run(() => window.__cuts), 0, 'taken for a call');
  assert.deepEqual((await probe()).errors, []);
});
