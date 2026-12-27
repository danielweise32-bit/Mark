// WebGL stand-in for Roblox's renderer. Approximates: SmoothPlastic lit by OutdoorAmbient + sun,
// Neon glow, transparency sorting, Highlight outlines and SurfaceGuis. It is a layout and colour
// check, not a copy of the engine: Studio's own lighting has the last word.
import * as THREE from 'three';
import { GuiTree, Painter } from './gui.js';

const VERT = `
in vec4 iColor; in float iNeon;
out vec4 vColor; out float vNeon; out vec3 vN; out float vDist;
void main(){
  vColor=iColor; vNeon=iNeon;
  mat3 m=mat3(instanceMatrix);
  vec3 s=vec3(dot(m[0],m[0]),dot(m[1],m[1]),dot(m[2],m[2]));
  vN=normalize(m*(normal/s));
  vec4 v=viewMatrix*(instanceMatrix*vec4(position,1.0));
  vDist=length(v.xyz);
  gl_Position=projectionMatrix*v;
}`;
const FRAG = `
precision highp float;
in vec4 vColor; in float vNeon; in vec3 vN; in float vDist;
uniform vec3 uAmb; uniform vec3 uSun; uniform vec3 uSunDir; uniform vec3 uFog; uniform vec2 uFogR;
layout(location=0) out vec4 oC; layout(location=1) out vec4 oG;
void main(){
  vec3 n=normalize(vN); if(!gl_FrontFacing) n=-n;
  vec3 lit=vColor.rgb*(uAmb+uSun*max(0.0,dot(n,uSunDir)));
  vec3 c=mix(lit,vColor.rgb,vNeon);
  float f=clamp((vDist-uFogR.x)/max(1.0,uFogR.y-uFogR.x),0.0,1.0);
  c=mix(c,uFog,f);
  oC=vec4(c,vColor.a); oG=vec4(vNeon>0.5?vColor.rgb*(1.0-f):vec3(0.0),vColor.a);
}`;
const FLAT_FRAG = `precision highp float; in vec4 vColor; in float vNeon; in vec3 vN; in float vDist; layout(location=0) out vec4 oC; void main(){ oC=vec4(1.0); }`;

function wedgeGeo() { // vertical face at +Z, slope rising from -Z to +Z
  const v = [[-.5,-.5,-.5],[.5,-.5,-.5],[.5,-.5,.5],[-.5,-.5,.5],[-.5,.5,.5],[.5,.5,.5]];
  const q = (a, b, c, d) => [a, b, c, a, c, d];
  const idx = [...q(0, 1, 2, 3), ...q(3, 2, 5, 4), ...q(0, 4, 5, 1), 0, 3, 4, 1, 5, 2];
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(idx.flatMap((i) => v[i]), 3));
  g.computeVertexNormals(); return g;
}
const GEO = {
  B: () => new THREE.BoxGeometry(1, 1, 1), W: wedgeGeo, K: wedgeGeo,
  S: () => new THREE.SphereGeometry(0.5, 20, 14), C: () => new THREE.CylinderGeometry(0.5, 0.5, 1, 28).rotateZ(Math.PI / 2),
};
class Pool {
  constructor(shape, mat, scene) { this.geo = GEO[shape](); this.mat = mat; this.scene = scene; this.cap = 0; this.n = 0; this.owners = []; this.grow(256); }
  grow(cap) {
    const old = this.mesh;
    const g = this.geo.clone(), m = new THREE.InstancedMesh(g, this.mat, cap);
    const col = new THREE.InstancedBufferAttribute(new Float32Array(cap * 4), 4), neon = new THREE.InstancedBufferAttribute(new Float32Array(cap), 1);
    if (old) { m.instanceMatrix.array.set(old.instanceMatrix.array); col.array.set(this.col.array); neon.array.set(this.neon.array); this.scene.remove(old); old.geometry.dispose(); old.dispose(); }
    g.setAttribute('iColor', col); g.setAttribute('iNeon', neon);
    m.frustumCulled = false; m.count = this.n; this.mesh = m; this.col = col; this.neon = neon; this.cap = cap; this.scene.add(m);
    if (this.order !== undefined) m.renderOrder = this.order;
  }
  put(i, part) { this.mesh.instanceMatrix.array.set(part.m, i * 16); const c = this.col.array; c[i * 4] = part.c[0]; c[i * 4 + 1] = part.c[1]; c[i * 4 + 2] = part.c[2]; c[i * 4 + 3] = part.a; this.neon.array[i] = part.neon ? 1 : 0; this.dirty = true; }
  add(part) { if (this.n >= this.cap) this.grow(this.cap * 2); const i = this.n++; this.owners[i] = part; part.slot = i; part.pool = this; this.put(i, part); }
  del(part) { const i = part.slot, l = --this.n, last = this.owners[l]; this.owners.length = l; if (last !== part) { this.owners[i] = last; last.slot = i; this.put(i, last); } part.pool = null; this.dirty = true; }
  sync() { this.mesh.count = this.n; if (this.dirty) { this.mesh.instanceMatrix.needsUpdate = true; this.col.needsUpdate = true; this.neon.needsUpdate = true; this.dirty = false; } }
}
const FSQ = `out vec2 uv0; void main(){ uv0=uv; gl_Position=vec4(position.xy,0.0,1.0); }`;
const fsMat = (frag, uniforms) => new THREE.ShaderMaterial({ glslVersion: THREE.GLSL3, vertexShader: FSQ, fragmentShader: 'precision highp float; in vec2 uv0; out vec4 o;' + frag, uniforms, depthTest: false, depthWrite: false });

