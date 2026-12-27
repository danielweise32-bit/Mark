// Plays the game like a person: walks, jumps, turns the camera, presses keys and buttons.
import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
import { boot, errors } from './run.mjs';
const here = path.dirname(fileURLToPath(import.meta.url));
const one = (v) => (Array.isArray(v) ? v[0] : v);
export class Player {
  static async start({ w = 1280, h = 714, touch = false, dt = 1 / 30, save = '', load = true } = {}) {
    const p = new Player(); p.dt = dt; p.touch = touch; p.t = 0; p.problems = [];
    p.api = await boot({}, fs.readFileSync(path.join(here, 'pilot.luau'), 'utf8'));
    return p.begin({ w, h, touch, save, load });
  }
  // The same player on a page in a browser, for pictures: `page` shows the preview with ?manual=1.
  static async onPage(page, { w = 1280, h = 714, touch = false, dt = 1 / 30, save = '', load = true } = {}) {
    const p = new Player(); p.dt = dt; p.touch = touch; p.t = 0; p.problems = []; p.page = page;
    const call = (names, args) => page.evaluate(([n, a]) => { let at = window.preview.api; for (const k of n.slice(0, -1)) at = at[k]; return at[n.at(-1)](...a); }, [names, args]);
    p.api = new Proxy({}, { get: (_, k) => (k === 'then' ? undefined : k === 'test' ? new Proxy({}, { get: (_, t) => (...a) => call(['test', t], a) }) : (...a) => call([k], a)) });
    return p.begin({ w, h, touch, save, load, page: true });
  }
  async shot(file) { await this.page.evaluate(async () => { const [t] = await window.preview.api.flush(); window.preview.r.apply(t); window.preview.render(); }); await this.page.screenshot({ path: file }); }
  async begin({ w, h, touch, save, load, page }) {
    const p = this;
    if (touch) await p.api.touch(true);
    if (save) await p.api.putSave(save);
    if (!page) await p.api.resize(w, h); p.w = w; p.h = h;
    if (load) { await p.wait(0.3); await p.until((s) => s.ready && s.save, 60, 'the map and the save'); }
    return p;
  }
  get errors() { return errors(); }
  async frame() { await this.api.advance(this.dt); this.t += this.dt; if (this.each) await this.each(); }
  async wait(s) { const n = Math.max(1, Math.round(s / this.dt)); if (this.page && !this.each) { await this.page.evaluate(async ([n, dt]) => { for (let i = 0; i < n; i++) await window.preview.api.advance(dt); }, [n, this.dt]); this.t += n * this.dt; return; } for (let i = 0; i < n; i++) await this.frame(); }
  async look() { const j = one(await this.api.test.snap()); return JSON.parse(j); }
  async until(f, limit, what) { for (let t = 0; t < limit; t += this.dt) { const s = await this.look(); if (f(s)) return s; await this.frame(); } this.problems.push(`waited ${limit} s for ${what}`); return null; }
  async place(...a) { return JSON.parse(one(await this.api.test.place(...a))); }
  async key(k, held = 0.05) { await this.api.press('Keyboard', k, 0, 0); await this.wait(held); await this.api.release('Keyboard', k, 0, 0); await this.frame(); }
  async shows(name) { return one(await this.api.find(name)) !== ''; }
  async click(name) {
    const at = one(await this.api.find(name)); if (!at) { this.problems.push('no button ' + name); return false; }
    const [x, y] = at.split(' ').map(Number), hit = one(await this.api.buttonAt(x, y));
    if (hit !== name) { this.problems.push(`${name} is covered by ${hit}`); return false; }
    await this.tap(x, y); return true;
  }
  async tap(x = this.w * 0.62, y = this.h * 0.5, held = 0.04) { const k = this.touch ? 'Touch' : 'MouseButton1'; await this.api.press(k, '', x, y, 'tap'); await this.wait(held); await this.api.release(k, '', x, y, 'tap'); await this.frame(); }
  async texts() { return Object.fromEntries(one(await this.api.texts()).split('\n').map((l) => [l.slice(0, l.indexOf('=')), l.slice(l.indexOf('=') + 1)])); }
  // Walks to a point with the stick or the keys held, jumping when stuck on something and
  // stepping round it when that does not help.
  async go(x, z, { near = 2, limit = 40, jump = false } = {}) {
    let last = null, stuck = 0, side = 0.3;
    for (let t = 0; t < limit; t += this.dt * 3) {
      const s = await this.look(), dx = x - s.at[0], dz = z - s.at[2], d = Math.hypot(dx, dz);
      if (d < near) { await this.api.move(0, 0); await this.api.jump(false); await this.frame(); return true; }
      await this.api.look(Math.atan2(-dx, -dz)); await this.api.move(0, -1);
      if (last && Math.hypot(s.at[0] - last[0], s.at[2] - last[2]) < 0.4) stuck++; else if (stuck > 0) stuck -= 0.5;
      await this.api.jump(jump || stuck > 1); last = s.at;
      if (stuck >= 6) { stuck = 0; await this.api.jump(false); await this.api.move(Math.sign(side), -0.2); await this.wait(Math.abs(side)); t += Math.abs(side); side = -side * 1.9; continue; }
      for (let i = 0; i < 3; i++) await this.frame();
    }
    await this.api.move(0, 0); await this.api.jump(false); const s = await this.look();
    this.problems.push(`could not walk to ${x.toFixed(0)}, ${z.toFixed(0)}; stopped at ${s.at.map((v) => v.toFixed(1))}`); return false;
  }
  // Jumps from where the player stands onto a stone at x, y, z.
  async hop(x, y, z) {
    let y0 = null, still = 0;
    for (let t = 0; t < 3; t += this.dt) {
      const s = await this.look(), dx = x - s.at[0], dz = z - s.at[2], d = Math.hypot(dx, dz); still = y0 !== null && Math.abs(s.at[1] - y0) < 0.01 ? still + 1 : 0; y0 = s.at[1];
      if (d < 1 && Math.abs(s.at[1] - 3 - y) < 0.3) { await this.api.move(0, 0); await this.api.jump(false); await this.wait(0.1); return true; }
      if (s.at[1] - 3 < y - 9) break;
      await this.api.look(Math.atan2(-dx, -dz)); await this.api.move(0, -Math.min(1, d / 1.6)); await this.api.jump(still > 1 && d > 2.5); await this.frame();
    }
    await this.api.move(0, 0); await this.api.jump(false); return false;
  }
  async path(points, o) { for (const [x, z] of points) if (!(await this.go(x, z, o))) return false; return true; }
  // On the platform with food in hand: waits for the marker, then throws.
  async throw(aim = 19.4, { steer = null, skip = true } = {}) {
    if (!(await this.until((s) => s.aiming && s.mode === 'walk', 8, 'the meter'))) return null;
    if (!(await this.until((s) => Math.abs(s.meter - aim) < 0.9, 6, 'the marker at ' + aim))) return null;
    await this.tap(); const a = await this.until((s) => s.mode === 'fly', 3, 'the throw'); if (!a) return null;
    const from = this.t; let far = 0, side = 0;
    for (;;) { const s = await this.look(); far = -s.food_at[2]; side = s.food_at[0]; if (s.mode !== 'fly') break; if (steer) { const [x, z] = await steer(s, this.t - from); await this.api.move(x, z); } await this.frame(); if (this.t - from > 90) { this.problems.push('the food never landed'); return null; } }
    await this.api.move(0, 0); const air = this.t - from, texts = await (async () => { await this.wait(0.9); return this.texts(); })();
    if (skip) { await this.wait(1.2); if ((await this.look()).mode === 'result') await this.tap(); }
    const b = await this.until((s) => s.mode === 'walk', 8, 'the camera to come back'); return { far, side, air, before: a, after: b, texts };
  }
}
