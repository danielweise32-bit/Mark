// Pictures of the game, drawn by the browser preview, of a player who walks, shops and throws.
//   node tools/pictures.mjs [outDir] [width] [height] [touch]      (needs the playwright package)
import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url'; import { createRequire } from 'node:module';
import { build } from './build.mjs'; import { Player } from './player.mjs';
const { chromium } = createRequire(import.meta.url)('playwright');
const here = path.dirname(fileURLToPath(import.meta.url)), [out = 'shots', W = '1280', H = '714', T = ''] = process.argv.slice(2), w = +W, h = +H, touch = !!T;
fs.mkdirSync(out, { recursive: true }); const dist = path.join(here, '..', 'dist', 'pictures');
await build({ out: dist, extra: fs.readFileSync(path.join(here, 'pilot.luau'), 'utf8') });
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const page = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: +(process.env.DPR ?? 2) });
await page.goto(`file://${dist}/index.html?manual=1&seed=5${touch ? '&touch=1' : ''}`); await page.waitForFunction('window.previewReady', null, { timeout: 60000 });
const p = await Player.onPage(page, { w, h, touch, save: 'coins=5200;strength=8200;best=900;worlds=3;step=7;stats.platform=1;stats.throws=30;lucky=3;foods.apple=5;foods.banana=3;ups.grip=4;animals.fox=1;animals.lion=3;animals.snail=1;team=fox,lion,snail;show=fox,lion' });
const shot = (n) => p.shot(path.join(out, n + '.png'));
await p.wait(0.8); await shot('lobby');
for (const n of ['bag', 'animals', 'worlds', 'quests']) { await p.click('Open_' + n); await p.wait(0.8); await shot(n); await p.click('Close_' + n); await p.wait(0.3); }
for (const [spot, name] of [['foodshop', 'foods'], ['workshop', 'workshop'], ['trainer', 'gym']]) {
  const at = await p.place('spot', spot); await p.api.put(at[0] + (at[0] < 0 ? 5 : -5), 3.2, at[2], 0); await p.wait(0.6);
  await p.click('Use'); await p.wait(1); await shot(name); await p.click('Close_' + name); await p.wait(0.3);
}
await p.go(-2, 5.2); await p.wait(1.2); await p.until((s) => Math.abs(s.meter - 15) < 0.7, 5, 'the meter at 15'); await shot('aim');
await p.until((s) => s.meter > 18, 5, 'the meter at the top'); await p.tap(); await p.until((s) => s.mode === 'fly', 3, 'the flight'); await p.wait(1.2); await shot('flight');
await p.until((s) => s.mode === 'result', 25, 'the landing'); await p.wait(2.4); await shot('landing');
for (const q of p.problems) console.log('problem:', q);
await b.close();
