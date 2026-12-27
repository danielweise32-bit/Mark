// Runs the Luau game without a browser: node tools/run.mjs [seconds] [key@time ...]
import { LuauState } from 'luau-web'; import { compose, locate } from './build.mjs';
let map, errs = 0;
const say = (e) => { if (errs++ < 12) console.log('ERR', locate(map, String(e)).slice(0, 700)); };
export async function boot(attrs = {}, extra = '') {
  const built = compose(extra), chunk = built.chunk; map = built.map;
  const L = await LuauState.createAsync({ HOST_ERROR: say, print: (...a) => console.log(...a), warn: (...a) => console.log('warn', ...a) });
  const [api] = await L.loadstring(chunk, 'game', true)(); await api.resize(1280, 714);
  for (const k in attrs) await api.attribute(k, attrs[k]);
  return api;
}
export const errors = () => errs;
if (process.argv[1].endsWith('run.mjs')) {
  const sec = +(process.argv[2] ?? 2), evs = process.argv.slice(3).map((s) => s.split('@')).map(([k, t]) => [k, +t]);
  const api = await boot().catch((e) => { say(e.message ?? e); process.exit(1); });
  const t0 = Date.now(); let worst = 0;
  for (let i = 0; i < sec * 60 && errs < 12; i++) {
    for (const e of evs) if (!e.done && i / 60 >= e[1]) { e.done = 1; await api.input('Keyboard', e[0], 0, 0); }
    const a = performance.now(); await api.advance(1 / 60); await api.flush(); worst = Math.max(worst, performance.now() - a);
  }
  console.log('ran', sec, 's in', Date.now() - t0, 'ms; worst step', worst.toFixed(0), 'ms; errors', errs, JSON.stringify((await api.stats())[0]));
  process.exit(errs ? 1 : 0);
}
