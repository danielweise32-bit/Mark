// Renders chosen frames of the fixed run, numbered like the recording (30 per second, click = 30).
//   node tools/frames.mjs <outDir> <frame,frame,...> [width] [height] [dpr]
import { createRequire } from 'node:module'; import path from 'node:path'; import fs from 'node:fs'; import { fileURLToPath } from 'node:url';
import { build } from './build.mjs';
const require = createRequire(import.meta.url); let pw; try { pw = require('playwright'); } catch { pw = require('/opt/node22/lib/node_modules/playwright'); }
const [, , out, list, w = '1280', h = '714', dpr = '1'] = process.argv;
const frames = list.split(',').map(Number).sort((a, b) => a - b);
fs.mkdirSync(out, { recursive: true });
const here = path.dirname(fileURLToPath(import.meta.url)); if (!process.env.NO_BUILD) await build();
const b = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const p = await b.newPage({ viewport: { width: +w, height: +h }, deviceScaleFactor: +dpr });
let errs = 0; p.on('console', (m) => { if (m.type() === 'error') errs++; console.log(m.text().slice(0, 700)); }); p.on('pageerror', (e) => { errs++; console.log('PAGEERR', e.message.slice(0, 700)); });
await p.goto('file://' + path.join(here, '../dist/index.html') + `?manual=1&preview=1&w=${w}&h=${h}&dpr=${dpr}`);
await p.waitForFunction('window.previewReady || window.previewErrors?.length', null, { timeout: 60000, polling: 100 });
await p.evaluate(async () => { for (let i = 0; i < 6000 && (await preview.read('ThrowState')) !== 'throw'; i++) await preview.api.advance(1 / 60); const [t] = await preview.api.flush(); preview.r.apply(t); });
let at = 30;
for (const f of frames) {
  await p.evaluate(async ([a, z]) => { const n = Math.max(0, Math.round((z - a) * 2)); for (let i = 0; i < n; i++) await preview.api.advance((z - a) / 30 / n); const [t] = await preview.api.flush(); preview.r.apply(t); preview.render(); }, [at, f]);
  at = f; await p.screenshot({ path: path.join(out, String(f).padStart(4, '0') + '.png') });
}
await b.close(); console.log('frames', frames.length, 'errors', errs); process.exit(errs ? 1 : 0);
