// The web app in Safari's engine with the iPhone's rules (app.mjs explains
// how), when something goes wrong: a call, the page sent to the background,
// two tabs, no network, a file that does not come. Runs beside the other two
// files.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  app, appOnScreen, browser, find, goTo, iphone, openApp, probe, recordTake, setSite, sleep, soundAfter, tap, waitFor,
} from './app.mjs';

const phone = (what) => browser.run((what) => { window.__phone[what](); }, what);
const said = (words) => browser.run((words) =>
  [...document.querySelectorAll('flt-semantics')].some((e) =>
    (e.textContent + (e.getAttribute('aria-label') || '')).includes(words)), words);
const songsKept = () => browser.run(() =>
  JSON.parse(localStorage.getItem('flutter.songs') ?? '[]').map((s) => JSON.parse(s).title));

test('a song saved in another tab is not lost when this one saves', async () => {
  await openApp();
  // What another tab of the app wrote after this one had opened.
  await browser.run(() => localStorage.setItem('flutter.songs', JSON.stringify([
    JSON.stringify({ title: 'Other tab', key: 'C', chords: 'I-IV-V-I', bpm: 90, time_signature: '4/4', style: 'arpeggio' }),
  ])));
  await browser.run(() => { location.hash = '#/song?title=Ballad&key=G&chords=I-vi-IV-V&bpm=72'; });
  await tap(/^Save$/);
  await appOnScreen();
  await waitFor('the song kept', async () => (await songsKept()).includes('Ballad'), 10000);
  assert.deepEqual((await songsKept()).sort(), ['Ballad', 'Other tab']);
  assert.deepEqual((await probe()).errors, []);
});

test('with no network the tuning fork sounds, never heard before', async () => {
  await openApp();
  await waitFor('every recording kept', () => browser.runAsync(async () => {
    const name = (await caches.keys()).find((key) => key.startsWith('low-end-sounds-'));
    if (!name) return false;
    const kept = await (await caches.open(name)).keys();
    return kept.length > 200 && kept.some((r) => r.url.includes('/violin/'));
  }), 60000);
  await setSite({ offline: 1 });
  await browser.go(app);
  await appOnScreen();
  await goTo('Tuner');
  await sleep(1000);
  await soundAfter(() => tap(/^Play the A, /, { role: 'switch' }));
  assert.deepEqual((await probe()).errors, []);
});

test('a new version never keeps the files of the old one', async () => {
  await setSite({ cached: 1 });
  await openApp();
  await setSite({ version: 2 });
  await browser.go(app);
  await appOnScreen();
  const kept = await waitFor('the new version kept', () => browser.runAsync(async () => {
    const name = (await caches.keys()).find((key) => key.startsWith('low-end-v2-'));
    const page = name && await (await caches.open(name)).match('./');
    return page && /low-end-test-version" content="(\d+)"/.exec(await page.text())[1];
  }), 90000);
  assert.equal(kept, '2');
});

test('out of sight with nothing playing the sound rests, and a touch wakes it', async () => {
  await openApp();
  await goTo('Metronome');
  await soundAfter(() => tap(/^Start the metronome/));
  await tap(/^Stop the metronome/);
  await sleep(500);
  await phone('hide');
  // Safari may leave a context "running" and mute after the background
  // (WebKit bugs 276687, 263627, 291892): one put to rest and woken sounds.
  await waitFor('the engine at rest', () =>
    browser.run(() => window.lowEndAudioContext.state === 'suspended'), 3000);
  await phone('show');
  await soundAfter(() => tap(/^Start the metronome/));
  assert.equal(await said('interrupted'), false, 'taken for a call');
  assert.deepEqual((await probe()).errors, []);
});

test('a sound that Safari does not give back is said, not played mute', async () => {
  await openApp();
  await goTo('Metronome');
  await soundAfter(() => tap(/^Start the metronome/));
  await phone('interrupt');
  await waitFor('Resume', () => find(/^Resume$/), 10000);
  await tap(/^Resume$/);
  await waitFor('the metronome says so', () => said('is not giving Low End any sound'), 10000);
  assert.ok(await find(/^Start the metronome/), 'it looks as if it played');
  // Once the call is over it plays again.
  await phone('interruptionEnds');
  await soundAfter(() => tap(/^Start the metronome/));
  assert.deepEqual((await probe()).errors, []);
});

test('a call during a track pauses the Player, and Resume plays it again', async () => {
  await openApp();
  await recordTake();
  await tap(/^Play$/);
  await waitFor('the take playing', async () => (await probe()).plays.length > 0, 15000);
  await browser.run(() => { window.__phone.pauseTrack(window.__phone.elements.at(-1)); });
  const resume = await waitFor('Resume', () => find(/^Resume$/), 5000);
  assert.ok(await find(/^Play$/), 'the Player looks as if it played');
  await browser.tap(resume.x, resume.y);
  await waitFor('the take playing again', () =>
    browser.run(() => !window.__phone.elements.at(-1).paused), 5000);
  assert.deepEqual((await probe()).errors, []);
});

test('a track that Safari refuses to play does not look as if it played', async () => {
  await openApp();
  await recordTake();
  await browser.run(() => { window.__phone.refusePlay = true; });
  await tap(/^Play$/);
  await waitFor('Play offered again', async () => (await probe()).plays.length > 0 && find(/^Play$/), 5000);
  await browser.run(() => { window.__phone.refusePlay = false; });
  await sleep(500);
  await tap(/^Play$/);
  await waitFor('the take playing', async () => (await probe()).plays.includes('playing'), 5000);
  assert.deepEqual((await probe()).errors, []);
});

test('a call while the tuner listens: it says so, and a touch listens again', async () => {
  await openApp();
  await goTo('Tuner');
  await waitFor('a note on the dial', () => find(/^[A-G][♯♭#b]?\d/, { role: null }), 20000);
  await phone('interrupt');
  await waitFor('the tuner stopped', async () => !(await find(/^Pause$/)), 5000);
  await phone('interruptionEnds');
  await sleep(500);
  await tap(/^(Listen|Start|Try again)/);
  await waitFor('a note on the dial', () => find(/^[A-G][♯♭#b]?\d/, { role: null }), 20000);
  assert.deepEqual((await probe()).errors, []);
});

test('a call during a recording stops it and keeps the take', async () => {
  await openApp();
  await goTo('Player');
  await tap(/^Record$/);
  await waitFor('the microphone open', async () => (await probe()).mic.includes('open'), 15000);
  await sleep(2500);
  await phone('interrupt');
  await waitFor('the take in the Player', () => find(/^Temporary \d/), 10000);
  await phone('interruptionEnds');
  await tap(/^Play$/);
  await waitFor('the take playing', async () => (await probe()).plays.includes('playing'), 10000);
  assert.deepEqual((await probe()).errors, []);
});

test('an app that cannot start says so, instead of the lion for ever', async () => {
  if (!iphone) return;
  await setSite({ missing: 'main.dart.js' });
  await openApp({ link: '?' });
  await waitFor('the message', () => browser.run(() =>
    /Low End/.test(document.getElementById('trouble')?.textContent ?? '')), 30000);
  await setSite({ missing: '' });
  await browser.run(() => document.querySelector('#trouble button').click());
  await appOnScreen();
});
