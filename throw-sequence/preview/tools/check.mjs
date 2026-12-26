// Plays whole throws without a browser and checks what a player would notice going wrong.
//   node tools/check.mjs            runs every scenario side by side
//   node tools/check.mjs <name>     runs one: twice | early | preview | touch | slow
import { fork } from 'node:child_process'; import { fileURLToPath } from 'node:url';
import { boot, errors } from './run.mjs';
const FPS = 30, CLICK = 30;
const one = (v) => (Array.isArray(v) ? v[0] : v);
let bad = 0;
const ok = (c, what, got = '') => { if (!c) bad++; console.log((c ? '  ok   ' : '  FAIL ') + what + (c || got === '' ? '' : ' -> ' + got)); };

async function game(attrs) {
  const api = await boot(attrs);
  const g = {
    api, dt: 1 / 60,
    state: async () => one(await api.read('ThrowState')),
    texts: async () => one(await api.texts()).split('\n').filter(Boolean),
    camera: async () => one(await api.camera()),
    count: async () => +one(await api.stats()).match(/live=(\d+)/)[1],
    connections: async () => +one(await api.stats()).match(/connections=(\d+)/)[1],
    async step() { await api.advance(g.dt); await api.flush(); },
    async until(want, limit = 60) { for (let t = 0; t < limit; t += g.dt) { if ((await g.state()) === want) return t; await g.step(); } return -1; },
    // plays from the click to `frame`, counted as in the recording
    async to(frame, each) { while (g.at < frame) { await g.step(); g.at += g.dt * FPS; if (each) await each(g.at); } },
    async start(kind = 'Keyboard', key = 'Space') { await api.input(kind, key, 400, 300); g.at = CLICK; },
    // the trench goes up over several frames; a throw waits for it
    async ready() { for (let i = 0, last = -1; i < 4000; i++) { await g.step(); if (i % 30 === 0) { const n = await g.count(); if (n === last) return; last = n; } } },
  };
  return g;
}
const has = (list, t) => list.some((x) => x.endsWith('=' + t));
const once = (list) => { const names = list.filter((x) => /^(Odds|Multiplier|Heading|Name|Area)/.test(x)); return names.length <= 8; };

