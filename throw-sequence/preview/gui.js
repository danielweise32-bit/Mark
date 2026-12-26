// Canvas painter for the subset of Roblox GUI objects the game uses.
const nums = (s) => s.split(',').map(Number);
const css = (c, a = 1) => `rgba(${Math.round(Math.max(0, Math.min(1, c[0])) * 255)},${Math.round(Math.max(0, Math.min(1, c[1])) * 255)},${Math.round(Math.max(0, Math.min(1, c[2])) * 255)},${a})`;
export const FONTS = {};

export class GuiTree {
  constructor() { this.nodes = new Map(); this.kids = new Map(); }
  set(id, cls, parent, props) {
    let n = this.nodes.get(id);
    if (n && n.parent !== parent) { this.kids.get(n.parent)?.delete(id); }
    if (!n) { n = { id, p: {} }; this.nodes.set(id, n); }
    n.cls = cls; n.parent = parent;
    if (!this.kids.has(parent)) this.kids.set(parent, new Set());
    this.kids.get(parent).add(id);
    n.p = props; n.order = null;
    // mark the owning SurfaceGui for repaint
    let r = n; while (r && r.cls !== 'SurfaceGui') r = this.nodes.get(r.parent);
    if (r) r.dirty = true;
  }
  remove(id) { const n = this.nodes.get(id); if (!n) return; this.kids.get(n.parent)?.delete(id); this.nodes.delete(id); this.kids.delete(id); }
  children(id) { return [...(this.kids.get(id) ?? [])].map((k) => this.nodes.get(k)).filter(Boolean); }
}

const sample = (keys, t) => {
  if (t <= keys[0][0]) return keys[0].slice(1);
  for (let i = 1; i < keys.length; i++) if (t <= keys[i][0]) {
    const a = keys[i - 1], b = keys[i], k = b[0] === a[0] ? 1 : (t - a[0]) / (b[0] - a[0]);
    return a.slice(1).map((v, j) => v + (b[j + 1] - v) * k);
  }
  return keys[keys.length - 1].slice(1);
};
const parseSeq = (s) => s.split(';').map((k) => k.split(':').map(Number));

function paintStyle(ctx, x, y, w, h, color, alpha, grad) {
  if (!grad) return css(color, alpha);
  const th = (Number(grad.p.Rotation || 0) * Math.PI) / 180, dx = Math.cos(th), dy = Math.sin(th);
  const L = Math.abs(w * dx) + Math.abs(h * dy), off = nums(grad.p.Offset ?? '0,0');
  const cx = x + w / 2 + off[0] * w, cy = y + h / 2 + off[1] * h;
  const g = ctx.createLinearGradient(cx - (dx * L) / 2, cy - (dy * L) / 2, cx + (dx * L) / 2, cy + (dy * L) / 2);
  const C = parseSeq(grad.p.Color), T = parseSeq(grad.p.Transparency);
  for (const t of [...new Set([...C, ...T].map((k) => k[0]))].sort((a, b) => a - b)) {
    const c = sample(C, t), tr = sample(T, t)[0];
    g.addColorStop(Math.min(1, Math.max(0, t)), css([c[0] * color[0], c[1] * color[1], c[2] * color[2]], alpha * (1 - tr)));
  }
  return g;
}
function rr(ctx, x, y, w, h, r) { ctx.beginPath(); ctx.roundRect(x, y, Math.max(0, w), Math.max(0, h), Math.max(0, Math.min(r, w / 2, h / 2))); }

