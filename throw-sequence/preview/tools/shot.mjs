// node tools/shot.mjs out.png [seconds] [w] [h]   - one frame, for quick looks
import { createRequire } from 'node:module'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
import { build } from './build.mjs';
const require = createRequire(import.meta.url); let pw; try { pw = require('playwright'); } catch { pw = require('/opt/node22/lib/node_modules/playwright'); }
const [, , out, sec = '0.5', w = '1280', h = '714'] = process.argv;
const here = path.dirname(fileURLToPath(import.meta.url)); await build();
const b = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const p = await b.newPage({ viewport: { width: +w, height: +h } });
p.on('console', (m) => console.log(m.text().slice(0, 800))); p.on('pageerror', (e) => console.log('PAGEERR', e.message.slice(0, 800)));
await p.goto('file://' + path.join(here, '../dist/index.html') + `?manual=1&w=${w}&h=${h}&dpr=1`);
await p.waitForFunction('window.previewReady || window.previewErrors?.length', null, { timeout: 60000, polling: 100 });
if (!(await p.evaluate('window.previewReady'))) { await b.close(); process.exit(1); }
const t0 = Date.now(); await p.evaluate(async (s) => { await preview.run(s); preview.render(); }, +sec);
console.log(await p.evaluate(() => preview.stats()), 'ms', Date.now() - t0);
await p.screenshot({ path: out }); await b.close();
