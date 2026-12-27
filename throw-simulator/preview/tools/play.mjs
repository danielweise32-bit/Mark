// Plays the game in a browser from a list of steps and takes pictures on the way.
//   node tools/play.mjs <outDir> <w>x<h>[@dpr] <step> [<step> ...]
// steps: wait:<sec>  click:<button name>  tap:<x>,<y>  key:<Space>  walk:<x>,<z>,<sec>  look:<yaw>,<pitch>,<zoom>
//        save:<cash=1e6;have=fox:gold,...>  (first step only)  perfect (throws at the top of the meter)  until:<text on screen>
//        shot:<name>  aim (waits for the aiming screen)  throw  join:<name>,<user id>
import { createRequire } from 'node:module'; import path from 'node:path'; import fs from 'node:fs'; import { fileURLToPath } from 'node:url';
import { build } from './build.mjs';
const require = createRequire(import.meta.url); let pw; try { pw = require('playwright'); } catch { pw = require('/opt/node22/lib/node_modules/playwright'); }
const [, , out, size, ...steps] = process.argv; const [w, h, dpr = 1] = size.split(/[x@]/).map(Number);
fs.mkdirSync(out, { recursive: true }); if (!process.env.NO_BUILD) await build();
const page = path.join(path.dirname(fileURLToPath(import.meta.url)), '../dist/index.html');
const b = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: dpr }); let errs = 0;
p.on('console', (m) => { if (/GL Driver/.test(m.text())) return; if (m.type() === 'error') errs++; console.log(m.text().slice(0, 700)); }); p.on('pageerror', (e) => { errs++; console.log('PAGEERR', e.message.slice(0, 700)); });
await p.goto('file://' + page + `?manual=1&seed=${process.env.SEED ?? 5}&w=${w}&h=${h}&dpr=${dpr}${process.env.PAGE_ARGS ?? ''}`);
await p.waitForFunction('window.previewReady || window.previewErrors?.length', null, { timeout: 60000, polling: 100 });
const run = (s) => p.evaluate((s) => preview.run(s, 1 / 30), s), one = (v) => (Array.isArray(v) ? v[0] : v);
for (const st of steps) {
  const [k, a = ''] = st.split(/:(.*)/s), n = a.split(',').map(Number);
  if (k === 'wait') await run(+a);
  else if (k === 'click') { const at = one(await p.evaluate((a) => preview.api.find(a), a)); if (!at) { console.log('no button ' + a); errs++; continue; } await p.evaluate(([x, y]) => preview.input('MouseButton1', '', x, y), at.split(' ').map(Number)); await run(0.2); }
  else if (k === 'tap') { await p.evaluate(([x, y]) => preview.input('MouseButton1', '', x, y), n); await run(0.1); }
  else if (k === 'key' || k === 'throw') { await p.evaluate((a) => preview.input('Keyboard', a), a || 'Space'); await run(0.05); }
  else if (k === 'walk') { await p.evaluate(([x, z]) => preview.api.move(x, z), n); await run(n[2]); await p.evaluate(() => preview.api.move(0, 0)); }
  else if (k === 'look') await p.evaluate((n) => preview.api.look(...n), n);
  else if (k === 'perfect') { for (let i = 0; i < 400; i++) { const t = one(await p.evaluate(() => preview.api.texts())); if (/=\+(18|19|20)$/m.test(t)) break; await p.evaluate(() => preview.api.advance(1 / 60)); } await p.evaluate(() => preview.input('Keyboard', 'Space')); await run(0.05); }
  else if (k === 'until') { const re = new RegExp(a, 'm'); for (let i = 0; i < 600 && !re.test(one(await p.evaluate(() => preview.api.texts()))); i++) await p.evaluate(() => preview.api.advance(1 / 30)); await run(0.05); }
  else if (k === 'aim') { for (let i = 0; i < 90 && one(await p.evaluate(() => preview.read('ThrowState'))) !== 'aim'; i++) await run(0.5); await run(0.3); }
  else if (k === 'join') { await p.evaluate(([n, i]) => preview.api.join(n, +i), a.split(',')); await run(1); }
  else if (k === 'save') await p.evaluate((a) => preview.api.putSave(a), a);
  else if (k === 'shot') { await p.evaluate(() => preview.render()); await p.screenshot({ path: path.join(out, a + '.png') }); }
}
console.log('errors', errs, one(await p.evaluate(() => preview.api.stats())).slice(0, 60)); await b.close(); process.exit(errs ? 1 : 0);
