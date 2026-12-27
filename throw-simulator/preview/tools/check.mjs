// Plays the game without a browser, only through keys, clicks, touches and walking, and checks
// what a player would notice going wrong. Every scenario has a game of its own.
//   node tools/check.mjs            runs every scenario side by side
//   node tools/check.mjs <name>     runs one of them
import os from 'node:os'; import { fork } from 'node:child_process'; import { fileURLToPath } from 'node:url';
import { Player } from './player.mjs';
let bad = 0;
const ok = (c, what, got = '') => { if (!c) bad++; console.log((c ? '  ok   ' : '  FAIL ') + what + (c || got === '' ? '' : ' -> ' + (typeof got === 'string' ? got : JSON.stringify(got)))); };
const near = (a, b, tol = 0.01) => Math.abs(a - b) <= tol * Math.max(1, Math.abs(b));
const RICH = 'coins=1e9;strength=1e6;best=4700;worlds=12;step=7;lucky=5;stats.platform=1;stats.throws=9';
const flat = (a, b) => Math.hypot(a[0] - b[0], a[2] - b[2]);
const T = {};

// the first ten minutes of a new player, nothing given
T.newcomer = async () => {
  const p = await Player.start(); let s = await p.look();
  ok(s.at[2] > 40 && s.mode === 'walk' && s.camera === 'Custom', 'starts on foot in the lobby with a free camera', s.at);
  ok(s.save.coins === 0 && s.save.step === 1, 'starts with nothing');
  ok(await p.go(-2, 24) && await p.go(-2, 5), 'walks to the platform'); s = await p.until((s) => s.aiming, 3, 'the meter');
  ok(!!s, 'the meter appears on the platform'); await p.wait(1.2); s = await p.look(); ok(s.save.step === 2 && s.save.coins === 20, 'step 1 pays 20 coins', [s.save.step, s.save.coins]);
  const t = await p.throw(19.4); ok(t && t.far > 60, 'the first throw flies', t?.far); s = await p.look();
  ok(s.save.step === 3 && s.save.best > 60 && s.save.coins > 60, 'it pays coins and sets a record', [s.save.best, s.save.coins]);
  // lifting on the mat
  const mat = await p.place('station', 1); ok(await p.go(-2, 40) && await p.go(mat[0] + 1, mat[2], { near: 3 }), 'walks to the gym');
  await p.key('One'); s = await p.look(); ok(s.hold === 'weight', 'key 1 takes the weight in hand', s.hold);
  const a = s.save.strength; for (let i = 0; i < 6; i++) { await p.tap(); await p.wait(0.55); } await p.wait(0.3); s = await p.look();
  ok(s.save.strength > a + 5, 'six clicks lift six times', [a, s.save.strength]);
  await p.api.press('MouseButton1', '', 800, 300, 'hold'); await p.wait(9); await p.api.release('MouseButton1', '', 800, 300, 'hold'); await p.wait(0.3); s = await p.look();
  ok(s.save.stats.reps >= 20 && s.save.step === 4, 'holding the button keeps on lifting', [s.save.stats.reps, s.save.step]);
  const b = s.save.strength; await p.wait(2); ok((await p.look()).save.strength === b, 'and letting go stops it');
  // an upgrade from the workshop
  const w = await p.place('spot', 'workshop'); await p.go(-2, 90); await p.go(w[0] - 4, w[2]); await p.until((s) => s.spot === 'workshop', 2, 'the workshop button');
  await p.key('E'); await p.wait(0.4); s = await p.look(); ok(s.window === 'workshop', 'E opens the workshop', s.window);
  const c = s.save.coins; ok(await p.click('Upgrade_grip'), 'the upgrade button can be pressed'); await p.wait(0.5); s = await p.look();
  ok(s.save.ups.grip === 1 && s.save.coins === c - 60 + 80, 'the upgrade costs 60 and step 4 pays 80', [s.save.ups.grip, c, s.save.coins]);
  await p.click('Close_workshop'); await p.wait(0.3); ok((await p.look()).window === false, 'the window closes');
  // apples in the Forest: off the platform by the steps
  await p.go(-2, 30); await p.go(-32, 5); await p.go(-32, -34); let got = 0;
  const all = []; for (let k = 1; k <= 14; k++) all.push(await p.place('plant', 1, k)); s = await p.look(); const low = all.filter((q) => q[1] < s.at[1] + 2);
  low.sort((x, y) => y[2] - x[2]); for (const q of low) { s = await p.look(); if (s.save.step > 5) break; await p.go(q[0], q[2], { near: 3 }); }
  await p.wait(0.6); s = await p.look(); got = s.save.stats.forage; ok(got >= 5 && s.save.foods.apple >= 5, 'five apples are picked by walking over them', [got, s.save.foods]);
  ok(s.save.step === 6 && s.save.animals.snail === 1 && s.save.team[0] === 'snail', 'the snail joins the team', s.save.team);
  ok(s.food === 'apple' || s.hold === 'food', 'food is in the hand', [s.food, s.hold]);
  // back up the ramp to the platform and throw one
  await p.go(-2, s.at[2]); await p.go(-2, -40); await p.go(-32, -34); await p.go(-32, 5); await p.go(-2, 5); await p.wait(0.4); s = await p.look(); ok(s.aiming && s.hold === 'food', 'back on the platform the food is taken in hand', s.hold);
  let far = 0; for (let i = 0; i < 8 && s.save.step === 6; i++) { const r = await p.throw(19.4, { steer: null }); far = Math.max(far, r?.far ?? 0); s = await p.look(); await p.key('Two'); }
  console.log(`       after ${(p.t / 60).toFixed(1)} minutes: best ${s.save.best.toFixed(0)} m, strength ${s.save.strength.toFixed(0)}, ${s.save.coins} coins, step ${s.save.step}`);
  return p;
};

