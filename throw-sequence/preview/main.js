import { LuauState } from 'luau-web';
import { RobloxRenderer } from './render.js';
import { FONTS } from './gui.js';
import * as data from 'virtual:game';

Object.assign(FONTS, data.fonts);
const log = [];
window.previewErrors = log;
const fail = (e) => { log.push(String(e)); console.error('[luau] ' + data.mapError(String(e))); };

async function boot() {
  await Promise.all([document.fonts.load('40px "Fredoka One"'), document.fonts.load('40px "Emoji"', '👑')]).catch(() => {});
  const c3 = document.getElementById('gl'), c2 = document.getElementById('gui');
  const r = new RobloxRenderer(c3, c2);
  const L = await LuauState.createAsync({ HOST_ERROR: (e) => fail(e), print: (...a) => console.log('[luau]', ...a), warn: (...a) => console.warn('[luau]', ...a) });
  let api;
  try { [api] = await L.loadstring(data.chunk, 'game', true)(); } catch (e) { fail(e.message ?? e); throw e; }
  const q = new URLSearchParams(location.search);
  const size = () => { const w = +(q.get('w') ?? innerWidth), h = +(q.get('h') ?? innerHeight); r.resize(w, h, +(q.get('dpr') ?? Math.min(2, devicePixelRatio))); return [w, h]; };
  let [w, h] = size(); await api.resize(w, h);
  if (q.get('preview')) await api.attribute('ThrowPreview', true);
  const P = (window.preview = {
    api, r,
    async step(dt) { await api.advance(dt); const [t] = await api.flush(); r.apply(t); },
    async run(sec, dt = 1 / 60) { const n = Math.round(sec / dt); for (let i = 0; i < n; i++) await api.advance(dt); const [t] = await api.flush(); r.apply(t); },
    render() { r.render(); },
    input: (k, key = '', x = 0, y = 0) => api.input(k, key, x, y),
    async stats() { return (await api.stats())[0]; },
    async read(n) { const v = await api.read(n); return Array.isArray(v) ? v[0] : v; },
    async resize(W, H, D = 1) { r.resize(W, H, D); await api.resize(W, H); },
  });
  await P.step(1 / 60);
  window.previewReady = true;
  if (q.get('manual')) return;
  addEventListener('resize', async () => { [w, h] = size(); await api.resize(w, h); });
  let pend = [];
  c2.addEventListener('pointerdown', (e) => pend.push([e.pointerType === 'touch' ? 'Touch' : 'MouseButton1', '', e.clientX, e.clientY]));
  addEventListener('keydown', (e) => { if (e.repeat) return; if (e.code === 'Space') pend.push(['Keyboard', 'Space', 0, 0]); if (e.code === 'KeyP') pend.push(['Keyboard', 'P', 0, 0]); });
  let last = performance.now();
  for (;;) {
    const now = await new Promise(requestAnimationFrame);
    const dt = Math.min(0.1, (now - last) / 1000); last = now;
    for (const p of pend.splice(0)) await api.input(...p);
    await P.step(dt); P.render();
  }
}
boot();
