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
  // Every key, button and finger goes in as it is pressed and let go. On a touch screen the lower
  // left is the engine's stick and the lower right its jump button; on a computer the right mouse
  // button turns the camera and the wheel zooms, as in Roblox.
  let pend = [];
  const does = (f) => pend.push(f);
  const KEYS = { ArrowLeft: 'Left', ArrowRight: 'Right', ArrowUp: 'Up', ArrowDown: 'Down', Space: 'Space', Backspace: 'Backspace', Digit1: 'One', Digit2: 'Two', Digit3: 'Three', Digit4: 'Four', Digit5: 'Five', Digit6: 'Six', Digit7: 'Seven', Digit8: 'Eight', Digit9: 'Nine' };
  const keyOf = (e) => KEYS[e.code] ?? (/^Key[A-Z]$/.test(e.code) ? e.code.slice(3) : null);
  const down = new Map(), jumpAt = () => [innerWidth - 85, innerHeight - 80, 48];
  c2.addEventListener('contextmenu', (e) => e.preventDefault());
  c2.addEventListener('pointerdown', (e) => {
    c2.setPointerCapture(e.pointerId);
    const touch = e.pointerType === 'touch', x = e.clientX, y = e.clientY, [jx, jy, jr] = jumpAt(), id = 'p' + e.pointerId;
    const d = { x, y, x0: x, y0: y, touch, id, what: 'tap' };
    if (!touch && e.button === 2) d.what = 'turn';
    else if (touch && Math.hypot(x - jx, y - jy) < jr) d.what = 'jump';
    else if (touch && x < innerWidth * 0.4 && y > innerHeight * 0.45) d.what = 'maybe'; // a button there comes first
    down.set(e.pointerId, d);
    does(async () => {
      if (d.what === 'maybe') d.what = [await api.buttonAt(x, y)].flat()[0] ? 'tap' : 'stick';
      if (d.what === 'jump') await api.jump(true);
      else if (d.what === 'tap') { d.kind = touch ? 'Touch' : 'MouseButton1'; await api.press(d.kind, '', x, y, id); }
    });
  });
  addEventListener('pointermove', (e) => {
    const d = down.get(e.pointerId); if (!d) return;
    const x = e.clientX, y = e.clientY, dx = x - d.x, dy = y - d.y; d.x = x; d.y = y;
    does(async () => {
      if (d.what === 'stick') { const a = x - d.x0, b = y - d.y0, n = Math.max(40, Math.hypot(a, b)); await api.move(a / n, b / n); }
      else if (d.what === 'turn') await api.turn(dx * 0.006, dy * 0.005);
      else if (d.what === 'tap') { await api.drag(d.kind, x, y, d.id); if (d.touch) await api.turn(dx * 0.008, dy * 0.006); }
    });
  });
  for (const t of ['pointerup', 'pointercancel']) addEventListener(t, (e) => {
    const d = down.get(e.pointerId); if (!d) return; down.delete(e.pointerId);
    does(async () => { if (d.what === 'stick') await api.move(0, 0); else if (d.what === 'jump') await api.jump(false); else if (d.what === 'tap') await api.release(d.kind, '', e.clientX, e.clientY, d.id); });
  });
  let zoom = 12.5;
  addEventListener('wheel', (e) => { zoom = Math.min(40, Math.max(4, zoom * (1 + Math.sign(e.deltaY) * 0.12))); does(() => api.look(undefined, undefined, zoom)); }, { passive: true });
  addEventListener('keydown', (e) => { const k = keyOf(e); if (!k || e.ctrlKey || e.metaKey) return; e.preventDefault(); if (!e.repeat) does(() => api.press('Keyboard', k, 0, 0)); });
  addEventListener('keyup', (e) => { const k = keyOf(e); if (k) does(() => api.release('Keyboard', k, 0, 0)); });
  addEventListener('blur', () => does(async () => { await api.move(0, 0); await api.jump(false); for (const k of ['W', 'A', 'S', 'D', 'Up', 'Down', 'Left', 'Right', 'Space']) await api.release('Keyboard', k, 0, 0); }));
  let last = performance.now();
  for (;;) {
    const now = await new Promise(requestAnimationFrame);
    const dt = Math.min(0.1, (now - last) / 1000); last = now;
    for (const f of pend.splice(0)) await f();
    await P.step(dt); P.render();
  }
}
boot();