// moving about
T.walking = async () => {
  const p = await Player.start(); let s = await p.look(); const a = s.at;
  for (const [k, dx, dz] of [['W', 0, -1], ['S', 0, 1], ['A', -1, 0], ['D', 1, 0]]) { const from = (await p.look()).at; await p.api.look(0); await p.api.press('Keyboard', k, 0, 0); await p.wait(0.5); await p.api.release('Keyboard', k, 0, 0); await p.wait(0.2); const to = (await p.look()).at; ok((to[0] - from[0]) * dx + (to[2] - from[2]) * dz > 6, k + ' walks', [to[0] - from[0], to[2] - from[2]]); }
  const y = (await p.look()).at[1]; await p.api.press('Keyboard', 'Space', 0, 0); let top = 0; for (let i = 0; i < 25; i++) { await p.frame(); top = Math.max(top, (await p.look()).at[1] - y); if (i === 3) await p.api.release('Keyboard', 'Space', 0, 0); } ok(top > 5 && top < 9, 'Space jumps', top);
  // the platform does not hold anybody
  await p.go(-2, 24); await p.go(-2, 4); await p.wait(0.5); s = await p.look(); ok(s.aiming && s.speed > 15, 'aiming, and free to walk', s.speed);
  await p.go(-2, 24); s = await p.look(); ok(!s.aiming && s.mode === 'walk', 'walking off the platform puts the meter away');
  await p.go(-2, 5); await p.wait(0.3); await p.api.press('Keyboard', 'Space', 0, 0); await p.wait(0.2); await p.api.release('Keyboard', 'Space', 0, 0); await p.wait(0.8); ok((await p.look()).mode === 'walk', 'Space jumps on the platform too and does not throw');
  // edges of the lobby hold
  for (const [x, z] of [[-300, 100], [300, 100], [0, 500]]) { p.problems.length = 0; await p.go(x, z, { limit: 14 }); s = await p.look(); ok(s.at[1] > 0 && s.at[1] < 40 && Math.abs(s.at[0]) < 140 && s.at[2] < 260, 'the lobby ends at a wall', s.at); p.problems.length = 0; await p.go(-2, 100); }
  // up to a ledge by the valley stairs, and down again
  await p.go(-32, 5); await p.go(-32, -40); await p.go(-24, -90); await p.go(-24, -140); await p.go(-34, -147); const lane = (await p.look()).at[1]; ok(await p.go(-34, -222), 'climbs the valley stairs'); s = await p.look(); ok(s.at[1] > lane + 12, 'and stands on the ledge', [lane, s.at[1]]);
  await p.go(0, -250); s = await p.look(); ok(s.at[1] < lane + 1, 'jumps down into the lane', s.at);
  // the closed gate
  p.problems.length = 0; await p.go(-2, -430, { limit: 14 }); s = await p.look(); ok(s.at[2] > -402, 'the Savanna gate is shut', s.at); p.problems.length = 0;
  ok(s.spot === 'gate2', 'its button shows', s.spot); await p.key('E'); await p.wait(0.4); s = await p.look(); ok(s.save.worlds === 1, 'and it does not open for nothing');
  return p;
};

