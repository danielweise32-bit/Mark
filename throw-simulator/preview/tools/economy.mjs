// How long the game lasts: plays the real rules for hours with players of different skill.
//   node tools/economy.mjs [hours]
import fs from 'node:fs'; import path from 'node:path'; import { fork } from 'node:child_process'; import { fileURLToPath } from 'node:url';
import { boot } from './run.mjs';
const here = path.dirname(fileURLToPath(import.meta.url)), [hours = '10', skill] = process.argv.slice(2);
if (skill !== undefined) {
  const api = await boot({ ServerOnly: true }, fs.readFileSync(path.join(here, 'economy.test.luau'), 'utf8')); await api.advance(1 / 30);
  const [text] = await api.test.go(7, +skill, +hours); console.log(text); process.exit(0);
}
await Promise.all([0, 0.5, 1].map((s) => new Promise((done) => fork(fileURLToPath(import.meta.url), [hours, String(s)]).on('exit', done))));
