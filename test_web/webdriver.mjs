// A small W3C WebDriver client for WebKitWebDriver, which drives WebKitGTK's
// MiniBrowser: Safari's engine on Linux.
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import { createServer } from 'node:net';
import os from 'node:os';
import path from 'node:path';

export const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

/// A port nobody uses now. Each test starts its own driver: on a fixed port
/// the next one could reach the previous driver while it was still closing
/// ("fetch failed" as the session started).
export const freePort = () => new Promise((resolve, reject) => {
  const server = createServer();
  server.unref();
  server.on('error', reject);
  server.listen(0, '127.0.0.1', () => {
    const { port } = server.address();
    server.close(() => resolve(port));
  });
});

export class WebKit {
  /// [features]: WebKit settings to switch on or off, as '+Name' or '-Name'.
  static async start({ port, features = [] } = {}) {
    port ??= await freePort();
    const driver = spawn('WebKitWebDriver', [`--port=${port}`], {
      env: { ...process.env, DISPLAY: process.env.DISPLAY ?? ':99' },
      stdio: 'ignore',
    });
    const base = `http://127.0.0.1:${port}`;
    let up = false;
    for (let i = 0; i < 100 && !up; i++) {
      try { await fetch(`${base}/status`); up = true; } catch { await sleep(100); }
    }
    if (!up) {
      driver.kill();
      throw new Error(`WebKitWebDriver did not start on port ${port}`);
    }
    const args = [
      '--automation',
      '--enable-media-stream=true',
      '--enable-mock-capture-devices=true',
      '--enable-write-console-messages-to-stdout=true',
    ];
    if (features.length) args.push(`--features=${features.join(',')}`);
    const binary = process.env.MINIBROWSER ??
      '/usr/lib/x86_64-linux-gnu/webkit2gtk-4.1/MiniBrowser';
    const reply = await (await fetch(`${base}/session`, {
      method: 'POST',
      body: JSON.stringify({ capabilities: { alwaysMatch: {
        browserName: 'MiniBrowser',
        'webkitgtk:browserOptions': { binary, args },
      } } }),
    })).json();
    const id = reply.value?.sessionId;
    if (!id) throw new Error(`No WebKit session: ${JSON.stringify(reply).slice(0, 300)}`);
    const browser = new WebKit();
    browser.driver = driver;
    browser.base = `${base}/session/${id}`;
    return browser;
  }

  async command(method, path, body) {
    const response = await fetch(this.base + path, {
      method, body: body === undefined ? undefined : JSON.stringify(body),
    });
    const json = await response.json().catch(() => ({}));
    if (json.value?.error) throw new Error(`${json.value.error}: ${json.value.message}`);
    return json.value;
  }

  go(url) { return this.command('POST', '/url', { url }); }

  /// Runs [fn] in the page with [args] and returns what it returns.
  run(fn, ...args) {
    return this.command('POST', '/execute/sync', {
      script: `return (${fn}).apply(null, arguments)`, args,
    });
  }

  /// Like [run], waiting for the promise [fn] returns.
  runAsync(fn, ...args) {
    return this.command('POST', '/execute/async', {
      script: `const done = arguments[arguments.length - 1];
        Promise.resolve((${fn}).apply(null, Array.from(arguments).slice(0, -1)))
          .then(done, (e) => done({ error: String(e) }));`,
      args,
    });
  }

  setWindow(width, height) {
    return this.command('POST', '/window/rect', { width, height, x: 0, y: 0 });
  }

  /// A tap, as the mouse: WebKitGTK turns WebDriver touches into it anyway.
  tap(x, y) {
    return this.command('POST', '/actions', { actions: [{
      type: 'pointer', id: 'finger', parameters: { pointerType: 'mouse' },
      actions: [
        { type: 'pointerMove', duration: 0, x: Math.round(x), y: Math.round(y), origin: 'viewport' },
        { type: 'pointerDown', button: 0 },
        { type: 'pause', duration: 60 },
        { type: 'pointerUp', button: 0 },
      ],
    }] });
  }

  async screenshot(file) {
    const png = await this.command('GET', '/screenshot');
    (await import('node:fs')).writeFileSync(file, Buffer.from(png, 'base64'));
  }