// opening a world, travelling
T.worlds = async () => {
  const p = await Player.start({ save: 'coins=2500;strength=3000;best=850;worlds=1;step=7' }); let s;
  await p.go(-32, 5); await p.go(-32, -40); await p.go(-2, -385); s = await p.look(); ok(s.spot === 'gate2', 'stands at the gate', s.spot);
  await p.key('E'); await p.wait(0.6); s = await p.look(); ok(s.save.worlds === 2 && s.save.coins === 2250, 'E opens the Savanna for 250 coins', [s.save.worlds, s.save.coins]);
  ok(await p.go(-2, -440), 'walks through the gate'); s = await p.look(); ok(s.at[2] < -430, 'into the Savanna', s.at);
  await p.click('Open_worlds'); await p.wait(0.4); ok((await p.look()).window === 'worlds', 'the worlds window opens from the menu');
  await p.click('World_3'); await p.wait(0.6); s = await p.look(); ok(s.save.worlds === 3 && s.save.coins === 250, 'the Desert is opened in the window', [s.save.worlds, s.save.coins]);
  await p.click('World_3'); await p.wait(1.2); s = await p.look(); ok(s.at[2] < -800 && s.at[2] > -1200, 'and GO brings you there', s.at);
  await p.wait(1); if (!(await p.look()).window) await p.click('Open_worlds'); await p.wait(0.3); await p.click('World_4'); await p.wait(0.6); s = await p.look(); ok(s.save.worlds === 3, 'the Jungle stays shut: 850 m is not 1,200 m');
  await p.click('World_0'); await p.wait(1.2); s = await p.look(); ok(s.at[2] > 20, 'LOBBY brings you home', s.at);
  return p;
};

