// Plays whole throws without a browser and checks what a player would notice going wrong.
//   node tools/check.mjs            runs every scenario side by side
//   node tools/check.mjs <name>     runs one: fixed | play | early | preview | touch | slow | plaza | silence
import { fork } from 'node:child_process'; import { fileURLToPath } from 'node:url';
import { boot, errors } from './run.mjs';
const FPS = 30, CLICK = 30;
const one = (v) => (Array.isArray(v) ? v[0] : v);
let bad = 0;
const ok = (c, what, got = '') => { if (!c) bad++; console.log((c ? '  ok   ' : '  FAIL ') + what + (c || got === '' ? '' : ' -> ' + got)); };

async function game(attrs, save) {
  const api = await boot(attrs); if (save) await api.putSave(save);
  const g = {
    api, dt: 1 / 60,
    state: async () => one(await api.read('ThrowState')),
    texts: async () => one(await api.texts()).split('\n').filter(Boolean),
    label: async (n) => (await g.texts()).find((x) => x.startsWith(n + '='))?.slice(n.length + 1),
    camera: async () => one(await api.camera()),
    count: async () => +one(await api.stats()).match(/live=(\d+)/)[1],
    connections: async () => +one(await api.stats()).match(/connections=(\d+)/)[1],
    async step() { await api.advance(g.dt); await api.flush(); },
    async wait(sec) { for (let t = 0; t < sec; t += g.dt) await g.step(); },
    async until(want, limit = 60) { for (let t = 0; t < limit; t += g.dt) { if ((await g.state()) === want) return t; await g.step(); } return -1; },
    async sees(re, limit = 40) { for (let t = 0; t < limit; t += g.dt) { const x = (await g.texts()).find((x) => re.test(x)); if (x) return x.split('=')[1]; await g.step(); } return null; },
    // plays from the click to `frame`, counted as in the recording
    async to(frame, each) { while (g.at < frame) { await g.step(); g.at += g.dt * FPS; if (each) await each(g.at); } },
    async start(kind = 'Keyboard', key = 'Space') { await api.input(kind, key, 400, 300); g.at = CLICK; },
    async fixed() { await api.input('Keyboard', 'P', 0, 0); const t = await g.until('throw', 10); g.at = CLICK; return t; },
    async click(name, kind = 'MouseButton1') { const at = one(await api.find(name)); if (!at) return false; await api.input(kind, '', ...at.split(' ').map(Number)); await g.wait(0.25); return true; },
    async perfect(kind = 'Keyboard') { for (let i = 0; i < 400 && !(await g.texts()).some((x) => /=\+(18|19|20)$/.test(x)); i++) await g.step(); await api.input(kind, kind === 'Keyboard' ? 'Space' : '', 400, 300); await g.step(); return (await g.state()) === 'throw'; },
    // the trench goes up over several frames; a throw waits for it
    async ready() { for (let i = 0, last = -1; i < 4000; i++) { await g.step(); if (i % 30 === 0) { const n = await g.count(); if (n === last) return; last = n; } } },
  };
  return g;
}
const has = (list, t) => list.some((x) => x.endsWith('=' + t));
const once = (list) => { const names = list.filter((x) => /^(Odds|Multiplier|Heading|Name|Area)/.test(x)); return names.length <= 8; };

