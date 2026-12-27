// Tests the server scripts: throws, shops, worlds, challenges, animals, quests, saving, several players. Every group gets a server of its own.
//   node tools/server.mjs [group]
import fs from 'node:fs'; import path from 'node:path'; import { fork } from 'node:child_process'; import { fileURLToPath } from 'node:url';
import { boot, errors } from './run.mjs';
const here = path.dirname(fileURLToPath(import.meta.url)), one = (v) => (Array.isArray(v) ? v[0] : v), pick = process.argv[2];
if (pick) {
  const api = await boot({ ServerOnly: true }, fs.readFileSync(path.join(here, 'server.test.luau'), 'utf8')); await api.advance(1 / 30); await api.test.start(pick);
  let out = ''; for (let i = 0; i < 30 * 1200 && !(out = one(await api.test.result())); i++) await api.advance(1 / 30);
  console.log(out || 'FAILED\n  never finished'); if (errors()) console.log('  FAIL ' + errors() + ' Luau errors'); process.exit(out.startsWith('passed') && !errors() ? 0 : 1);
}
const names = ['rules', 'throwing', 'shops', 'world', 'trials', 'animals', 'quests', 'saving', 'trouble', 'crowd']; let failed = 0;
await Promise.all(names.map((n) => new Promise((done) => { const p = fork(fileURLToPath(import.meta.url), [n], { silent: true }); let out = ''; p.stdout.on('data', (d) => (out += d)); p.stderr.on('data', (d) => (out += d)); p.on('exit', (c) => { if (c) failed++; console.log(`[${n}] ` + out.trimEnd()); done(); }); })));
console.log(failed ? failed + ' group(s) failed' : 'all server tests passed'); process.exit(failed ? 1 : 0);