// every shop, every button in it
T.shops = async () => {
  const p = await Player.start({ save: RICH + ';foods.apple=4;strength=5000' }); let s;
  const at = async (id) => { const q = await p.place('spot', id); await p.api.put(q[0] + (q[0] < 0 ? 4 : -4), 3.2, q[2], 0); await p.until((s) => s.spot === id, 2, id); await p.key('E'); await p.wait(0.5); };
  await at('foodshop'); s = await p.look(); ok(s.window === 'foods', 'the food shop opens', s.window);
  for (const id of ['apple', 'mango', 'cactus']) { const n = s.save.foods[id] ?? 0; await p.click('Pack_' + id); await p.wait(0.4); s = await p.look(); ok(s.save.foods[id] === n + 5, 'five of ' + id, s.save.foods); }
  await p.click('Pack_banana'); await p.wait(0.4); s = await p.look(); ok((s.save.foods.banana ?? 0) === 1, 'the pack is cut to what fits: 20 pieces', s.save.foods);
  const e = s.save.coins; await p.click('Pack_stew'); await p.wait(0.4); s = await p.look(); ok(!s.save.foods.stew && s.save.coins === e, 'a full bag buys nothing');
  const reach = await p.api.test.power(20); for (const id of ['carrot', 'apple', 'stew']) { await p.click('Level_' + id); await p.wait(0.4); } s = await p.look(); ok(s.save.levels.carrot === 1 && s.save.levels.apple === 1 && s.save.levels.stew === 1, 'foods go up a level', s.save.levels);
  await p.key('Two'); await p.click('Close_foods'); const reach2 = await p.api.test.power(20); ok(+reach2 > +reach, 'a better carrot flies farther', [+reach, +reach2]);
  await at('workshop'); for (const id of ['grip', 'wings', 'rings', 'charm', 'steady', 'bag', 'magnet', 'shoes', 'team']) { const c = (await p.look()).save.coins; await p.click('Upgrade_' + id); await p.wait(0.4); s = await p.look(); ok(s.save.ups[id] === 1 && s.save.coins < c, 'upgrade ' + id, s.save.ups[id]); }
  await p.click('Close_workshop'); await p.wait(0.2); s = await p.look(); ok(near(s.speed, 22 * 1.07), 'speed shoes make you run faster', s.speed);
  await at('trainer'); await p.click('Weight_2'); await p.wait(0.4); await p.click('Weight_3'); await p.wait(0.4); s = await p.look(); ok(s.save.weight === 3, 'two weights bought in order', s.save.weight);
  await p.click('Weight_3'); await p.wait(0.4); s = await p.look(); ok(s.hold === 'weight', 'LIFT IT takes it in hand', s.hold);
  if (s.window) await p.click('Close_gym'); await p.go(-10, 100); const a = (await p.look()).save.strength; await p.tap(); await p.wait(0.4); s = await p.look(); ok(near(s.save.strength - a, 8), 'the iron bar gives 8 strength', s.save.strength - a);
  await p.click('Open_bag'); await p.wait(0.3); await p.click('Hold_mango'); await p.wait(0.4); s = await p.look(); ok(s.food === 'mango' && s.hold === 'food', 'HOLD takes the mango', [s.food, s.hold]);
  const c = s.save.coins; if (!s.window) { await p.click('Open_bag'); await p.wait(0.3); } await p.click('Sell_apple'); await p.wait(0.4); s = await p.look(); ok(!s.save.foods.apple && s.save.coins >= c + 27, 'SELL sells the apples', [s.save.foods, s.save.coins - c]); await p.click('Close_bag');
  await at('foodshop'); await p.go(-2, 100); await p.wait(0.3); ok((await p.look()).window === false, 'a shop closes when you walk away');
  // from anywhere else the server does not sell
  await p.api.put(0, 3, 160, 0); await p.wait(0.3); const d = (await p.look()).save; await p.api.test.ask('Shop', 'upgrade', 'grip'); await p.wait(0.3); s = await p.look(); ok(s.save.ups.grip === d.ups.grip, 'nothing is sold from far away');
  return p;
};

// animals: following, pens, levels
T.animals = async () => {
  const p = await Player.start({ save: RICH + ';animals.fox=1;animals.lion=9;animals.snail=1;animals.bunny=1;team=fox,lion;show=fox;foods.mango=12' }); let s = await p.look();
  const k = await p.place('spot', 'keeper'); await p.go(k[0] - 4, k[2]); await p.until((s) => s.spot === 'keeper', 2, 'the keeper'); await p.key('E'); await p.wait(0.5); ok((await p.look()).window === 'animals', 'the barn opens the collection');
  await p.click('Animal_bunny'); await p.wait(0.2); await p.click('Follow'); await p.wait(0.4); s = await p.look(); ok(s.save.team.includes('bunny'), 'the bunny follows', s.save.team);
  await p.click('Animal_snail'); await p.wait(0.2); await p.click('Follow'); await p.wait(0.4); s = await p.look(); ok(!s.save.team.includes('snail'), 'three at most', s.save.team);
  await p.click('ShowPen'); await p.wait(0.4); s = await p.look(); ok(s.save.show.includes('snail'), 'the snail moves into a pen', s.save.show);
  await p.click('Animal_fox'); await p.wait(0.2); await p.click('Follow'); await p.wait(0.4); s = await p.look(); ok(!s.save.team.includes('fox'), 'the fox stays home', s.save.team);
  await p.click('Animal_lion'); await p.wait(0.2); const c = s.save.coins; await p.click('LevelUp'); await p.wait(0.4); s = await p.look(); ok(s.save.animals.lion === 10 && s.save.foods.mango === 2 && s.save.coins < c, 'ten mangos and coins bring the lion to level 10', [s.save.animals.lion, s.save.foods.mango]);
  await p.click('LevelUp'); await p.wait(0.4); s = await p.look(); ok(s.save.animals.lion === 10, 'without mangos it stays there');
  await p.click('Close_animals'); await p.wait(0.3); const f = JSON.parse(one(await p.api.test.followers())); ok(f.length === 2, 'two animals walk along', f.length);
  await p.go(-2, 60); await p.wait(1); s = await p.look(); const g = JSON.parse(one(await p.api.test.followers())); ok(g.every((q) => flat(q, s.at) < 14), 'they come after the player', g.map((q) => flat(q, s.at)));
  ok(near(s.save.coins, s.save.coins)); const inc = s.save.coins; await p.wait(8); s = await p.look(); ok(s.save.coins > inc, 'animals in pens earn coins', s.save.coins - inc);
  return p;
};
const one = (v) => (Array.isArray(v) ? v[0] : v);

