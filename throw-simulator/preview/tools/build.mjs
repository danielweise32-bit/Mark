// Bundles the shim, the reflection table and the Luau game source into one self-contained page.
import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
import esbuild from 'esbuild';
const here = path.dirname(fileURLToPath(import.meta.url)), root = path.join(here, '..'), src = path.join(root, '..', 'src');
const NM = path.join(root, 'node_modules');
export function compose(extra = '') {
  // font metrics: Roblox's TextSize is the line height, so em = TextSize / (ascent + descent)
  const woff2 = path.join(NM, '@fontsource/fredoka-one/files/fredoka-one-latin-400-normal.woff2');
  const { asc, desc, adv } = JSON.parse(fs.readFileSync(path.join(root, 'font-metrics.json'), 'utf8'));
  const line = +(asc + desc).toFixed(4);
  const metrics = `local FONT_METRICS={FredokaOne={line=${line},default=1.2,adv={${Object.entries(adv).map(([k, v]) => `[${k}]=${v}`)}}}}`;
  const mods = [], map = [];
  const project = JSON.parse(fs.readFileSync(path.join(src, '..', 'default.project.json'), 'utf8'));
  const walk = (node, p) => {
    if (node.$path) for (const e of fs.readdirSync(path.join(src, '..', node.$path), { recursive: true }).sort()) {
      if (!e.endsWith('.luau')) continue;
      const base = path.basename(e), cls = base.endsWith('.client.luau') ? 'LocalScript' : base.endsWith('.server.luau') ? 'Script' : 'ModuleScript';
      mods.push({ key: node.$path + '/' + e, file: path.join(src, '..', node.$path, e), at: [...p, ...path.dirname(e).split(path.sep).filter((x) => x !== '.')].join('/'), name: base.replace(/(\.client|\.server)?\.luau$/, ''), cls });
    }
    for (const [k, v] of Object.entries(node)) if (!k.startsWith('$')) walk(v, [...p, k]);
  };
  for (const [k, v] of Object.entries(project.tree)) if (!k.startsWith('$')) walk(v, [k]);
  for (const m of mods) m.at = m.at.replace(/^StarterPlayer\//, '');
  let chunk = ''; const add = (s, name) => { const l = chunk.split('\n').length; chunk += s + '\n'; if (name) map.push([l, name]); };
  add(metrics);
  add('local REFLECTION=(function()'); add(fs.readFileSync(path.join(root, 'reflection.luau'), 'utf8'), 'reflection'); add('end)()');
  add('local MODULES={}'); add('local R=(function()'); add(fs.readFileSync(path.join(root, 'roblox.luau'), 'utf8'), 'roblox.luau'); add('end)()');
  add('local game,workspace,Instance,Enum,typeof,task,require,time,os=R.game,R.workspace,R.Instance,R.Enum,R.typeof,R.task,R.require,R.time,R.os');
  add('local Vector2,Vector3,CFrame,Color3,UDim,UDim2,ColorSequence,ColorSequenceKeypoint,NumberSequence,NumberSequenceKeypoint,NumberRange,Random,Font,RaycastParams=R.Vector2,R.Vector3,R.CFrame,R.Color3,R.UDim,R.UDim2,R.ColorSequence,R.ColorSequenceKeypoint,R.NumberSequence,R.NumberSequenceKeypoint,R.NumberRange,R.Random,R.Font,R.RaycastParams');
  for (const m of mods) { add(`MODULES[${JSON.stringify(m.key)}]=function(script, require)`); add(fs.readFileSync(m.file, 'utf8'), m.key); add('end'); }
  for (const m of mods) add(`R.api.addScript(${JSON.stringify(m.key)},${JSON.stringify(m.cls)},${JSON.stringify(m.at)},${JSON.stringify(m.name)})`);
  if (extra) { add('R.api.test=(function()'); add(extra, 'test'); add('end)()'); }
  add('return R.api');
  return { chunk, map, line, asc, woff2, modules: mods.map((m) => m.key) };
}
export const locate = (map, s) => s.replace(/(?:\[string "game"\]|game):(\d+)/g, (m, l) => { let n = ['?', 0]; for (const [a, b] of map) if (+l >= a) n = [b, a]; return n[0] + ':' + (l - n[1] + 1); });
export async function build({ out = path.join(root, 'dist'), emoji = process.env.EMOJI_FONT, extra = '' } = {}) {
  const { chunk, map, line, asc, woff2, modules } = compose(extra);
  const game = `export const chunk=${JSON.stringify(chunk)};export const fonts={FredokaOne:{family:'"Fredoka One","Emoji","Noto Color Emoji",sans-serif',line:${line},asc:${asc}}};const map=${JSON.stringify(map)};
export const mapError=(s)=>s.replace(/(?:\\[string "game"\\]|game):(\\d+)/g,(m,l)=>{let n=['?',0];for(const [a,b] of map)if(+l>=a)n=[b,a];return n[0]+':'+(l-n[1]+1)});`;
  const res = await esbuild.build({ entryPoints: [path.join(root, 'main.js')], bundle: true, format: 'esm', write: false, minify: true, target: 'es2022', external: ['fs', 'path', 'url', 'crypto', 'ws', 'node:*', 'module'], logLevel: 'error',
    plugins: [{ name: 'game', setup(b) { b.onResolve({ filter: /^virtual:game$/ }, () => ({ path: 'game', namespace: 'v' })); b.onLoad({ filter: /.*/, namespace: 'v' }, () => ({ contents: game, loader: 'js' })); } }] });
  const b64 = (p) => fs.readFileSync(p).toString('base64');
  const emojiFace = emoji && fs.existsSync(emoji) ? `@font-face{font-family:"Emoji";src:url(data:font/ttf;base64,${b64(emoji)})}` : '';
  const html = `<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,user-scalable=no"><title>Throw simulator</title><meta name="claude:search" content="Playable browser preview of a Roblox throw simulator: walk round a studded lobby with WASD or a touch stick, lift weights in the gym, buy food and upgrades in the shops, step onto the platform, time the power meter, steer the flying food through rings, and explore twelve worlds from Forest to Eclipse Kingdom. 25 animals to win by throws and challenges, quests, awards, leaderboards. Runs the real Luau client and server scripts in a copy of the Roblox API; progress lasts until the page is closed."><style>@font-face{font-family:"Fredoka One";src:url(data:font/woff2;base64,${b64(woff2)})}${emojiFace}html,body{margin:0;height:100%;overflow:hidden;background:#000}canvas{position:absolute;left:0;top:0;touch-action:none}</style></head><body><canvas id="gl"></canvas><canvas id="gui"></canvas><script type="module">${res.outputFiles[0].text.replaceAll('</script', '<\\/script')}</script></body></html>`;
  fs.mkdirSync(out, { recursive: true }); fs.writeFileSync(path.join(out, 'index.html'), html);
  return { bytes: html.length, modules };
}
if (process.argv[1] === fileURLToPath(import.meta.url)) console.log(await build());
