// The web app in Safari's engine with the iPhone's rules (app.mjs explains
// how): it opens, each section sounds after a touch, the tuner gets the
// microphone. The Player's takes and tracks, and the app kept on the phone
// for no network: iphone_files_test.mjs, run beside this file.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  appOnScreen, browser, find, goTo, iphone, openApp, probe, sessionIs, setSite, sleep, soundAfter, tap, waitFor,
} from './app.mjs';

test('opens without errors, its sound set as music', async () => {
  await openApp();
  const notes = await probe();
  assert.deepEqual(notes.errors, []);
  assert.ok(await sessionIs('playback'));
});

test('Safari is offered the WebAssembly build, and keeps it offline', async () => {
  if (!iphone) return;
  await openApp({ storage: { lowEndEngine: '' } });
  const took = await browser.run(() => ({
    script: !!document.querySelector('script[src*="main.dart.js"]'),
    files: performance.getEntriesByType('resource').map((e) => e.name.split('/').pop()),
  }));
  assert.equal(took.script, false, 'no JavaScript build');
  assert.ok(took.files.includes('main.dart.wasm'), took.files.join(' '));
  assert.ok(took.files.includes('skwasm_heavy.wasm'), took.files.join(' '));
  const worker = await waitFor('the service worker', () => browser.run(() =>
    navigator.serviceWorker.getRegistration().then((r) => r?.active?.scriptURL ?? null)));
  assert.match(worker, /sw\.js\?motore=wasm$/);
});

test('Harmony sounds after a touch', async () => {
  await openApp();
  await goTo('Harmony');
  await soundAfter(() => tap(/^Play A\n/));
  assert.deepEqual((await probe()).errors, []);
});

test('the metronome sounds after a touch', async () => {
  await openApp();
  await goTo('Metronome');
  await soundAfter(() => tap(/^Start the metronome/));
  assert.deepEqual((await probe()).errors, []);
});