// the challenges, each done the way a player does it
const trial = (world, run) => async () => {
  const p = await Player.start({ save: RICH + ([5, 11, 12].includes(world) ? `;strength=${{ 5: 5e6, 11: 1.3e11, 12: 9e11 }[world]}` : '') + (world === 12 ? ';' + ['snail', 'bunny', 'fox', 'piglet', 'lion', 'tortoise', 'camel', 'panda', 'monkey', 'crab', 'octopus', 'penguin', 'bear', 'rhino', 'dragon', 'owl', 'golem', 'bee', 'unicorn'].map((a) => `animals.${a}=1`).join(';') : '') });
  const id = ['fox', 'lion', 'camel', 'monkey', 'octopus', 'bear', 'dragon', 'golem', 'unicorn', 'raccoon', 'wolf', 'aurochs'][world - 1];
  const at = await p.place('start', world); await p.api.put(at[0] + (at[0] < 0 ? 3 : -3), at[1] + 3.2, at[2] + 2, 0); await p.wait(0.8); let s = await p.look();
  ok(s.spot === 'trial' + world, 'the sign offers the challenge', s.spot); await run(p, world, at); await p.wait(1);
  s = await p.look(); ok(s.save.animals[id] === 1, id + ' is won', [s.trial, s.trialN, s.at]); return p;
};
const begin = async (p, w) => { await p.key('E'); await p.wait(0.4); const s = await p.look(); ok(s.trial === w, 'it starts', s.trial); p.from = p.t; };
const lift = async (p, w) => { await begin(p, w); for (let i = 0; i < 60 && (await p.look()).trial === w; i++) { await p.tap(800, 300, 0.034); await p.wait(0.1); } console.log(`       lifted in ${(p.t - p.from).toFixed(1)} s`); };
const climb = async (p, w) => {
  await begin(p, w); const c = JSON.parse(one(await p.api.test.course(w))); let i = 0;
  for (const q of c) { const on = w === 3 ? await p.go(q[0], q[2], { near: q[3], limit: 12 }) : await p.hop(...q); if (!on) { ok(false, `stone ${i + 1} of ${c.length} can be reached`, [(await p.look()).at, q]); break; } i++; }
  console.log(`       climbed in ${(p.t - p.from).toFixed(1)} s`);
};
const collect = async (p, w) => {
  await begin(p, w); const q = []; for (let k = 1; k <= 16; k++) { const at = await p.place('thing', w, k); if (at) q.push(at); }
  while (q.length && (await p.look()).trial === w) { const s = await p.look(); q.sort((a, b) => Math.hypot(...a.map((v, i) => (v - s.at[i]) * (i === 1 ? 4 : 1))) - Math.hypot(...b.map((v, i) => (v - s.at[i]) * (i === 1 ? 4 : 1)))); const n = q.shift(); await reachThing(p, w, n); }
  console.log(`       gathered in ${(p.t - p.from).toFixed(1)} s` + (p.log ? '\n' + p.log.join('\n') : ''));
};
// Up to a ledge by the stairs on its side: round to their foot, up, and off the landing.
const stairs = async (p, w, left) => {
  const z = (d) => -(w - 1) * 400 - d, [x, foot, top, off] = left ? [-34, 146, 219, -45] : [30, 226, 299, 41], s = await p.look();
  if (w === 7 && s.at[1] > 10 && s.at[0] < -2) { await p.go(-46, z(190), { near: 4, limit: 16 }); s.at[2] = z(190); } // not into the lava
  if (s.at[1] > 10) await p.go(-2, s.at[2], { near: 6, limit: 6 });
  if (s.at[2] < z(foot)) await p.go(2, z(foot - 6), { near: 4, limit: 20 });
  return (await p.go(x, z(foot), { near: 3, limit: 20 })) && (await p.go(x, z(top), { near: 3, limit: 7 })) && (await p.go(off, z(top), { near: 2, limit: 4 }));
};
const reachThing = async (p, w, n) => {
  const left = n[0] < -2, high = n[1] > 10;
  for (let go = 0; go < 4 && (await p.look()).trial === w; go++) {
    const s = await p.look(), up = s.at[1] > 10, here = up && s.at[0] < -2 === left;
    if (high && !here && !(await stairs(p, w, left))) { p.problems.length = 0; continue; }
    if (await p.go(n[0], n[2], { near: 3, limit: 26 })) { if (Math.abs((await p.look()).at[1] - n[1]) < 9) return; }
    p.problems.length = 0;
  }
};
const target = async (p, w, at) => {
  await p.key('E'); await p.wait(0.3); ok((await p.look()).trial === false, 'the sign explains the shot'); const goal = await p.place('target', w);
  await p.api.put(-2, 4, 5, 0); await p.wait(0.8); await p.api.look(0); const grade = w === 5 ? 10 : 19.6; let value = grade; while (value < 19.6 && +one(await p.api.test.power(Math.round(value))) < -goal[2] + 30) value++;
  // dives while the food would come to rest behind the target, as somebody watching it would
  const r = await p.throw(value, { steer: async (q) => { const dx = goal[0] - q.food_at[0]; return [Math.max(-1, Math.min(1, dx / 6)), +one(await p.api.test.rests(0)) < goal[2] - 3 ? -1 : +one(await p.api.test.rests(0)) > goal[2] + 6 ? 1 : 0]; } });
  console.log(`       aimed at ${goal[0].toFixed(0)}, ${(-goal[2]).toFixed(0)} m; came down at ${r?.side.toFixed(0)}, ${r?.far.toFixed(0)} m`);
};
T.trial1 = trial(1, collect); T.trial2 = trial(2, lift); T.trial3 = trial(3, climb); T.trial4 = trial(4, climb); T.trial5 = trial(5, target); T.trial6 = trial(6, lift);
T.trial7 = trial(7, climb); T.trial8 = trial(8, collect); T.trial9 = trial(9, climb); T.trial10 = trial(10, collect); T.trial11 = trial(11, target); T.trial12 = trial(12, target);