  async quit() {
    try { await fetch(this.base, { method: 'DELETE' }); } catch {}
    // Gone for good before the next test starts its own.
    if (this.driver.exitCode === null && this.driver.signalCode === null) {
      const gone = new Promise((r) => this.driver.once('exit', r));
      this.driver.kill();
      await Promise.race([gone, sleep(5000)]);
    }
  }
}

/// A WAV file of a held A at 440 Hz, two seconds, mono 16-bit: Chrome
/// loops it as the microphone. Written once, in the system's temporary
/// folder.
function heldA() {
  const file = path.join(os.tmpdir(), 'low-end-held-a-440.wav');
  if (fs.existsSync(file)) return file;
  const rate = 48000;
  const samples = rate * 2;
  const wav = Buffer.alloc(44 + samples * 2);
  wav.write('RIFF', 0);
  wav.writeUInt32LE(36 + samples * 2, 4);
  wav.write('WAVEfmt ', 8);
  wav.writeUInt32LE(16, 16);
  wav.writeUInt16LE(1, 20); // PCM
  wav.writeUInt16LE(1, 22); // mono
  wav.writeUInt32LE(rate, 24);
  wav.writeUInt32LE(rate * 2, 28);
  wav.writeUInt16LE(2, 32);
  wav.writeUInt16LE(16, 34);
  wav.write('data', 36);
  wav.writeUInt32LE(samples * 2, 40);
  // A whole number of periods (880 in 2 s), so the loop does not click.
  for (let i = 0; i < samples; i++) {
    wav.writeInt16LE(Math.round(16000 * Math.sin((2 * Math.PI * 440 * i) / rate)), 44 + i * 2);
  }
  fs.writeFileSync(file, wav);
  return file;
}

/// The same, for Chrome through ChromeDriver: the browser of the Android
/// phones that open the web app. Sound only after a touch, as on a phone;
/// the microphone allowed without asking, a fake one that plays a tone.
/// CHROMEDRIVER names the driver (GitHub's runners give its folder in
/// CHROMEWEBDRIVER), CHROME the browser.
export class Chrome extends WebKit {
  static async start({ port } = {}) {
    port ??= await freePort();
    const binary = process.env.CHROMEDRIVER ??
      (process.env.CHROMEWEBDRIVER ? `${process.env.CHROMEWEBDRIVER}/chromedriver` : 'chromedriver');
    const driver = spawn(binary, [`--port=${port}`], { stdio: 'ignore' });
    const base = `http://127.0.0.1:${port}`;
    for (let i = 0; i < 100; i++) {
      try { await fetch(`${base}/status`); break; } catch { await sleep(100); }
    }
    const options = {
      args: [
        '--headless=new',
        '--no-sandbox',
        '--window-size=412,915',
        '--autoplay-policy=user-gesture-required',
        '--use-fake-ui-for-media-stream',
        '--use-fake-device-for-media-stream',
        // Chrome's own fake microphone only beeps, too short for the tuner
        // to settle on a note: the tuner tests then failed now and then.
        // A held A (440 Hz, looped) is a note it always reads.
        `--use-file-for-fake-audio-capture=${heldA()}`,
      ],
    };
    if (process.env.CHROME) options.binary = process.env.CHROME;
    const reply = await (await fetch(`${base}/session`, {
      method: 'POST',
      body: JSON.stringify({ capabilities: { alwaysMatch: {
        browserName: 'chrome', 'goog:chromeOptions': options,
      } } }),
    })).json();
    const id = reply.value?.sessionId;
    if (!id) throw new Error(`No Chrome session: ${JSON.stringify(reply).slice(0, 300)}`);
    const browser = new Chrome();
    browser.driver = driver;
    browser.base = `${base}/session/${id}`;
    return browser;
  }

  /// A tap as a finger: Chrome passes WebDriver touches on as touches.
  tap(x, y) {
    return this.command('POST', '/actions', { actions: [{
      type: 'pointer', id: 'finger', parameters: { pointerType: 'touch' },
      actions: [
        { type: 'pointerMove', duration: 0, x: Math.round(x), y: Math.round(y), origin: 'viewport' },
        { type: 'pointerDown', button: 0 },
        { type: 'pause', duration: 60 },
        { type: 'pointerUp', button: 0 },
      ],
    }] });
  }
}