test('the tuner gets the microphone and reads a note', async () => {
  await openApp();
  await goTo('Tuner');
  // It listens as it comes on screen; a touch on the dial starts it if not.
  const listening = await waitFor('the tuner listening or offering to', async () =>
    (await find(/^Pause$/)) || (await find(/^(Listen|Start)/)), 15000);
  if (!/^Pause$/.test(listening.label)) await browser.tap(listening.x, listening.y);
  await waitFor('the microphone open', async () => (await probe()).mic.includes('open'), 15000);
  const notes = await probe();
  assert.deepEqual(notes.mic.filter((m) => m !== 'open'), [], 'the microphone was refused');
  assert.ok(await sessionIs('play-and-record'));
  // The mock microphone plays tones: a note is read.
  await waitFor('a note on the dial', () => find(/^[A-G][♯♭#b]?\d/, { role: null }), 15000);
  // Leaving the tuner gives the sound back to music.
  await goTo('Metronome');
  await waitFor('the session back to music', () => sessionIs('playback'), 10000);
  assert.deepEqual((await probe()).errors, []);
});

test('the tuning fork sounds the violin\'s A after a touch', async () => {
  await openApp();
  await goTo('Tuner');
  // The violin's recording is read and decoded (by the browser, else by the
  // engine) only now: then it sounds, and goes on sounding. Before the touch
  // the tuner is silent, so the sound heard is the violin's.
  const silent = (await probe()).sound;
  await sleep(1000);
  assert.equal((await probe()).sound, silent, 'a sound before the fork');
  await soundAfter(() => tap(/^Tuning fork, /, { role: 'switch' }));
  await sleep(2000);
  const sounding = (await probe()).sound;
  await sleep(1000);
  assert.ok((await probe()).sound > sounding, 'the violin went silent');
  assert.ok(await sessionIs('playback'), 'the fork plays as music');
  assert.deepEqual((await probe()).errors, []);
});

test('a sound cut by the phone offers Resume, which plays again', async () => {
  await openApp();
  await goTo('Metronome');
  await soundAfter(() => tap(/^Start the metronome/));
  // What Safari does for a call or the locked screen, as far as the page sees.
  await browser.run(() => { window.lowEndAudioContext.suspend(); });
  const resume = await waitFor('Resume', () => find(/^Resume$/), 10000);
  await soundAfter(() => browser.tap(resume.x, resume.y));
  assert.deepEqual((await probe()).errors, []);
});

test('the first opening sounds at once, and is not reloaded under the sound', async () => {
  // The worker waits until the sound has started: coming in just as the test
  // touches the note, it reloaded the page (as it should) and the touch was
  // lost, now and then.
  await setSite({ holdWorker: 1 });
  await openApp({ firstOpening: true });
  await goTo('Harmony');
  await soundAfter(() => tap(/^Play A\n/));
  // The page would reload itself once its worker is in, unless a sound has
  // started: this one must go on.
  await browser.run(() => { window.__iphoneSamePage = true; });
  await setSite({ holdWorker: 0 });
  await waitFor('the worker in', () => browser.run(() => !!navigator.serviceWorker.controller), 60000);
  await sleep(3000);
  assert.equal(await browser.run(() => window.__iphoneSamePage === true), true, 'the page reloaded while it played');
  assert.deepEqual((await probe()).errors, []);
});

test('a song sent opens on its page, also after the first reload, and stays if saved', async () => {
  const browser = await openApp({ link: 'song.html#title=Ballad&key=G&chords=I-vi-IV.V-I&bpm=72&time_signature=4/4&style=arpeggio' });
  assert.equal(await browser.run(() => document.getElementById('title').textContent), 'Ballad');
  await browser.run(() => document.getElementById('play').click());
  // The first opening reloads itself once its service worker is in: the page
  // of the song must come back.
  await waitFor('the page of the song under the worker', async () =>
    (await browser.run(() => window.crossOriginIsolated && !!navigator.serviceWorker.controller)) && find(/^Save$/), 90000);
  await sleep(1000);
  assert.ok(await find(/G major/), 'the key of the song');
  await soundAfter(() => tap(/^Listen$/));
  await tap(/^Save$/);
  await appOnScreen();
  assert.equal(await browser.run(() => location.hash.replace('#/', '')), '', 'the song has left the address');
  await tap(/^Songs$/);
  await waitFor('the song in the list', () => find(/^Ballad/), 10000);
  assert.deepEqual((await probe()).errors, []);
});

test('the tuner listens again when it comes back on screen', async () => {
  await openApp();
  await goTo('Tuner');
  await waitFor('the microphone open', async () => (await probe()).mic.includes('open'), 15000);
  await goTo('Metronome');
  await waitFor('the session back to music', () => sessionIs('playback'), 10000);
  const opened = (await probe()).mic.filter((m) => m === 'open').length;
  await goTo('Tuner');
  await waitFor('the microphone open again', async () =>
    (await probe()).mic.filter((m) => m === 'open').length > opened, 15000);
  await waitFor('a note on the dial', () => find(/^[A-G][♯♭#b]?\d/, { role: null }), 15000);
  assert.deepEqual((await probe()).errors, []);
});

test('after a no to the microphone the tuner says so and the sound stays music', async () => {
  await openApp({ storage: { iphoneMic: 'no' } });
  await goTo('Tuner');
  await waitFor('the microphone refused', async () => (await probe()).mic.includes('denied'), 15000);
  // The message says where to allow it, and offers to listen again.
  await waitFor('the message', () => find(/needs the microphone/, { role: null }), 10000);
  assert.ok(await sessionIs('playback'), 'a refused microphone left the session listening');
  // The metronome still plays.
  await goTo('Metronome');
  await soundAfter(() => tap(/^Start the metronome/));
  assert.deepEqual((await probe()).errors, []);
});