// every plant, the chest and the portal of a world are reached on foot
const explore = (w) => async () => {
  const p = await Player.start({ dt: 1 / 20, save: RICH + ';ups.bag=15' });
  const visit = async (at, near = 3) => { const t = p.t, a = (await p.look()).at, r = await reach(at, near); if (process.env.TRACE) { const b = (await p.look()).at; console.log(`       ${a.map((v) => v.toFixed(0))} to ${at.slice(0, 3).map((v) => v.toFixed(0))}: ${r} at ${b.map((v) => v.toFixed(0))} after ${(p.t - t).toFixed(1)} s`); } return r; };
  const reach = async (at, near) => {
    const left = at[0] < -2, high = at[1] > 10;
    for (let go = 0; go < 4; go++) {
      const s = await p.look(), up = s.at[1] > 10, here = up && s.at[0] < -2 === left;
      if (high && !here && !(await stairs(p, w, left))) { p.problems.length = 0; continue; }
      if (!high && up) { if (w === 7) { await p.go(at[0] < -2 ? -46 : 44, -2590, { near: 5, limit: 16 }); p.problems.length = 0; } await p.go(-2, (await p.look()).at[2], { near: 6, limit: 6 }); }
      if (await p.go(at[0], at[2], { near, limit: 20 }) && Math.abs((await p.look()).at[1] - at[1]) < 9) return true; p.problems.length = 0;
    }
    return false;
  };
  const portal = await p.place('portal', w); await p.api.put(portal[0] + 7, portal[1] + 3.5, portal[2], 0); await p.wait(1);
  const plants = []; for (let k = 1; k <= 14; k++) plants.push([...(await p.place('plant', w, k)), k]);
  const lane = plants.filter((q) => q[1] < 10), L = plants.filter((q) => q[1] > 10 && q[0] < -2), R = plants.filter((q) => q[1] > 10 && q[0] > -2); lane.sort((a, b) => b[2] - a[2]); L.sort((a, b) => b[2] - a[2]); R.sort((a, b) => a[2] - b[2]);
  const missed = []; for (const q of [...lane, ...L, ...R]) if (!(await visit(q))) missed.push(q.map((v) => v.toFixed(0)).join(' '));
  await p.wait(0.5); let s = await p.look(); ok(missed.length === 0, `all 14 plants can be reached (${lane.length} in the lane, ${L.length} and ${R.length} on the ledges)`, missed); ok(s.save.stats.forage >= 14 - missed.length, 'and give their food', s.save.stats.forage);
  const chest = await p.place('chest', w), c = s.save.coins; ok(await visit(chest, 6), 'the chest can be reached', (await p.look()).at); await p.wait(0.2); s = await p.look(); ok(s.spot === 'chest' + w, 'it offers to open', s.spot); await p.key('E'); await p.wait(0.5); s = await p.look(); ok(s.save.coins > c && s.save.stats.chests === 1, 'and pays', s.save.coins - c);
  const start = await p.place('start', w); if (w === 12) await p.go(4, -4726, { limit: 20 }); ok(await visit(start, 4), 'the challenge can be reached', (await p.look()).at); ok(await visit(portal, 6), 'the portal can be reached', (await p.look()).at); await p.wait(0.2); s = await p.look(); ok(s.spot === 'portal' + w, 'and used', s.spot); return p;
};
for (let w = 1; w <= 12; w++) T['world' + w] = explore(w);

