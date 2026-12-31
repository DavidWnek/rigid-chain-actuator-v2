#!/usr/bin/env node
// Draws a part of the model to a PNG with no graphics card and nothing to
// install: OpenSCAD (the vendored WebAssembly build) writes a coloured OFF
// file, and a small software renderer here shades it.
//
//   node tools/preview.mjs platechain.scad out.png -D 'part="assembly"' [--az 25] [--el 20] [--size 1400]
//   node tools/preview.mjs --off model.off out.png        (draw an OFF file you already have)
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import zlib from 'node:zlib';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const argv = process.argv.slice(2);
const opt = { az: 25, el: 20, size: 1400, off: null };
const rest = [];
for (let i = 0; i < argv.length; i++) {
  if (argv[i] === '--az') opt.az = +argv[++i];
  else if (argv[i] === '--el') opt.el = +argv[++i];
  else if (argv[i] === '--size') opt.size = +argv[++i];
  else if (argv[i] === '--off') opt.off = argv[++i];
  else rest.push(argv[i]);
}
let offFile = opt.off, png;
if (offFile) png = rest[0];
else {
  const scad = rest[0]; png = rest[1];
  offFile = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'pv-')), 'm.off');
  const r = spawnSync(process.execPath, [path.join(HERE, 'scad.mjs'), '--quiet-log', '-o', offFile, '--backend=manifold', ...rest.slice(2), scad], { stdio: 'inherit' });
  if (r.status !== 0 || !fs.existsSync(offFile)) { console.error('OpenSCAD produced nothing to draw'); process.exit(1); }
}

// ---- read the OFF file ------------------------------------------------------
const tok = fs.readFileSync(offFile, 'utf8').split('\n');
let ln = 0;
while (!/^\d/.test(tok[ln].trim())) ln++;
const [nv, nf] = tok[ln++].trim().split(/\s+/).map(Number);
const V = new Float64Array(nv * 3);
for (let i = 0; i < nv; i++) { const p = tok[ln++].trim().split(/\s+/); V[3 * i] = +p[0]; V[3 * i + 1] = +p[1]; V[3 * i + 2] = +p[2]; }
const tris = [];
for (let i = 0; i < nf; i++) {
  const p = tok[ln++].trim().split(/\s+/).map(Number);
  const n = p[0], c = p.length >= n + 4 ? [p[n + 1], p[n + 2], p[n + 3]] : [200, 200, 205];
  for (let k = 2; k < n; k++) tris.push([p[1], p[k], p[k + 1], c]);
}

