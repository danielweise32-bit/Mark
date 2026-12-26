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
  await api.seed(+(q.get('seed') ?? Math.floor(Math.random() * 1e6)));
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
  if (q.get('safe')) { r.safe = q.get('safe').split(',').map(Number); await api.insets(...r.safe); }
  if (q.get('touch') ?? matchMedia('(pointer: coarse)').matches) await api.touch(true);
  await P.step(1 / 60);
  window.previewReady = true;
  if (q.get('manual')) return;
  addEventListener('resize', async () => { [w, h] = size(); await api.resize(w, h); });
  let pend = [];
  // walking: W A S D or the arrow keys, or drag from the lower left on a touch screen; dragging elsewhere turns the camera
  const keys = new Set(), WALK = { KeyW: [0, -1], ArrowUp: [0, -1], KeyS: [0, 1], ArrowDown: [0, 1], KeyA: [-1, 0], ArrowLeft: [-1, 0], KeyD: [1, 0], ArrowRight: [1, 0] };
  const walk = () => { let x = 0, z = 0; for (const k of keys) { x += WALK[k][0]; z += WALK[k][1]; } return api.move(x, z); };
  const drags = new Map();
  c2.addEventListener('pointerdown', (e) => {
    const stick = e.pointerType === 'touch' && e.clientX < innerWidth * 0.4 && e.clientY > innerHeight * 0.4;
    drags.set(e.pointerId, { x: e.clientX, y: e.clientY, x0: e.clientX, y0: e.clientY, stick });
    pend.push([e.pointerType === 'touch' ? 'Touch' : 'MouseButton1', '', e.clientX, e.clientY]);
  });
  addEventListener('pointermove', (e) => { const d = drags.get(e.pointerId); if (!d) return; if (d.stick) { const x = e.clientX - d.x0, y = e.clientY - d.y0; Math.hypot(x, y) > 8 ? api.move(x, y) : api.move(0, 0); } else api.turn((e.clientX - d.x) * 0.006, (e.clientY - d.y) * 0.005); d.x = e.clientX; d.y = e.clientY; });
  for (const t of ['pointerup', 'pointercancel']) addEventListener(t, (e) => { if (drags.get(e.pointerId)?.stick) api.move(0, 0); drags.delete(e.pointerId); });
  addEventListener('keyup', (e) => { if (keys.delete(e.code)) walk(); });
  addEventListener('blur', () => { keys.clear(); walk(); });
  addEventListener('keydown', (e) => { if (e.repeat) return; if (WALK[e.code]) { keys.add(e.code); walk(); } if (e.code === 'Space') pend.push(['Keyboard', 'Space', 0, 0]); if (e.code === 'KeyP') pend.push(['Keyboard', 'P', 0, 0]); });
  let last = performance.now();
  for (;;) {
    const now = await new Promise(requestAnimationFrame);
    const dt = Math.min(0.1, (now - last) / 1000); last = now;
    for (const p of pend.splice(0)) await api.input(...p);
    await P.step(dt); P.render();
  }
}
boot();