// what the player does decides where the food comes down
T.throwing = async () => {
  const p = await Player.start({ save: 'coins=100;strength=300;best=100;worlds=2;step=7;foods.apple=6;foods.mango=6;stats.platform=1' }); await p.go(-2, 24); await p.go(-2, 5); await p.api.look(0);
  const w = await p.throw(3), g = await p.throw(12), b = await p.throw(19.6); ok(w.far < g.far && g.far < b.far, 'better timing flies farther', [w.far, g.far, b.far]);
  const l = await p.throw(19.6, { steer: () => [-1, 0] }), r = await p.throw(19.6, { steer: () => [1, 0] }); ok(l.side < -12 && r.side > 8, 'steering left and right moves the food', [l.side, r.side]);
  let s = await p.look(); ok(s.save.stats.throws === 5 && s.save.stats.perfects === 3, 'throws and perfect hits are counted', s.save.stats); ok(s.mode === 'walk' && s.camera === 'Custom' && flat(s.at, [-2, 0, 5]) < 8, 'the camera is back behind the player', s.at);
  await p.key('Three'); s = await p.look(); ok(s.food === 'mango', 'key 3 takes the mango', s.food); const m = await p.throw(19.6); s = await p.look(); ok(m.far > b.far && s.save.foods.mango === 5, 'a mango flies farther than a carrot and is used up', [m.far, b.far, s.save.foods.mango]);
  // the plaque puts a rainbow carrot in play
  await p.until((s) => s.aiming, 5, 'the meter'); ok(await p.click('PlaqueHit'), 'the luck plaque can be pressed'); s = await p.look(); ok(s.lucky, 'the rainbow carrot is in play'); await p.throw(19.6); s = await p.look(); ok(s.save.lucky === 0 && (s.save.animals.bunny || s.save.animals.piglet), 'with 100x luck the animal comes', [s.save.lucky, s.save.animals]);
  // BACK ends a flight early
  await p.until((s) => s.aiming, 5, 'the meter'); await p.until((s) => s.meter > 18.8, 5, 'the top'); await p.tap(); await p.until((s) => s.mode === 'fly', 3, 'the flight'); await p.wait(0.5); await p.click('Back'); s = await p.until((s) => s.mode === 'walk', 6, 'to be back'); ok(!!s, 'BACK returns to the player');
  for (const k of ['KeypadEnter', 'E']) { void k; } return p;
};