export class RobloxRenderer {
  constructor(canvas3d, canvas2d) {
    this.c3 = canvas3d; this.c2 = canvas2d; this.ctx = canvas2d.getContext('2d');
    const gl = (this.gl = new THREE.WebGLRenderer({ canvas: canvas3d, antialias: false, preserveDrawingBuffer: true, powerPreference: 'high-performance' }));
    gl.autoClear = false; THREE.ColorManagement.enabled = false; gl.outputColorSpace = THREE.LinearSRGBColorSpace;
    this.scene = new THREE.Scene(); this.tscene = new THREE.Scene(); this.hscene = new THREE.Scene();
    this.scene.matrixWorldAutoUpdate = true;
    this.cam = new THREE.PerspectiveCamera(70, 1, 0.3, 9000); this.cam.matrixAutoUpdate = false;
    this.u = { uAmb: { value: new THREE.Vector3(.5, .5, .5) }, uSun: { value: new THREE.Vector3(.5, .5, .5) }, uSunDir: { value: new THREE.Vector3(0, 1, 0) }, uFog: { value: new THREE.Vector3() }, uFogR: { value: new THREE.Vector2(1e5, 1e6) } };
    const mk = (o) => new THREE.ShaderMaterial({ glslVersion: THREE.GLSL3, vertexShader: VERT, fragmentShader: FRAG, uniforms: this.u, side: THREE.DoubleSide, ...o });
    this.opaque = {}; this.trans = {}; this.hl = {};
    const om = mk({}), tm = mk({ transparent: true, depthWrite: false, blending: THREE.NormalBlending }), hm = mk({ fragmentShader: FLAT_FRAG, polygonOffset: true, polygonOffsetFactor: -1, polygonOffsetUnits: -2 });
    this.om = om; this.dm = mk({ fragmentShader: FLAT_FRAG, colorWrite: false });
    let k = 0;
    for (const s of Object.keys(GEO)) { this.opaque[s] = new Pool(s, om, this.scene); this.hl[s] = new Pool(s, hm, this.hscene); }
    this.tmat = tm; this.tpools = [];
    this.parts = new Map(); this.transparent = new Set(); this.hlParts = new Set();
    this.fx = new Map(); this.surf = new Map(); this.views = new Map(); this.viewOf = new Map(); this.signs = new Map();
    this.gui = new GuiTree(); this.painter = new Painter(this.gui);
    this.quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2)); this.quad.frustumCulled = false; this.qs = new THREE.Scene(); this.qs.add(this.quad); this.qc = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
    this.blur = fsMat(`uniform sampler2D t; uniform vec2 d; void main(){ vec4 s=vec4(0); float w=0.0; for(int i=-6;i<=6;i++){ float g=exp(-float(i*i)/14.0); s+=g*texture(t,uv0+d*float(i)); w+=g;} o=s/w; }`, { t: { value: null }, d: { value: new THREE.Vector2() } });
    this.copy = fsMat(`uniform sampler2D t; void main(){ o=texture(t,uv0);} `, { t: { value: null } });
    this.comp = fsMat(`uniform sampler2D t,g1,g2,h; uniform vec2 px; uniform float glow,sat,con,bri; uniform vec3 tint,oc; uniform float hlOn;
      void main(){ vec3 c=texture(t,uv0).rgb; c+=(texture(g1,uv0).rgb*0.55+texture(g2,uv0).rgb*0.45)*glow;
        if(hlOn>0.5){ float m=texture(h,uv0).r, e=0.0; for(int i=0;i<8;i++){ float a=float(i)*0.7853982; e=max(e,abs(texture(h,uv0+vec2(cos(a),sin(a))*px*1.3).r-m)); } if(m<0.5) c=mix(c,oc,e); }
        float l=dot(c,vec3(.299,.587,.114)); c=mix(vec3(l),c,1.0+sat); c=(c-0.5)*(1.0+con)+0.5+bri; c*=tint; o=vec4(c,1.0);} `,
      { t: { value: null }, g1: { value: null }, g2: { value: null }, h: { value: null }, px: { value: new THREE.Vector2() }, glow: { value: 0.35 }, sat: { value: 0 }, con: { value: 0 }, bri: { value: 0 }, tint: { value: new THREE.Vector3(1, 1, 1) }, oc: { value: new THREE.Vector3() }, hlOn: { value: 0 } });
    this.surfDirty = true;
  }
  resize(w, h, dpr = 1) {
    this.w = w; this.h = h; this.dpr = dpr;
    this.gl.setPixelRatio(1); this.gl.setSize(Math.round(w * dpr), Math.round(h * dpr), false);
    this.c2.width = Math.round(w * dpr); this.c2.height = Math.round(h * dpr);
    for (const c of [this.c3, this.c2]) { c.style.width = w + 'px'; c.style.height = h + 'px'; }
    const W = Math.round(w * dpr), H = Math.round(h * dpr);
    for (const k of ['rt', 'ga', 'gb', 'gc', 'gd', 'hr']) this[k]?.dispose();
    this.rt = new THREE.WebGLRenderTarget(W, H, { count: 2, samples: 4, type: THREE.HalfFloatType });
    const o = { type: THREE.HalfFloatType, depthBuffer: false };
    this.ga = new THREE.WebGLRenderTarget(W >> 1, H >> 1, o); this.gb = new THREE.WebGLRenderTarget(W >> 1, H >> 1, o);
    this.gc = new THREE.WebGLRenderTarget(W >> 2, H >> 2, o); this.gd = new THREE.WebGLRenderTarget(W >> 2, H >> 2, o);
    this.hr = new THREE.WebGLRenderTarget(W, H, { samples: 4 });
  }
  matrix(c, s) { // c: x y z r00..r22 row-major -> column-major scaled
    return [c[3] * s[0], c[6] * s[0], c[9] * s[0], 0, c[4] * s[1], c[7] * s[1], c[10] * s[1], 0, c[5] * s[2], c[8] * s[2], c[11] * s[2], 0, c[0], c[1], c[2], 1];
  }
  place(p) {
    const want = p.a >= 0.999 ? this.opaque[p.shape] : null;
    if (p.pool && p.pool !== want) p.pool.del(p);
    if (want) { if (p.pool) want.put(p.slot, p); else want.add(p); this.transparent.delete(p); } else if (p.a > 0.004) this.transparent.add(p); else this.transparent.delete(p);
  }
  apply(text) {
    if (!text) return;
    for (const line of text.split('\n')) {
      const f = line.split('\t');
      switch (f[0]) {
        case 'P': {
          const id = +f[1]; let p = this.parts.get(id); if (!p) this.parts.set(id, (p = { id }));
          if (p.pool && p.shape !== f[2]) p.pool.del(p);
          p.shape = f[2]; p.neon = f[3] === 'N'; p.a = 1 - +f[4]; p.c = [+f[5], +f[6], +f[7]]; p.s = [+f[8], +f[9], +f[10]];
          p.cf = f.slice(11, 23).map(Number); p.m = this.matrix(p.cf, p.s); p.model = +f[23]; this.place(p); if (this.surfByPart?.has(id)) this.surfDirty = true; break;
        }
        case 'V': { // a part shown inside a ViewportFrame
          const id = +f[1], v = this.view(+f[23]), cf = f.slice(11, 23).map(Number);
          v.parts.set(id, { shape: f[2], neon: f[3] === 'N', a: 1 - +f[4], c: [+f[5], +f[6], +f[7]], m: this.matrix(cf, [+f[8], +f[9], +f[10]]) }); this.viewOf.set(id, v); v.dirty = true; break;
        }
        case 'W': { const v = this.view(+f[1]); v.fov = +f[2]; v.cam = f.slice(3).map(Number); v.dirty = true; break; }
        case 'M': { const p = this.parts.get(+f[1]); if (!p) break; p.cf = f.slice(2, 14).map(Number); p.m = this.matrix(p.cf, p.s); if (p.pool) p.pool.put(p.slot, p); break; }
        case 'D': {
          const id = +f[1], p = this.parts.get(id);
          if (p) { p.pool?.del(p); this.transparent.delete(p); this.parts.delete(id); }
          this.gui.remove(id); this.fx.delete(id); this.views.delete(id);
          const v = this.viewOf.get(id); if (v) { v.parts.delete(id); v.dirty = true; this.viewOf.delete(id); }
          const s = this.surf.get(id); if (s) { this.tscene.remove(s.mesh); s.tex.dispose(); this.surf.delete(id); } break;
        }
        case 'G': {
          const id = +f[1], props = {}; for (let i = 4; i < f.length; i++) { const e = f[i].indexOf('='); props[f[i].slice(0, e)] = f[i].slice(e + 1).replaceAll('\u0001', '\n'); }
          if (f[2] === 'Highlight' || f[2].endsWith('Effect') || f[2] === 'PointLight') this.fx.set(id, { cls: f[2], parent: +f[3], p: props });
          else { this.gui.set(id, f[2], +f[3], props); if (f[2] === 'SurfaceGui') this.gui.nodes.get(id).dirty = true; } break;
        }
        case 'L': {
          const v = (s) => s.split(',').map(Number), oa = v(f[1]), am = v(f[2]), b = +f[3], t = +f[4];
          this.u.uAmb.value.set(Math.max(oa[0], am[0]), Math.max(oa[1], am[1]), Math.max(oa[2], am[2]));
          const k = 0.3 * b; this.u.uSun.value.set(k, k, k * 0.96);
          const an = (2 * Math.PI * t) / 24, la = (+f[5] * Math.PI) / 180;
          this.u.uSunDir.value.set(Math.sin(an), -Math.cos(an) * Math.cos(la), Math.sin(la)).normalize();
          this.u.uFog.value.set(...v(f[6])); this.u.uFogR.value.set(+f[7], +f[8]); break;
        }
        case 'K': { this.fov = +f[1]; this.camcf = f.slice(2).map(Number); break; }
      }
    }
  }
  view(id) { let v = this.views.get(id); if (!v) this.views.set(id, (v = { id, parts: new Map(), fov: 70, dirty: true })); return v; }
  paintViews() {
    for (const v of this.views.values()) {
      const n = this.gui.nodes.get(v.id); if (!n || !v.cam || !v.dirty && v.dpr === this.dpr) continue;
      const s = n.p.Size.split(',').map(Number), w = Math.round(s[1] * this.dpr), h = Math.round(s[3] * this.dpr); if (w < 2 || h < 2) continue;
      const scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(v.fov, w / h, 0.1, 500), vec = (t) => new THREE.Vector3(...t.split(',').map(Number));
      const u = { uAmb: { value: vec(n.p.Ambient) }, uSun: { value: vec(n.p.LightColor) }, uSunDir: { value: vec(n.p.LightDirection).negate().normalize() }, uFog: { value: new THREE.Vector3() }, uFogR: { value: new THREE.Vector2(1e5, 1e6) } };
      const mat = new THREE.ShaderMaterial({ glslVersion: THREE.GLSL3, vertexShader: VERT, fragmentShader: FRAG.replace('layout(location=1) out vec4 oG;', '').replace(/oG=[^;]+;/, '').replace('layout(location=0) ', ''), uniforms: u, side: THREE.DoubleSide });
      const pools = {}; for (const p of v.parts.values()) if (p.a > 0.5) (pools[p.shape] ??= new Pool(p.shape, mat, scene)).add(p);
      for (const k in pools) pools[k].sync();
      cam.matrixAutoUpdate = false; cam.matrix.fromArray(this.matrix(v.cam, [1, 1, 1])); cam.matrixWorldNeedsUpdate = true; cam.updateMatrixWorld(true);
      const rt = new THREE.WebGLRenderTarget(w, h, { samples: 4 }), px = new Uint8Array(w * h * 4);
      this.gl.setRenderTarget(rt); this.gl.setClearColor(0, 0); this.gl.clear(); this.gl.render(scene, cam); this.gl.readRenderTargetPixels(rt, 0, 0, w, h, px); this.gl.setRenderTarget(null);
      const c = document.createElement('canvas'); c.width = w; c.height = h; const x = c.getContext('2d'), im = x.createImageData(w, h);
      for (let y = 0; y < h; y++) im.data.set(px.subarray((h - 1 - y) * w * 4, (h - y) * w * 4), y * w * 4);
      x.putImageData(im, 0, 0); n.image = c; v.dirty = false; v.dpr = this.dpr;
      for (const k in pools) pools[k].mesh.dispose(); rt.dispose(); mat.dispose();
    }
  }
  // Signs: painted at a fixed resolution and stood up facing the camera.
  paintSigns() {
    const cam = this.camcf, k = 44, f = this.h / 2 / Math.tan((this.fov * Math.PI) / 360), seen = new Set();
    for (const n of this.gui.nodes.values()) {
      if (n.cls !== 'BillboardGui') continue;
      const part = this.parts.get(n.p.Adornee ? +n.p.Adornee : n.parent); if (!part) continue;
      let s = this.signs.get(n.id); const sz = n.p.Size.split(',').map(Number), q = part.cf, d = Math.hypot(q[0] - cam[0], q[1] - cam[1], q[2] - cam[2]);
      const max = +n.p.MaxDistance; seen.add(n.id);
      if (!s) {
        const c = document.createElement('canvas'); c.width = Math.min(2048, sz[0] * k); c.height = Math.min(1024, sz[2] * k);
        const tex = new THREE.CanvasTexture(c); tex.anisotropy = 4;
        const mat = new THREE.ShaderMaterial({ glslVersion: THREE.GLSL3, transparent: true, depthWrite: false, side: THREE.DoubleSide, uniforms: { t: { value: tex } }, vertexShader: 'out vec2 u; void main(){u=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.0);}', fragmentShader: 'precision highp float; in vec2 u; uniform sampler2D t; layout(location=0) out vec4 oC; layout(location=1) out vec4 oG; void main(){ vec4 c=texture(t,u); if(c.a<0.004) discard; oC=c; oG=vec4(0,0,0,c.a);}' });
        const mesh = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), mat); mesh.matrixAutoUpdate = false; mesh.frustumCulled = false; this.tscene.add(mesh); s = { mesh, tex, ctx: c.getContext('2d'), c, id: n.id }; this.signs.set(n.id, s);
      }
      s.cf = q; s.mesh.visible = n.p.Enabled !== '0' && (!isFinite(max) || max <= 0 || d < max); if (!s.mesh.visible) continue;
      const texts = this.gui.children(n.id), key = texts.map((t) => t.p.Text + t.p.TextColor3 + t.p.Visible).join('|'), px = f / d;
      const strokes = texts.flatMap((t) => this.gui.children(t.id)).map((t) => +(t.p.Thickness ?? 0)), look = key + strokes.map((t) => (t / px).toFixed(2)).join();
      if (s.key !== look) {
        s.key = look; const K = s.c.width / sz[0]; s.ctx.setTransform(1, 0, 0, 1, 0, 0); s.ctx.clearRect(0, 0, s.c.width, s.c.height);
        this.painter.strokeScale = K / px; this.painter.paintRoot(s.ctx, n, s.c.width, s.c.height); this.painter.strokeScale = 1; s.tex.needsUpdate = true;
      }
      s.mesh.matrix.fromArray(this.matrix([q[0], q[1], q[2], ...cam.slice(3)], [sz[0], sz[2], 1])); s.mesh.matrixWorldNeedsUpdate = true;
    }
    for (const [id, s] of this.signs) if (!seen.has(id)) { this.tscene.remove(s.mesh); s.tex.dispose(); s.mesh.material.dispose(); this.signs.delete(id); }
  }
  paintSurfaces() {
    const roots = [...this.gui.nodes.values()].filter((n) => n.cls === 'SurfaceGui');
    for (const n of roots) {
      const pid = n.p.Adornee ? +n.p.Adornee : n.parent, part = this.parts.get(pid); if (!part) continue;
      let s = this.surf.get(n.id); const cs = n.p.CanvasSize.split(',').map(Number);
      if (!s) {
        const c = document.createElement('canvas'), k = Math.min(1, 1024 / Math.max(...cs)); c.width = Math.max(1, cs[0] * k); c.height = Math.max(1, cs[1] * k);
        const tex = new THREE.CanvasTexture(c); tex.colorSpace = THREE.NoColorSpace; tex.anisotropy = 8;
        const mat = new THREE.ShaderMaterial({ glslVersion: THREE.GLSL3, transparent: true, depthWrite: false, side: THREE.FrontSide, uniforms: { t: { value: tex } }, vertexShader: 'out vec2 u; void main(){u=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.0);}', fragmentShader: 'precision highp float; in vec2 u; uniform sampler2D t; layout(location=0) out vec4 oC; layout(location=1) out vec4 oG; void main(){ vec4 c=texture(t,u); if(c.a<0.004) discard; oC=c; oG=vec4(0,0,0,c.a);}' });
        const mesh = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), mat); mesh.matrixAutoUpdate = false; mesh.frustumCulled = false;
        s = { mesh, tex, c, k, ctx: c.getContext('2d') }; this.surf.set(n.id, s); this.tscene.add(mesh); n.dirty = true;
      }
      if (n.dirty) { s.ctx.setTransform(s.k, 0, 0, s.k, 0, 0); s.ctx.clearRect(0, 0, cs[0], cs[1]); this.painter.paintRoot(s.ctx, n, cs[0], cs[1]); s.tex.needsUpdate = true; n.dirty = false; }
      const [sx, sy, sz] = part.s, e = 0.02, F = { Front: [sx, sy, sz, 0, Math.PI], Back: [sx, sy, sz, 0, 0], Left: [sz, sy, sx, 0, -Math.PI / 2], Right: [sz, sy, sx, 0, Math.PI / 2], Top: [sx, sz, sy, -Math.PI / 2, 0], Bottom: [sx, sz, sy, Math.PI / 2, 0] }[n.p.Face];
      const r = new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(F[3], F[4], 0, 'YXZ')).multiply(new THREE.Matrix4().makeTranslation(0, 0, F[2] / 2 + e)).multiply(new THREE.Matrix4().makeScale(F[0], F[1], 1));
      s.mesh.matrix.copy(new THREE.Matrix4().fromArray(this.matrix(part.cf, [1, 1, 1])).multiply(r)); s.mesh.matrixWorldNeedsUpdate = true;
      s.mesh.visible = n.p.Enabled !== '0'; s.cf = part.cf;
    }
  }
  render() {
    const gl = this.gl, c = this.camcf; if (!c) return;
    this.cam.fov = this.fov; this.cam.aspect = this.w / this.h; this.cam.updateProjectionMatrix();
    this.cam.matrix.fromArray(this.matrix(c, [1, 1, 1])); this.cam.matrixWorldNeedsUpdate = true; this.cam.updateMatrixWorld(true);
    this.paintSurfaces(); this.paintSigns(); this.paintViews();
    // transparent parts and SurfaceGui sheets, back to front; each run of equal shapes is one draw
    const cx = c[0], cy = c[1], cz = c[2], list = [...this.transparent], dist = (o) => { o.d = (o.cf[0] - cx) ** 2 + (o.cf[1] - cy) ** 2 + (o.cf[2] - cz) ** 2; };
    for (const s of this.surf.values()) if (s.mesh.visible) list.push(s);
    for (const s of this.signs.values()) if (s.mesh.visible) list.push(s);
    list.forEach(dist); list.sort((a, b) => b.d - a.d);
    for (const t of this.tpools) { t.n = 0; t.used = false; }
    let order = 0, cur = null;
    for (const p of list) {
      if (p.mesh) { p.mesh.renderOrder = order++; cur = null; continue; }
      if (!cur || cur.shape !== p.shape) {
        cur = this.tpools.find((t) => !t.used && t.shape === p.shape);
        if (!cur) { cur = new Pool(p.shape, this.tmat, this.tscene); cur.shape = p.shape; this.tpools.push(cur); }
        cur.used = true; cur.order = order++; cur.mesh.renderOrder = cur.order;
      }
      if (cur.n >= cur.cap) cur.grow(cur.cap * 2); cur.put(cur.n++, p);
    }
    this.tpools.forEach((t) => t.sync());
    for (const s in this.opaque) this.opaque[s].sync();
    // highlights
    let hl = null; const ads = new Set(); for (const f of this.fx.values()) if (f.cls === 'Highlight' && f.p.Enabled !== '0' && f.p.Adornee) { hl = f; ads.add(+f.p.Adornee); }
    for (const s in this.hl) this.hl[s].n = 0;
    if (hl) { for (const p of this.parts.values()) if (ads.has(p.model) && p.a > 0.004) { const q = this.hl[p.shape]; if (q.n >= q.cap) q.grow(q.cap * 2); q.put(q.n++, p); } }
    for (const s in this.hl) this.hl[s].sync();

    gl.setRenderTarget(this.rt); gl.setClearColor(0x2483e4, 1); gl.clear();
    gl.render(this.scene, this.cam); gl.render(this.tscene, this.cam);
    if (hl) { // outline only what is not hidden behind other parts
      gl.setRenderTarget(this.hr); gl.setClearColor(0, 1); gl.clear();
      for (const q in this.opaque) if (this.opaque[q].mesh) this.opaque[q].mesh.material = this.dm;
      gl.render(this.scene, this.cam);
      for (const q in this.opaque) if (this.opaque[q].mesh) this.opaque[q].mesh.material = this.om;
      gl.render(this.hscene, this.cam);
    }
    const pass = (mat, rt) => { this.quad.material = mat; gl.setRenderTarget(rt); gl.render(this.qs, this.qc); };
    const B = this.blur.uniforms; const bl = (src, a, b, r) => { this.copy.uniforms.t.value = src; pass(this.copy, a); for (let i = 0; i < 2; i++) { B.t.value = a.texture; B.d.value.set(r / a.width, 0); pass(this.blur, b); B.t.value = b.texture; B.d.value.set(0, r / a.height); pass(this.blur, a); } };
    bl(this.rt.textures[1], this.ga, this.gb, 0.7 * this.dpr); bl(this.ga.texture, this.gc, this.gd, 1.2 * this.dpr);
    const U = this.comp.uniforms; U.t.value = this.rt.textures[0]; U.g1.value = this.ga.texture; U.g2.value = this.gc.texture; U.h.value = this.hr.texture; U.px.value.set(this.dpr / this.rt.width, this.dpr / this.rt.height); U.hlOn.value = hl ? 1 : 0;
    if (hl) U.oc.value.set(...(hl.p.OutlineColor ?? '1,1,1').split(',').map(Number));
    U.sat.value = 0; U.con.value = 0; U.bri.value = 0; U.tint.value.set(1, 1, 1); let glow = 0.35;
    for (const f of this.fx.values()) {
      if (f.p.Enabled === '0') continue;
      if (f.cls === 'ColorCorrectionEffect') { U.sat.value += +(f.p.Saturation ?? 0); U.con.value += +(f.p.Contrast ?? 0); U.bri.value += +(f.p.Brightness ?? 0); if (f.p.TintColor) { const t = f.p.TintColor.split(',').map(Number); U.tint.value.multiply(new THREE.Vector3(...t)); } }
      if (f.cls === 'BloomEffect') glow += 0.5 * +(f.p.Intensity ?? 1);
    }
    U.glow.value = glow; pass(this.comp, null);
    // 2D
    const x = this.ctx; x.setTransform(this.dpr, 0, 0, this.dpr, 0, 0); x.clearRect(0, 0, this.w, this.h);
    const screens = [...this.gui.nodes.values()].filter((n) => n.cls === 'ScreenGui' && n.p.Enabled !== '0').sort((a, b) => (+a.p.DisplayOrder - +b.p.DisplayOrder) || a.id - b.id);
    const [l, t, r, b] = this.safe ?? [0, 0, 0, 0];
    for (const s of screens) { if (s.p.ScreenInsets === 'None' || !this.safe) this.painter.paintRoot(x, s, this.w, this.h); else { x.save(); x.translate(l, t); this.painter.paintRoot(x, s, this.w - l - r, this.h - t - b); x.restore(); } }
  }
}