const scenarios = {
  // the run from the recording, twice, with someone hammering the button all the way through
  async fixed() {
    const g = await game(); await g.ready(); g.dt = 1 / 30;
    const first = await g.texts(), n0 = await g.count(), c0 = await g.connections();
    ok(has(first, 'TAP TO THROW!') && has(first, '100x LUCK') && has(first, 'DETAILS'), 'aiming screen shows its labels', first.join(' | '));
    let peaks = [];
    for (let round = 1; round <= 2; round++) {
      console.log(' run ' + round); ok((await g.fixed()) >= 0, 'P starts it');
      let next = 40; const mash = async (f) => { if (f > next && f < 740) { next += 12; await g.api.input('Keyboard', 'Space', 0, 0); await g.api.input('MouseButton1', '', 300, 300); } };
      await g.to(70, mash); let t = await g.texts(); ok(has(t, 'PERFECT!') && has(t, '+20 POWER') && !has(t, 'SHOP'), 'PERFECT! after the lock, no menu', t.join(' | '));
      await g.to(219.5, mash); t = await g.texts(); ok(has(t, '50.34X') && has(t, 'Nuclear Wasteland'), '50.34X in Nuclear Wasteland', t.join(' | '));
      await g.to(300, mash); t = await g.texts(); ok(has(t, '57.98X') && has(t, 'Eclipse Kingdom'), '57.98X at the landing', t.join(' | '));
      await g.to(400, mash); t = await g.texts(); ok(!has(t, 'Eclipse Kingdom') && t.some((x) => /1 in 3$/.test(x)), 'counter over the kingdom', t.join(' | '));
      await g.to(505, mash); t = await g.texts(); ok(has(t, '1 in 255') && has(t, 'INSANE LUCK!'), '1 in 255 at the container', t.join(' | '));
      await g.to(710, mash); t = await g.texts();
      ok(['IMPOSSIBLE!!!', '1 in 7,750,496', 'RUBY', 'CROWNBREAKER AUROCHS', 'INFINITE', '$15.5Ocd/s', '(x2)'].every((x) => has(t, x)), 'full result', t.join(' | '));
      ok(once(t), 'nothing on screen twice', t.join(' | ')); peaks.push(await g.count());
      const left = await g.until('aim', 5); ok(left >= 0, 'returns to the aiming screen');
      ok(Math.abs(g.at / FPS + left - 754 / FPS) < 0.15, 'and does so on time', (g.at / FPS + left).toFixed(2));
      await g.step(); t = await g.texts(); ok(has(t, 'TAP TO THROW!') && !has(t, 'RUBY') && !t.some((x) => /1 in /.test(x)), 'aiming screen is clean again', t.join(' | '));
      const n = await g.count(); ok(n === n0, 'no instances left behind', n + ' against ' + n0);
      ok((await g.connections()) === c0, 'no connections left behind');
    }
    ok(peaks[0] === peaks[1], 'second reveal builds nothing extra', peaks.join(' against '));
  },
  // a new player's first minutes
  async play() {
    const g = await game(); await g.ready(); g.dt = 1 / 30; const n0 = await g.count(), c0 = await g.connections();
    ok((await g.label('Cash')) === '$0', 'starts with nothing', await g.label('Cash'));
    ok(await g.perfect(), 'the first throw starts'); await g.wait(1.5); ok(has(await g.texts(), 'PERFECT!'), 'it is a PERFECT!'); ok(!has(await g.texts(), 'SHOP'), 'the menu steps aside');
    const got = await g.sees(/^Income=.*\/s$|\$.*\/s$/), t = await g.texts(); ok(got, 'a creature with its income appears', t.join(' | ')); ok(once(t), 'nothing on screen twice', t.join(' | '));
    ok(/\d/.test(t.find((x) => /1 in /.test(x)) ?? ''), 'and its odds'); ok(!has(t, 'DETAILS') && !has(t, 'TAP TO THROW!'), 'the aiming labels are gone', t.join(' | '));
    await g.wait(0.7); await g.api.input('MouseButton1', '', 300, 300); ok((await g.until('aim', 1)) >= 0, 'a tap cuts the result short'); await g.wait(0.3);
    const rate = await g.label('Rate'); ok(rate === '+' + got.replace(/ .*/, ''), 'the creature earns what the reveal said', rate + ' against ' + got);
    ok((await g.texts()).some((x) => /^Toast=New creature: /.test(x)), 'it is announced as new');
    const a = await g.label('Cash'); await g.wait(2); ok(a !== (await g.label('Cash')), 'cash counts up');
    ok((await g.count()) - n0 <= 60 && (await g.connections()) === c0, 'nothing is left behind', (await g.count()) - n0);
    for (let i = 0; i < 40; i++) await g.wait(0.5); // earn a little
    ok(await g.click('Open_shop'), 'the shop opens'); ok(has(await g.texts(), 'STRONG ARM') && has(await g.texts(), 'Level 0'), 'with its cards');
    const s0 = await g.state(); await g.api.input('MouseButton1', '', 640, 360); await g.step(); ok((await g.state()) === s0, 'a click on the window does not throw');
    await g.api.input('Keyboard', 'Space', 0, 0); await g.step(); ok((await g.state()) === 'aim', 'nor does Space while it is open');
    ok(await g.click('Buy_arm') && has(await g.texts(), 'Level 1'), 'buying Strong Arm works', (await g.texts()).filter((x) => /Card|Toast|Cash/.test(x)).join(' | '));
    ok(await g.click('Close_shop') && !has(await g.texts(), 'STRONG ARM'), 'the shop closes');
    ok(await g.click('DetailsHit') && (await g.texts()).some((x) => /^CellOdds=1 in 7\.75M/.test(x)), 'DETAILS lists the odds'); await g.click('Close_creatures');
    ok(await g.click('PlaqueHit') && has(await g.texts(), 'LUCKY CARROT'), 'the plaque leads to the shop when there are no carrots'); await g.click('Close_shop');
    ok(await g.click('Open_rebirth') && (await g.texts()).some((x) => /Income x1 .*x2/.test(x)), 'rebirth window'); await g.click('DoRebirth'); ok(await g.sees(/=Not enough cash/, 12), 'too expensive says so'); await g.click('Close_rebirth');
    ok(await g.perfect(), 'second throw'); ok(await g.sees(/\$.*\/s$/), 'second creature'); ok((await g.until('aim', 8)) >= 0, 'and back by itself'); await g.wait(0.3);
    ok((await g.label('Strength')) === '150', 'strength grew by 20 and then 30', (await g.texts()).join(' | '));
  },
  // a click while the far areas are still going up must not be lost
  async early() {
    const g = await game(); g.dt = 1 / 30; await g.wait(0.5); await g.start(); await g.step(); ok((await g.state()) === 'aim', 'still building');
    const t0 = Date.now(), waited = await g.until('throw', 20); ok(waited >= 0, 'the throw follows by itself'); console.log('  waited ' + ((Date.now() - t0) / 1000).toFixed(1) + ' s');
    ok(await g.sees(/\$.*\/s$/), 'and plays to the end');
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
  // a phone that is turned round in the middle of the flight; buttons still where they are drawn
  async touch() {
    const g = await game({}, 'strength=11433;carrots=3;throws=9;cash=1e6;have=fox:gold'); await g.api.resize(844, 390); await g.ready(); g.dt = 1 / 30;
    ok(await g.click('PlaqueHit', 'Touch') && (await g.texts()).some((x) => /Carrot saved/.test(x)), 'tapping the plaque keeps the carrot'); await g.click('PlaqueHit', 'Touch');
    ok(await g.click('Open_shop', 'Touch') && await g.click('Buy_luck', 'Touch') && has(await g.texts(), 'Level 1'), 'buying by touch'); await g.click('Close_shop', 'Touch');
    await g.perfect('Touch'); await g.wait(4); await g.api.resize(390, 844); ok(await g.sees(/\$.*\/s$/), 'the creature appears after turning'); await g.api.resize(1920, 1080); ok((await g.until('aim', 9)) >= 0, 'returns to the aiming screen');
    await g.wait(0.2); ok(await g.click('Open_creatures') && has(await g.texts(), 'EMBERTAIL FOX'), 'windows work at the new size');
  },
  // ten frames a second: every cue still has to fire
  async slow() {
    const g = await game(); await g.ready(); const n0 = await g.count(); g.dt = 0.1; await g.fixed(); const heads = new Set(), zones = new Set();
    await g.to(750, async () => { for (const x of await g.texts()) { if (/^Heading/.test(x)) heads.add(x.split('=')[1]); if (/^Area/.test(x)) zones.add(x.split('=')[1]); } });
    ok(heads.size === 6, 'all six headings appear', [...heads].join(', ')); ok(zones.size >= 17, 'areas pass by', zones.size + '');
    ok((await g.until('aim', 5)) >= 0, 'returns to the aiming screen'); await g.step(); ok((await g.count()) === n0, 'no instances left behind');
    ok(await g.perfect(), 'a real throw at that speed'); ok(await g.sees(/\$.*\/s$/), 'ends with a creature'); ok((await g.until('aim', 9)) >= 0, 'and returns');
  },
  // on foot
  async plaza() {
    const g = await game({}, 'cash=9e8;throws=20;pens=5;have=fox:gold,owl:normal,snail:ruby,dragon:rainbow'); await g.ready(); g.dt = 1 / 30;
    ok(one(await g.api.setting('touch')) === 'false' && one(await g.api.setting('speed')) === '0', 'no walking controls while aiming');
    ok(await g.click('Open_place'), 'to the plaza'); ok(one(await g.api.setting('camera')) === 'Custom' && one(await g.api.setting('speed')) === '24' && one(await g.api.setting('touch')) === 'true', 'the player can walk and look around');
    let t = await g.texts(); ok(!has(t, 'TAP TO THROW!') && has(t, 'THROW'), 'the aiming screen is gone', t.join(' | ')); const n0 = await g.count();
    await g.api.input('Keyboard', 'Space', 0, 0); await g.step(); ok((await g.state()) === 'aim', 'Space jumps here instead of throwing');
    await g.api.move(-0.55, 1); await g.wait(1.45); await g.api.move(0, 0); await g.wait(0.3); ok(has(await g.texts(), 'STRONG ARM'), 'stepping on the shop pad opens the shop', one(await g.api.where()));
    await g.api.move(0.2, -1); await g.wait(0.7); ok(!has(await g.texts(), 'STRONG ARM'), 'stepping off closes it', one(await g.api.where()));
    await g.api.move(0, 1); await g.wait(9); await g.api.move(0, 0); const z = +one(await g.api.where()).split(' ')[1]; ok(z < 88 && z > 80, 'the wall stops them', z);
    await g.api.join('Friend', 2002); await g.wait(1.5); ok(one(await g.api.attr('Friend', 'Plot')) === '2', 'a friend gets plot 2'); const n1 = await g.count();
    await g.api.leave('Friend'); await g.wait(0.6); ok(n1 > n0 && (await g.count()) === n0, 'and leaves nothing behind', n0 + ' ' + n1 + ' ' + (await g.count()));
    await g.click('Open_rebirth'); ok(await g.click('DoRebirth'), 'rebirth button'); await g.wait(0.4); ok((await g.texts()).some((x) => /Rebirth 1!/.test(x)), 'rebirth goes through', (await g.texts()).join(' | '));
    for (let i = 0; i < 3; i++) { ok(await g.click('Open_place'), 'back to throwing'); ok(one(await g.api.setting('camera')) === 'Scriptable' && has(await g.texts(), 'TAP TO THROW!'), 'aiming screen is back'); await g.click('Open_place'); }
    await g.wait(0.4); ok((await g.count()) === n0, 'going back and forth adds nothing', (await g.count()) + ' against ' + n0);
    // down the path to the gate, a little to one side
    const go = async (x, z) => { for (let i = 0; i < 600; i++) { const [a, b] = one(await g.api.where()).split(' ').map(Number), dx = x - 4000 - a, dz = z - b; if (Math.hypot(dx, dz) < 1) break; await g.api.move(dx, dz); await g.step(); } await g.api.move(0, 0); };
    await go(10, 55); await go(10, -50); ok(!has(await g.texts(), 'TAP TO THROW!'), 'still on the plaza'); await go(10, -73); await g.wait(0.3); ok(has(await g.texts(), 'TAP TO THROW!'), 'walking into the gate starts aiming', one(await g.api.where()));
    ok(await g.click('Open_place'), 'out again'); await g.wait(0.6); ok(one(await g.api.setting('camera')) === 'Custom', 'and it does not throw them straight back in');
  },
  // the server stops answering in the middle of a throw
  async silence() {
    const g = await game({}, 'throws=3;have=bunny:normal'); await g.ready(); g.dt = 1 / 30; await g.api.down(true);
    ok(await g.perfect(), 'throws'); ok((await g.until('aim', 30)) >= 0, 'comes back to the aiming screen'); await g.wait(0.5); const t = await g.texts();
    ok(t.some((x) => /No answer from the server/.test(x)) && has(t, 'TAP TO THROW!'), 'and says why', t.join(' | '));
    await g.api.down(false); await g.wait(3); ok(await g.perfect() && await g.sees(/\$.*\/s$/), 'the next throw works again');
  },
};

const pick = process.argv[2];
if (pick) {
  const t0 = Date.now(); await scenarios[pick]();
  ok(errors() === 0, 'no Luau errors', errors() + ''); console.log(' ' + ((Date.now() - t0) / 1000).toFixed(0) + ' s'); process.exit(bad ? 1 : 0);
}
let failed = 0;
const queue = Object.keys(scenarios); // four at a time
const next = async () => { const name = queue.shift(); if (!name) return; await new Promise((done) => {
  const p = fork(fileURLToPath(import.meta.url), [name], { silent: true }); let out = ''; p.stdout.on('data', (d) => (out += d)); p.stderr.on('data', (d) => (out += d));
  p.on('exit', (code) => { if (code) failed++; console.log('[' + name + '] ' + (code ? 'FAILED' : 'passed') + '\n' + out.trimEnd()); done(); });
}); return next(); };
await Promise.all([next(), next(), next(), next()]);
console.log(failed ? failed + ' scenario(s) failed' : 'all scenarios passed'); process.exit(failed ? 1 : 0);