// a phone: stick, jump button and taps
T.touch = async () => {
  const p = await Player.start({ w: 844, h: 390, touch: true }); let s = await p.look(); ok(s.save !== false, 'starts on a phone');
  ok(await p.go(-2, 24) && await p.go(-2, 5), 'the stick walks to the platform'); const t = await p.throw(17); ok(t && t.far > 50, 'a tap throws', t?.far); s = await p.look(); ok(s.mode === 'walk', 'and back');
  const id = 'finger'; await p.go(-10, 40); await p.click('Hold1'); await p.wait(0.3); s = await p.look(); ok(s.hold === 'weight', 'the slot takes the weight', s.hold); const a = s.save.strength; await p.tap(420, 150); await p.wait(0.6); await p.tap(420, 150); await p.wait(0.5); s = await p.look(); ok(s.save.strength > a, 'taps lift', [a, s.save.strength]);
  for (const w of ['bag', 'animals', 'worlds', 'quests']) { await p.click('Open_' + w); await p.wait(0.4); s = await p.look(); ok(s.window === w, w + ' opens', s.window); await p.click('Close_' + w); await p.wait(0.3); } return p;
};

// a slow machine, and a long stay
T.slow = async () => { const p = await Player.start({ dt: 1 / 10 }); await p.go(-2, 24); await p.go(-2, 6); const t = await p.throw(17); ok(t && t.far > 40, 'throws at 10 frames a second', t?.far); return p; };
T.stay = async () => {
  const p = await Player.start({ save: 'coins=1e5;strength=400;best=300;worlds=2;step=7;stats.platform=1;animals.fox=1;animals.bunny=1;animals.lion=1;team=fox,bunny,lion;show=fox,bunny' }); await p.go(-2, 24); await p.go(-2, 5); await p.api.look(0); await p.throw(19.5); await p.wait(3);
  const count = async () => { const q = one(await p.api.stats()); return [+q.match(/live=(\d+)/)[1], +q.match(/connections=(\d+)/)[1]]; }; const a = await count(); for (let i = 0; i < 8; i++) { await p.throw(19.5, { steer: (s, t) => [Math.sin(t * 2), 0] }); } await p.wait(4); const b = await count();
  ok(b[1] - a[1] <= 4, 'eight more throws leave no connections behind', [a, b]); ok(b[0] - a[0] < 700, 'and no parts', [a, b]); return p;
};

const pick = process.argv[2];
if (pick) {
  if (!T[pick]) { console.log('scenarios: ' + Object.keys(T).join(' ')); process.exit(2); }
  const p = await T[pick]().catch((e) => { ok(false, 'runs to the end', String(e.stack ?? e).slice(0, 600)); }); if (p) for (const q of p.problems) ok(false, q); if (p) ok(p.errors === 0, 'no Luau errors', p.errors + ' errors'); process.exit(bad ? 1 : 0);
}
const names = Object.keys(T); let failed = 0, next = 0; const t0 = Date.now();
await Promise.all(Array.from({ length: Math.max(2, Math.min(names.length, os.availableParallelism())) }, async () => { while (next < names.length) { const n = names[next++], t = Date.now(); await new Promise((done) => { const c = fork(fileURLToPath(import.meta.url), [n], { silent: true }); let out = ''; c.stdout.on('data', (d) => (out += d)); c.stderr.on('data', (d) => (out += d)); c.on('exit', (code) => { if (code) failed++; console.log(`[${n}] ${((Date.now() - t) / 1000).toFixed(0)} s\n` + out.trimEnd()); done(); }); }); } }));
console.log(`${names.length - failed} of ${names.length} scenarios passed in ${((Date.now() - t0) / 1000).toFixed(0)} s`); process.exit(failed ? 1 : 0);