const scenarios = {
  // two throws in a row with someone hammering the button all the way through
  async twice() {
    const g = await game(); await g.ready(); g.dt = 1 / 30;
    const first = await g.texts(), n0 = await g.count(), c0 = await g.connections();
    ok(has(first, 'TAP TO THROW!') && has(first, '100x LUCK') && has(first, 'DETAILS'), 'aiming screen shows its labels', first.join(' | '));
    let peaks = [];
    for (let round = 1; round <= 2; round++) {
      console.log(' throw ' + round);
      await g.start(round === 1 ? 'Keyboard' : 'MouseButton1', round === 1 ? 'Space' : '');
      await g.step(); g.at += g.dt * FPS; ok((await g.state()) === 'throw', 'the click starts it');
      let next = 40; const mash = async (f) => { if (f > next && f < 740) { next += 12; await g.api.input('Keyboard', 'Space', 0, 0); await g.api.input('MouseButton1', '', 300, 300); } };
      await g.to(70, mash); let t = await g.texts(); ok(has(t, 'PERFECT!'), 'PERFECT! after the lock', t.join(' | '));
      await g.to(219.5, mash); t = await g.texts(); ok(has(t, '50.34X') && has(t, 'Nuclear Wasteland'), '50.34X in Nuclear Wasteland', t.join(' | '));
      await g.to(300, mash); t = await g.texts(); ok(has(t, '57.98X') && has(t, 'Eclipse Kingdom'), '57.98X at the landing', t.join(' | '));
      await g.to(400, mash); t = await g.texts(); ok(!has(t, 'Eclipse Kingdom') && t.some((x) => /1 in 3$/.test(x)), 'counter over the kingdom', t.join(' | '));
      await g.to(505, mash); t = await g.texts(); ok(has(t, '1 in 255') && has(t, 'INSANE LUCK!'), '1 in 255 at the container', t.join(' | '));
      await g.to(710, mash); t = await g.texts();
      ok(['IMPOSSIBLE!!!', '1 in 7,750,496', 'RUBY', 'CROWNBREAKER AUROCHS', 'INFINITE', '$15.5Ocd/s', '(x2)'].every((x) => has(t, x)), 'full result', t.join(' | '));
      ok(once(t), 'nothing on screen twice', t.join(' | ')); peaks.push(await g.count());
      const left = await g.until('aim', 5); ok(left >= 0, 'returns to the aiming screen');
      ok(Math.abs(g.at / FPS + left - 754 / FPS) < 0.1, 'and does so on time', (g.at / FPS + left).toFixed(2));
      await g.step(); t = await g.texts(); ok(t.join() !== '' && has(t, 'TAP TO THROW!') && !has(t, 'RUBY') && !t.some((x) => /1 in /.test(x)), 'aiming screen is clean again', t.join(' | '));
      const n = await g.count(); ok(n === n0, 'no instances left behind', n + ' against ' + n0);
      ok((await g.connections()) === c0, 'no connections left behind');
    }
    ok(peaks[0] === peaks[1], 'second reveal builds nothing extra', peaks.join(' against '));
  },
  // a click while the far areas are still going up must not be lost
  async early() {
    const g = await game(); g.dt = 1 / 30; await g.step(); await g.start(); await g.step(); ok((await g.state()) === 'aim', 'still building');
    const t0 = Date.now(), waited = await g.until('throw', 20); ok(waited >= 0, 'the throw follows by itself'); console.log('  waited ' + ((Date.now() - t0) / 1000).toFixed(1) + ' s');
    await g.to(712); ok(has(await g.texts(), 'CROWNBREAKER AUROCHS'), 'and plays to the end');
  },
  // the fixed run must repeat exactly
  async preview() {
    const g = await game({ ThrowPreview: true }); g.dt = 1 / 30; const runs = [];
    for (let k = 0; k < 2; k++) {
      ok((await g.until('throw')) >= 0, 'run ' + (k + 1) + ' starts by itself'); g.at = CLICK; const seen = [];
      for (const f of [45, 90, 109, 160, 220, 270, 330, 450, 520, 560, 640, 700]) { await g.to(f); seen.push((await g.camera()) + ' ' + (await g.texts()).filter((x) => /^(Multiplier|Area|Odds)/.test(x)).join('|')); }
      runs.push(seen); await g.until('aim', 5);
    }
    const d = runs[0].findIndex((x, i) => x !== runs[1][i]); ok(d < 0, 'both runs identical at 12 frames', d < 0 ? '' : runs[0][d] + ' / ' + runs[1][d]);
  },
  // a phone that is turned round in the middle of the flight
  async touch() {
    const g = await game(); await g.api.resize(844, 390); await g.ready(); g.dt = 1 / 30;
    await g.start('Touch', ''); await g.to(200); await g.api.resize(390, 844); await g.to(600); await g.api.resize(1920, 1080); await g.to(712);
    const t = await g.texts(); ok(has(t, 'CROWNBREAKER AUROCHS'), 'finishes after two resizes', t.join(' | ')); ok((await g.until('aim', 5)) >= 0, 'returns to the aiming screen');
  },
  // ten frames a second: every cue still has to fire
  async slow() {
    const g = await game(); await g.ready(); const n0 = await g.count(); g.dt = 0.1; await g.start(); const heads = new Set(), zones = new Set();
    await g.to(750, async () => { for (const x of await g.texts()) { if (/^Heading/.test(x)) heads.add(x.split('=')[1]); if (/^Area/.test(x)) zones.add(x.split('=')[1]); } });
    ok(heads.size === 6, 'all six headings appear', [...heads].join(', ')); ok(zones.size >= 17, 'areas pass by', zones.size + '');
    ok((await g.until('aim', 5)) >= 0, 'returns to the aiming screen'); await g.step(); ok((await g.count()) === n0, 'no instances left behind');
  },
};

const pick = process.argv[2];
if (pick) {
  const t0 = Date.now(); await scenarios[pick]();
  ok(errors() === 0, 'no Luau errors', errors() + ''); console.log(' ' + ((Date.now() - t0) / 1000).toFixed(0) + ' s'); process.exit(bad ? 1 : 0);
}
let failed = 0;
await Promise.all(Object.keys(scenarios).map((name) => new Promise((done) => {
  const p = fork(fileURLToPath(import.meta.url), [name], { silent: true }); let out = ''; p.stdout.on('data', (d) => (out += d)); p.stderr.on('data', (d) => (out += d));
  p.on('exit', (code) => { if (code) failed++; console.log('[' + name + '] ' + (code ? 'FAILED' : 'passed') + '\n' + out.trimEnd()); done(); });
})));
console.log(failed ? failed + ' scenario(s) failed' : 'all scenarios passed'); process.exit(failed ? 1 : 0);