export class Painter {
  constructor(tree) { this.tree = tree; this.strokeScale = 1; }
  // TextScaled: the largest size whose line fits the box
  fit(ctx, p, f, w, h) { ctx.font = `100px ${f.family}`; ctx.fontKerning = 'none'; const u = ctx.measureText(p.Text).width / 100 / f.line; return Math.min(h, w / Math.max(u, 0.01)); }
  paintRoot(ctx, root, w, h) {
    for (const c of this.sorted(root.id)) this.draw(ctx, c, 0, 0, w, h, 1);
  }
  sorted(id) {
    return this.tree.children(id).filter((n) => !n.cls.startsWith('UI')).sort((a, b) => (Number(a.p.ZIndex ?? 1) - Number(b.p.ZIndex ?? 1)) || a.id - b.id);
  }
  draw(ctx, n, px, py, pw, ph, ga) {
    const p = n.p;
    if (p.Visible === '0') return;
    const s = nums(p.Size), o = nums(p.Position), a = nums(p.AnchorPoint);
    const w = s[0] * pw + s[1], h = s[2] * ph + s[3];
    const x = px + o[0] * pw + o[1] - a[0] * w, y = py + o[2] * ph + o[3] - a[1] * h;
    const rot = Number(p.Rotation || 0);
    if (n.cls === 'CanvasGroup') ga *= 1 - Number(p.GroupTransparency || 0); // per-element approximation of group alpha
    if (ga <= 0.002) return;
    ctx.save();
    const us = this.tree.children(n.id).find((k) => k.cls === 'UIScale');
    if (us && Number(us.p.Scale) !== 1) { const k = Number(us.p.Scale), ax = px + o[0] * pw + o[1], ay = py + o[2] * ph + o[3]; ctx.translate(ax, ay); ctx.scale(k, k); ctx.translate(-ax, -ay); }
    if (rot) { ctx.translate(x + w / 2, y + h / 2); ctx.rotate((rot * Math.PI) / 180); ctx.translate(-(x + w / 2), -(y + h / 2)); }
    const kids = this.tree.children(n.id);
    let corner = 0, grad = null; const strokes = [];
    for (const k of kids) {
      if (k.cls === 'UICorner') { const r = nums(k.p.CornerRadius); corner = r[0] * Math.min(w, h) + r[1]; }
      else if (k.cls === 'UIGradient' && k.p.Enabled !== '0') grad = k;
      else if (k.cls === 'UIStroke' && k.p.Enabled !== '0') strokes.push(k);
    }
    const isText = n.cls === 'TextLabel' || n.cls === 'TextButton';
    const hasText = isText && p.Text !== '';
    corner = Math.max(0, Math.min(corner, w / 2, h / 2));
    for (const k of strokes) {
      if (isText && k.p.ApplyStrokeMode === 'Contextual') continue;
      const t = Number(k.p.Thickness), al = ga * (1 - Number(k.p.Transparency));
      if (al <= 0.002 || t <= 0) continue;
      const kg = this.tree.children(k.id).find((c) => c.cls === 'UIGradient');
      const pos = k.p.BorderStrokePosition, d = pos === 'Center' ? 0 : pos === 'Inner' ? -t / 2 : t / 2;
      ctx.strokeStyle = paintStyle(ctx, x - t, y - t, w + 2 * t, h + 2 * t, nums(k.p.Color), al, kg);
      ctx.lineWidth = t; ctx.lineJoin = 'round';
      rr(ctx, x - d, y - d, w + 2 * d, h + 2 * d, corner > 0 ? corner + d : 0); ctx.stroke();
    }
    const ba = ga * (1 - Number(p.BackgroundTransparency ?? 0));
    if (ba > 0.002 && w > 0 && h > 0) {
      ctx.fillStyle = paintStyle(ctx, x, y, w, h, nums(p.BackgroundColor3), ba, grad);
      rr(ctx, x, y, w, h, corner); ctx.fill();
    }
    if (n.image) ctx.drawImage(n.image, x, y, w, h);
    if (hasText) this.text(ctx, n, x, y, w, h, ga, grad, strokes);
    if (p.ClipsDescendants === '1' || n.cls === 'CanvasGroup') { rr(ctx, x, y, w, h, n.cls === 'CanvasGroup' ? corner : 0); ctx.clip(); }
    for (const c of this.sorted(n.id)) this.draw(ctx, c, x, y, w, h, ga);
    ctx.restore();
  }
  text(ctx, n, x, y, w, h, ga, grad, strokes) {
    const p = n.p, f = FONTS[p.Font] ?? FONTS.FredokaOne, size = p.TextScaled === '1' ? this.fit(ctx, p, f, w, h) : Number(p.TextSize), em = size / f.line;
    ctx.font = `${em}px ${f.family}`; ctx.fontKerning = 'none';
    ctx.textBaseline = 'alphabetic';
    const tw = ctx.measureText(p.Text).width;
    const tx = p.TextXAlignment === 'Left' ? x : p.TextXAlignment === 'Right' ? x + w - tw : x + (w - tw) / 2;
    const ty = (p.TextYAlignment === 'Top' ? y : p.TextYAlignment === 'Bottom' ? y + h - size : y + (h - size) / 2) + f.asc * em;
    ctx.textAlign = 'left';
    for (const k of strokes) {
      if (k.p.ApplyStrokeMode !== 'Contextual') continue;
      const t = Number(k.p.Thickness) * this.strokeScale, al = ga * (1 - Number(k.p.Transparency));
      if (al <= 0.002) continue;
      const kg = this.tree.children(k.id).find((c) => c.cls === 'UIGradient');
      ctx.strokeStyle = paintStyle(ctx, x, y, w, h, nums(k.p.Color), al, kg);
      ctx.lineWidth = 2 * t; ctx.lineJoin = k.p.LineJoinMode === 'Miter' ? 'miter' : 'round';
      ctx.strokeText(p.Text, tx, ty);
    }
    const ta = ga * (1 - Number(p.TextTransparency));
    if (ta > 0.002) { ctx.globalAlpha = 1; ctx.fillStyle = paintStyle(ctx, x, y, w, h, nums(p.TextColor3), ta, grad); if (/\p{Extended_Pictographic}/u.test(p.Text)) { ctx.globalAlpha = ta; ctx.fillStyle = '#fff'; } ctx.fillText(p.Text, tx, ty); ctx.globalAlpha = 1; }
  }
}