// ---- camera: orthographic, Z up ----------------------------------------------
const az = opt.az * Math.PI / 180, el = opt.el * Math.PI / 180;
// view direction (from the eye into the scene)
const d = [Math.sin(az) * Math.cos(el), Math.cos(az) * Math.cos(el), -Math.sin(el)];
const rx = [Math.cos(az), -Math.sin(az), 0];
const up = [rx[1] * d[2] - rx[2] * d[1], rx[2] * d[0] - rx[0] * d[2], rx[0] * d[1] - rx[1] * d[0]];
const P = new Float64Array(nv * 3);
let lo = [1e18, 1e18], hi = [-1e18, -1e18];
for (let i = 0; i < nv; i++) {
  const x = V[3 * i], y = V[3 * i + 1], z = V[3 * i + 2];
  const u = x * rx[0] + y * rx[1], v = -(x * up[0] + y * up[1] + z * up[2]), dep = x * d[0] + y * d[1] + z * d[2];
  P[3 * i] = u; P[3 * i + 1] = -v; P[3 * i + 2] = dep;
  lo[0] = Math.min(lo[0], u); hi[0] = Math.max(hi[0], u); lo[1] = Math.min(lo[1], -v); hi[1] = Math.max(hi[1], -v);
}
const SS = 2, pad = 0.04;
const span = Math.max(hi[0] - lo[0], hi[1] - lo[1]) || 1;
const scale = opt.size * SS * (1 - 2 * pad) / span;
const Wp = Math.ceil((hi[0] - lo[0]) * scale + opt.size * SS * 2 * pad), Hp = Math.ceil((hi[1] - lo[1]) * scale + opt.size * SS * 2 * pad);
const ox = opt.size * SS * pad - lo[0] * scale, oy = opt.size * SS * pad + hi[1] * scale;
const zb = new Float32Array(Wp * Hp).fill(Infinity);
const img = new Uint8Array(Wp * Hp * 3).fill(255);
const L = (() => { const l = [-0.35, -0.55, 0.75]; const n = Math.hypot(...l); return l.map((q) => q / n); })();
for (const [a, b, c, col] of tris) {
  const ax = V[3 * a], ay = V[3 * a + 1], azz = V[3 * a + 2];
  const e1 = [V[3 * b] - ax, V[3 * b + 1] - ay, V[3 * b + 2] - azz], e2 = [V[3 * c] - ax, V[3 * c + 1] - ay, V[3 * c + 2] - azz];
  let n = [e1[1] * e2[2] - e1[2] * e2[1], e1[2] * e2[0] - e1[0] * e2[2], e1[0] * e2[1] - e1[1] * e2[0]];
  const nl = Math.hypot(...n); if (nl === 0) continue; n = n.map((q) => q / nl);
  if (n[0] * d[0] + n[1] * d[1] + n[2] * d[2] > 0) n = n.map((q) => -q);
  const sh = 0.42 + 0.58 * Math.max(0, n[0] * L[0] + n[1] * L[1] + n[2] * L[2]);
  const x0 = P[3 * a] * scale + ox, y0 = oy - P[3 * a + 1] * scale, z0 = P[3 * a + 2];
  const x1 = P[3 * b] * scale + ox, y1 = oy - P[3 * b + 1] * scale, z1 = P[3 * b + 2];
  const x2 = P[3 * c] * scale + ox, y2 = oy - P[3 * c + 1] * scale, z2 = P[3 * c + 2];
  const den = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2); if (Math.abs(den) < 1e-9) continue;
  const xa = Math.max(0, Math.floor(Math.min(x0, x1, x2))), xb = Math.min(Wp - 1, Math.ceil(Math.max(x0, x1, x2)));
  const ya = Math.max(0, Math.floor(Math.min(y0, y1, y2))), yb = Math.min(Hp - 1, Math.ceil(Math.max(y0, y1, y2)));
  for (let y = ya; y <= yb; y++) for (let x = xa; x <= xb; x++) {
    const px = x + 0.5, py = y + 0.5;
    const w0 = ((y1 - y2) * (px - x2) + (x2 - x1) * (py - y2)) / den, w1 = ((y2 - y0) * (px - x2) + (x0 - x2) * (py - y2)) / den, w2 = 1 - w0 - w1;
    if (w0 < -1e-6 || w1 < -1e-6 || w2 < -1e-6) continue;
    const z = w0 * z0 + w1 * z1 + w2 * z2, k = y * Wp + x;
    if (z < zb[k]) { zb[k] = z; img[3 * k] = col[0] * sh; img[3 * k + 1] = col[1] * sh; img[3 * k + 2] = col[2] * sh; }
  }
}
// darken depth steps so that edges read, then shrink
const W = Math.floor(Wp / SS), H = Math.floor(Hp / SS), out = Buffer.alloc((W * 3 + 1) * H);
const edge = (k, k2) => (zb[k] === Infinity) !== (zb[k2] === Infinity) || Math.abs(zb[k] - zb[k2]) > span * 0.004;
for (let y = 0; y < H; y++) {
  out[y * (W * 3 + 1)] = 0;
  for (let x = 0; x < W; x++) {
    let r = 0, g = 0, b = 0;
    for (let j = 0; j < SS; j++) for (let i = 0; i < SS; i++) {
      const X = x * SS + i, Y = y * SS + j, k = Y * Wp + X;
      const e = (X + 1 < Wp && edge(k, k + 1)) || (Y + 1 < Hp && edge(k, k + Wp)) ? 0.45 : 1;
      r += img[3 * k] * e; g += img[3 * k + 1] * e; b += img[3 * k + 2] * e;
    }
    const o = y * (W * 3 + 1) + 1 + 3 * x; out[o] = r / (SS * SS); out[o + 1] = g / (SS * SS); out[o + 2] = b / (SS * SS);
  }
}
const crcT = new Uint32Array(256).map((_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
const crc = (buf) => { let c = 0xffffffff; for (const b of buf) c = crcT[(c ^ b) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
const chunk = (type, data) => { const len = Buffer.alloc(4); len.writeUInt32BE(data.length); const td = Buffer.concat([Buffer.from(type), data]); const cr = Buffer.alloc(4); cr.writeUInt32BE(crc(td)); return Buffer.concat([len, td, cr]); };
const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(W, 0); ihdr.writeUInt32BE(H, 4); ihdr[8] = 8; ihdr[9] = 2;
fs.writeFileSync(png, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(out)), chunk('IEND', Buffer.alloc(0))]));
console.log(`${png}: ${W} x ${H}`);
