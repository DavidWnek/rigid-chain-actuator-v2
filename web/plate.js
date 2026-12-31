// Plate zip chain actuator, in the browser.
//
// The model is the same platechain.scad that OpenSCAD opens on a desktop.  This
// page reads its Customizer comments to build the controls, runs OpenSCAD
// (WebAssembly) in workers to make one coloured mesh per part, and then moves
// the copies itself so the column can be driven up and down without
// re-rendering.

import { Viewer, M } from './viewer.js';
import { cleanDxf } from './dxf.js';

const $ = (sel) => document.querySelector(sel);
const here = (path) => new URL(path, import.meta.url);
const ROOT = new URL('../', import.meta.url);

// ---- reading the model's parameters -----------------------------------------

function parseValue(text) {
  const t = text.trim();
  if (t === 'true' || t === 'false') return t === 'true';
  if (/^".*"$/.test(t)) return t.slice(1, -1);
  return Number(t);
}

// Customizer syntax:  /* [Group] */   // description   name = value; // [min:step:max] or [a, b, c]
function parseParams(src) {
  const groups = [];
  let group = null, desc = '';
  for (const raw of src.split('\n')) {
    const line = raw.trim();
    let m = line.match(/^\/\*\s*\[(.+?)\]\s*\*\/$/);
    if (m) {
      if (m[1] === 'Hidden') break;
      group = { name: m[1], params: [] };
      groups.push(group);
      desc = '';
      continue;
    }
    if (!group) continue;
    if (line.startsWith('//')) { desc = line.replace(/^\/\/\s*/, ''); continue; }
    m = line.match(/^([A-Za-z_]\w*)\s*=\s*(.+?);\s*(?:\/\/\s*\[(.*)\]\s*)?$/);
    if (m) {
      const p = { name: m[1], def: parseValue(m[2]), desc, group: group.name };
      if (m[3] !== undefined) {
        if (typeof p.def === 'number') {
          const r = m[3].split(':').map(Number);
          if (r.length === 3) [p.min, p.step, p.max] = r;
          else if (r.length === 2) { [p.min, p.max] = r; p.step = 1; }
        } else {
          p.choices = m[3].split(',').map((s) => s.trim());
        }
      }
      group.params.push(p);
    }
    desc = '';
  }
  return groups;
}

const label = (name) => {
  const s = name.replace(/_/g, ' ').replace(/\bd\b/, 'diameter').replace(/\bt\b/, 'thickness').replace(/\br\b/, 'radius');
  return s.charAt(0).toUpperCase() + s.slice(1);
};
const scadLiteral = (v) => (typeof v === 'string' ? `"${v}"` : String(v));

// ---- running OpenSCAD --------------------------------------------------------

class ScadPool {
  constructor(size, module, files) {
    this.queue = [];
    this.jobs = new Map();
    this.nextId = 1;
    this.idle = [];
    for (let i = 0; i < size; i++) {
      const w = new Worker(here('./scad-worker.js'), { type: 'module' });
      w.postMessage({ type: 'init', module, files });
      w.onmessage = (ev) => {
        const job = this.jobs.get(ev.data.id);
        this.jobs.delete(ev.data.id);
        this.idle.push(w);
        this._pump();
        if (job) job.resolve(ev.data);
      };
      w.onerror = (ev) => console.error('OpenSCAD worker failed', ev.message);
      this.idle.push(w);
    }
  }
  // tag lets a newer request throw away queued work that nobody is waiting for any more
  run(args, out, tag) {
    return new Promise((resolve, reject) => {
      this.queue.push({ id: this.nextId++, args, out, tag, resolve, reject });
      this._pump();
    });
  }
  drop(keep) {
    this.queue = this.queue.filter((j) => {
      if (j.tag === undefined || keep(j.tag)) return true;
      j.reject(new Error('superseded'));
      return false;
    });
  }
  _pump() {
    while (this.idle.length && this.queue.length) {
      const job = this.queue.shift(), w = this.idle.pop();
      this.jobs.set(job.id, job);
      w.postMessage({ type: 'run', id: job.id, args: job.args, out: job.out });
    }
  }
}

// ---- how the chain moves (mirrors lib/pc_path.scad and lib/pc_parts.scad) ----

function makeKinematics(dims) {
  const [P, w, links, extMin, extMax, Rp, N, wrapLen, keyRot, gearT, pinionT, motorAng, cax, mx, mz,
    plateX, plateZ0, plateZ1, capH, sideA1, frontY, aRod, topSize, platesN, rodsN,
    cartOn, Lst, Rc, endX, wingN, screwsTotal,
    coverSplit, feetN, capOn, footT, footY, footLen, splitH, strapsN, bars] = dims;

  // rod path of chain A: up the column, a quarter turn of the sprocket, straight out along the
  // floor, and in a cartridge round half a circle and back
  const xTurn = cax - Lst;
  const pathA = (s) => {
    if (s >= 0) return [-w / 2, s];
    if (s >= -wrapLen) return [cax + Rp * Math.cos(s / Rp), Rp * Math.sin(s / Rp)];
    const u = -s - wrapLen;
    if (!cartOn || u <= Lst) return [cax - u, -Rp];
    if (u <= Lst + Math.PI * Rc) {
      const a = -Math.PI / 2 - (u - Lst) / Rc;
      return [xTurn + Rc * Math.cos(a), -Rp + Rc + Rc * Math.sin(a)];
    }
    return [xTurn + (u - Lst - Math.PI * Rc), -Rp + 2 * Rc];
  };
  // the rod one pitch further down the chain
  const prevS = (s) => {
    let lo = s - 1.35 * P, hi = s - 0.98 * P;
    const p0 = pathA(s);
    for (let k = 0; k < 26; k++) {
      const m = (lo + hi) / 2, q = pathA(m);
      if (Math.hypot(q[0] - p0[0], q[1] - p0[1]) > P) lo = m; else hi = m;
    }
    return (lo + hi) / 2;
  };
  const chainS = (s0) => {
    const ss = [s0];
    for (let i = 0; i < links; i++) ss.push(prevS(ss[i]));
    return ss;
  };
  // sprocket A angle: a seat sits under whichever rod is on the arc.  Counting
  // the rods that have gone past keeps the angle continuous for the gears.
  const psi = (ss) => {
    for (let i = 0; i < ss.length; i++) {
      if (ss[i] <= 0 && ss[i] >= -wrapLen) return ((ss[i] / Rp) * 180) / Math.PI + (i * 360) / N;
    }
    return 0;
  };

  return {
    P, w, links, extMin, extMax, Rp, N, cax, mx, mz, plateX, plateZ0, plateZ1, capH, sideA1, frontY, aRod, topSize,
    platesN, rodsN, cartOn: cartOn > 0, wingN, screwsTotal,
    coverSplit: coverSplit > 0, feetN, capOn: capOn > 0, footT, footY, footLen, splitH: splitH > 0, strapsN, bars,
    // how far the machine, or the stored chain, reaches from the middle
    endX: cartOn ? endX : Math.max(plateX, Math.abs(pathA(chainS(extMin)[links])[0]) + P),
    pose(e) {
      const ssA = chainS(e), ssB = chainS(e + P / 2);
      const rodsA = ssA.map(pathA), rodsB = ssB.map(pathA);
      const rotA = psi(ssA);
      const tauA = rotA - keyRot;
      const tauB = 180 + 180 / gearT - tauA;
      const tauP = motorAng + 180 + 180 / pinionT - ((tauA - motorAng) * gearT) / pinionT;
      return { rodsA, rodsB, rotA, rotB: tauB + keyRot, tauP };
    },
  };
}

// a link modelled with its lower rod on the origin, put between two rods
const placeLink = (D, U) => M.mul(M.T(D[0], 0, D[1]), M.RY((Math.atan2(U[0] - D[0], U[1] - D[1]) * 180) / Math.PI));
// turn something that was rendered in place about a shaft (shafts lie along Y)
const spin = (x, z, deg, shiftX = 0) => M.chain(M.T(x + shiftX, 0, z), M.RY(-deg), M.T(-x, 0, -z));
const MIRROR_X = M.S(-1, 1, 1);

const rgb = (hex) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16) / 255);
const COLORS = {
  linkA: rgb('#e8b23a'), linkB: rgb('#3aa0c8'), cap: rgb('#8a63b8'), pinion: rgb('#d9534f'),
  plate: rgb('#d8d4cc'), bar: rgb('#8d99a6'),
};

// OpenSCAD's OFF export keeps the model's colours, one per face.  Split it
// into one mesh per colour, which is what the viewer draws.
function parseOff(bytes) {
  const lines = new TextDecoder().decode(bytes).split('\n');
  let ln = 0;
  while (ln < lines.length && !/^\d/.test(lines[ln].trim())) ln++;
  const [nv, nf] = lines[ln++].trim().split(/\s+/).map(Number);
  const V = new Float32Array(nv * 3);
  const lo = [Infinity, Infinity, Infinity], hi = [-Infinity, -Infinity, -Infinity];
  for (let i = 0; i < nv; i++) {
    const p = lines[ln++].trim().split(/\s+/);
    for (let k = 0; k < 3; k++) {
      const c = +p[k];
      V[3 * i + k] = c;
      if (c < lo[k]) lo[k] = c;
      if (c > hi[k]) hi[k] = c;
    }
  }
  const byColor = new Map();
  for (let i = 0; i < nf; i++) {
    const p = lines[ln++].trim().split(/\s+/).map(Number);
    const n = p[0];
    const key = p.length >= n + 4 ? `${p[n + 1]},${p[n + 2]},${p[n + 3]}` : '';
    let list = byColor.get(key);
    if (!list) byColor.set(key, (list = []));
    for (let k = 2; k < n; k++) list.push(p[1], p[k], p[k + 1]);
  }
  const subs = [];
  for (const [key, idx] of byColor) {
    const data = new Float32Array(idx.length * 6);
    for (let t = 0; t < idx.length; t += 3) {
      const a = idx[t] * 3, b = idx[t + 1] * 3, c = idx[t + 2] * 3;
      const ux = V[b] - V[a], uy = V[b + 1] - V[a + 1], uz = V[b + 2] - V[a + 2];
      const vx = V[c] - V[a], vy = V[c + 1] - V[a + 1], vz = V[c + 2] - V[a + 2];
      let nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
      const l = Math.hypot(nx, ny, nz) || 1;
      nx /= l; ny /= l; nz /= l;
      for (let v = 0; v < 3; v++) {
        const s = idx[t + v] * 3, q = (t + v) * 6;
        data[q] = V[s]; data[q + 1] = V[s + 1]; data[q + 2] = V[s + 2];
        data[q + 3] = nx; data[q + 4] = ny; data[q + 5] = nz;
      }
    }
    subs.push({ color: key ? key.split(',').map((x) => x / 255) : null, mesh: { data, count: idx.length } });
  }
  return { subs, box: [lo, hi] };
}

// ---- the page ----------------------------------------------------------------

const PART_NAMES = ['link0', 'link1', 'link2', 'link3', 'rodA', 'rodA_end', 'rodB', 'rodB_top', 'rodB_end', 'cap',
  'axle', 'axle_hw', 'pinion', 'wall_far', 'wall_near', 'bars', 'base', 'cover', 'motor'];
const hasPart = (k, n) => (n === 'base' ? k.feetN > 0 || k.capOn : true);
const VIEW_ONLY = new Set(['part', 'which', 'extend', 'animate', 'cutaway']);
const MODEL = 'platechain.scad';

const state = {
  groups: [], params: new Map(), values: {},
  extend: 0.6, cutaway: true, playing: false, playDir: 1, playRate: 1, started: false, look: 'all',
  generation: 0, kin: null, parts: {}, boxes: {}, meshNames: [], lastRadius: 0,
};
let viewer, pool;

function setStatus(text, busy) {
  const el = $('#status');
  el.textContent = text || '';
  el.classList.toggle('show', !!text);
  el.classList.toggle('busy', !!busy);
}

function defineArgs() {
  const args = [];
  for (const p of state.params.values()) {
    if (VIEW_ONLY.has(p.name)) continue;
    const v = state.values[p.name];
    if (v !== p.def) args.push('-D', `${p.name}=${scadLiteral(v)}`);
  }
  return args;
}

function flagsText() {
  const a = defineArgs();
  const out = [];
  for (let i = 0; i < a.length; i += 2) out.push(`-D '${a[i + 1]}'`);
  return out.join(' ');
}

function writeHash() {
  const parts = [];
  for (const p of state.params.values()) {
    if (VIEW_ONLY.has(p.name)) continue;
    if (state.values[p.name] !== p.def) parts.push(`${p.name}=${encodeURIComponent(state.values[p.name])}`);
  }
  history.replaceState(null, '', parts.length ? '#' + parts.join('&') : location.pathname + location.search);
}

function readHash() {
  for (const kv of location.hash.slice(1).split('&')) {
    const [k, v] = kv.split('=');
    const p = state.params.get(k);
    if (!p || VIEW_ONLY.has(k) || v === undefined) continue;
    setValue(p, decodeURIComponent(v));
  }
}

function setValue(p, raw) {
  let v = raw;
  if (typeof p.def === 'number') {
    v = Number(raw);
    if (!Number.isFinite(v)) return;
    if (p.min !== undefined) v = Math.min(p.max, Math.max(p.min, v));
  } else if (typeof p.def === 'boolean') {
    v = raw === true || raw === 'true';
  } else if (p.choices && !p.choices.includes(v)) {
    return;
  }
  state.values[p.name] = v;
}

function syncControls() {
  for (const p of state.params.values()) {
    const v = state.values[p.name];
    for (const el of document.querySelectorAll(`[data-param="${p.name}"]`)) {
      if (el.type === 'checkbox') el.checked = v;
      else el.value = v;
    }
    const row = document.querySelector(`[data-row="${p.name}"]`);
    if (row) row.classList.toggle('changed', v !== p.def);
  }
}

let rebuildTimer = 0;
function changed() {
  syncControls();
  writeHash();
  $('#flags').textContent = flagsText() || '(defaults)';
  clearTimeout(rebuildTimer);
  rebuildTimer = setTimeout(rebuild, 350);
}

function buildControls(presets) {
  const host = $('#params');
  host.textContent = '';

  const pre = document.createElement('label');
  pre.className = 'preset';
  pre.innerHTML = '<span>Preset</span>';
  const sel = document.createElement('select');
  sel.innerHTML = '<option value="">Defaults</option>' + Object.keys(presets).map((n) => `<option>${n}</option>`).join('');
  sel.addEventListener('change', () => {
    for (const p of state.params.values()) if (!VIEW_ONLY.has(p.name)) state.values[p.name] = p.def;
    const set = presets[sel.value] || {};
    for (const [k, v] of Object.entries(set)) { const p = state.params.get(k); if (p) setValue(p, v); }
    changed();
  });
  pre.appendChild(sel);
  host.appendChild(pre);

  const open = new Set(['Travel', 'Chain']);
  for (const g of state.groups) {
    if (g.name === 'View') continue;
    const det = document.createElement('details');
    det.open = open.has(g.name);
    const sum = document.createElement('summary');
    sum.textContent = g.name.replace(/ - .*/, '');
    det.appendChild(sum);
    for (const p of g.params) {
      if (VIEW_ONLY.has(p.name)) continue;
      const row = document.createElement('div');
      row.className = 'param';
      row.dataset.row = p.name;
      const head = document.createElement('div');
      head.className = 'head';
      const name = document.createElement('span');
      name.className = 'name';
      name.textContent = label(p.name);
      head.appendChild(name);
      let main;
      if (typeof p.def === 'boolean') {
        main = document.createElement('input');
        main.type = 'checkbox';
        main.addEventListener('change', () => { state.values[p.name] = main.checked; changed(); });
        head.appendChild(main);
      } else if (p.choices) {
        main = document.createElement('select');
        main.innerHTML = p.choices.map((c) => `<option>${c}</option>`).join('');
        main.addEventListener('change', () => { setValue(p, main.value); changed(); });
        head.appendChild(main);
      } else {
        const num = document.createElement('input');
        num.type = 'number';
        if (p.min !== undefined) { num.min = p.min; num.max = p.max; num.step = p.step; }
        num.dataset.param = p.name;
        num.setAttribute('aria-label', label(p.name));
        num.addEventListener('change', () => { setValue(p, num.value); changed(); });
        head.appendChild(num);
        if (p.min !== undefined) {
          main = document.createElement('input');
          main.type = 'range';
          main.min = p.min; main.max = p.max; main.step = p.step;
          main.addEventListener('input', () => { setValue(p, main.value); changed(); });
        }
      }
      row.appendChild(head);
      if (main) {
        main.dataset.param = p.name;
        main.setAttribute('aria-label', label(p.name) + (main.type === 'range' ? ' slider' : ''));
        if (main.type === 'range') row.appendChild(main);
      }
      if (p.desc) {
        const d = document.createElement('p');
        d.className = 'desc';
        d.textContent = p.desc;
        row.appendChild(d);
      }
      det.appendChild(row);
    }
    host.appendChild(det);
  }
  const reset = document.createElement('button');
  reset.className = 'ghost';
  reset.textContent = 'Reset everything';
  reset.addEventListener('click', () => { sel.value = ''; sel.dispatchEvent(new Event('change')); });
  host.appendChild(reset);
}

// ---- rendering a design ------------------------------------------------------

function parseEcho(log, echoFile) {
  const text = (echoFile ? new TextDecoder().decode(echoFile) : '') + '\n' + log.join('\n');
  const out = { dims: null, report: [], warnings: [] };
  const seen = new Set();
  for (const line of text.split('\n')) {
    const m = line.match(/^ECHO: "(.*)"\s*$/);
    if (!m || seen.has(m[1])) continue;
    seen.add(m[1]);
    const s = m[1];
    if (s.startsWith('PC|dims|')) out.dims = JSON.parse(s.slice(8));
    else if (s.startsWith('WARNING')) out.warnings.push(s.replace(/^WARNING:\s*/, ''));
    else if (!s.startsWith('pitch=') && !s.startsWith('===')) out.report.push(s);
  }
  return out;
}

async function rebuild() {
  const gen = ++state.generation, t0 = performance.now();
  pool.drop((tag) => tag === gen);
  const base = ['/zc/' + MODEL, '--backend=manifold', ...defineArgs()];
  setStatus('Working out the geometry…', true);
  try {
    const metaRun = await pool.run([...base, '-D', 'part="web_meta"', '-o', '/out.echo'], '/out.echo', gen);
    if (gen !== state.generation) return;
    const meta = parseEcho(metaRun.log, metaRun.data);
    if (!meta.dims) throw new Error('OpenSCAD could not evaluate this design:\n' + metaRun.log.slice(-6).join('\n'));
    const kin = makeKinematics(meta.dims);
    let done = 0;
    const wanted = PART_NAMES.filter((n) => hasPart(kin, n));
    const parsed = await Promise.all(wanted.map(async (name) => {
      const r = await pool.run([...base, '-D', 'part="web"', '-D', `web_name="${name}"`, '-o', '/out.off'], '/out.off', gen);
      if (gen !== state.generation) throw new Error('superseded');
      setStatus(`Rendering parts ${++done} / ${wanted.length}`, true);
      if (!r.data) throw new Error(`OpenSCAD could not make "${name}":\n` + r.log.filter((l) => /ERROR|WARNING/.test(l)).slice(-4).join('\n'));
      return [name, parseOff(r.data)];
    }));
    if (gen !== state.generation) return;

    console.info(`plate chain: ${wanted.length} parts in ${Math.round(performance.now() - t0)} ms`);
    for (const n of state.meshNames) viewer.setMesh(n, null);
    state.meshNames = [];
    state.parts = {};
    state.boxes = {};
    for (const [name, { subs, box }] of parsed) {
      state.parts[name] = subs.map((s, i) => {
        const mesh = `${name}#${i}`;
        viewer.setMesh(mesh, s.mesh);
        state.meshNames.push(mesh);
        return { mesh, color: s.color };
      });
      state.boxes[name] = box;
    }
    state.kin = kin;
    showReport(meta, kin);
    showFiles(kin);
    drawScene();
    if (state.look === 'all') frame(false);   // a close-up keeps its camera
    setStatus('');
    // run it the first time a design appears, so the page opens moving
    if (!state.started) {
      state.started = true;
      if (!matchMedia('(prefers-reduced-motion: reduce)').matches) { state.playing = true; syncPlay(); }
    }
  } catch (e) {
    if (e.message === 'superseded') return;
    console.error(e);
    setStatus(e.message, false);
    $('#status').classList.add('error');
    return;
  }
  $('#status').classList.remove('error');
}

function sceneBox() {
  const k = state.kin;
  if (!k) return [[-400, -80, -130], [400, 140, 700]];
  const y = k.feetN > 0 ? k.footLen / 2 : 0;
  return [[-k.endX, Math.min(-k.sideA1, k.footY - y), k.plateZ0 - k.footT], [k.endX, Math.max(k.frontY, k.footY + y), k.extMax + k.capH]];
}

// keep the user's view unless the design changed size a lot
function frame(force) {
  const box = sceneBox();
  const r = Math.hypot(box[1][0] - box[0][0], box[1][1] - box[0][1], box[1][2] - box[0][2]) / 2;
  if (force || Math.abs(r - state.lastRadius) > 0.12 * state.lastRadius) {
    viewer.fit(box);
    state.lastRadius = r;
  }
}

function drawScene() {
  const k = state.kin;
  if (!k) return;
  const e = k.extMin + (k.extMax - k.extMin) * state.extend;
  const pose = k.pose(e);
  const items = [];
  // a part keeps the colours it was modelled in unless one is given here
  const add = (name, m, color, alpha) => {
    for (const s of state.parts[name] || []) items.push({ mesh: s.mesh, m, color: color || s.color || COLORS.plate, alpha });
  };
  const at = (p, sx = 1) => M.T(sx * p[0], 0, p[1]);
  const n = k.links;

  for (let i = 0; i < n; i++) {
    add('link' + (i % 2), placeLink(pose.rodsA[i + 1], pose.rodsA[i]), COLORS.linkA);
    add('link' + (2 + (i % 2)), M.mul(MIRROR_X, placeLink(pose.rodsB[i + 1], pose.rodsB[i])), COLORS.linkB);
  }
  for (let j = 0; j <= n; j++) {
    add(j === n ? 'rodA_end' : 'rodA', at(pose.rodsA[j]));
    add(j === 0 ? 'rodB_top' : j === n ? 'rodB_end' : 'rodB', at(pose.rodsB[j], -1));
  }
  add('cap', M.T(0, 0, e), COLORS.cap);
  add('axle', spin(k.cax, 0, pose.rotA));
  add('axle', spin(k.cax, 0, pose.rotB, -2 * k.cax));
  add('pinion', spin(k.mx, k.mz, pose.tauP), COLORS.pinion);

  const I = M.ident();
  add('axle_hw', I);
  add('motor', I);
  add('wall_far', I);
  add('bars', I, COLORS.bar);
  add('base', I);
  add('cover', I, COLORS.plate, state.cutaway ? 0.22 : 1);
  if (!state.cutaway) add('wall_near', I);
  viewer.setItems(items);

  $('#extend-read').textContent = `${Math.round(e - k.extMin)} mm`;
}

function showReport(meta, k) {
  const host = $('#report');
  host.textContent = '';
  for (const wtext of meta.warnings) {
    const d = document.createElement('p');
    d.className = 'warning';
    d.textContent = wtext;
    host.appendChild(d);
  }
  const dl = document.createElement('dl');
  for (const line of meta.report) {
    const i = line.indexOf(':');
    const dt = document.createElement('dt'), dd = document.createElement('dd');
    if (i > 0 && i < 24) { dt.textContent = line.slice(0, i); dd.textContent = line.slice(i + 1).trim(); }
    else { dt.textContent = ''; dd.textContent = line; }
    dl.append(dt, dd);
  }
  host.appendChild(dl);
  $('#headline').textContent = `${Math.round(k.extMax - k.extMin)} mm of travel`;
}

// ---- downloads ---------------------------------------------------------------

// Flat parts come as DXF outlines to cut and as STL to print; the rest as STL only.
function fileList(k) {
  const flat = [
    ['link', `link plate × ${k.platesN}`], ['cap', 'cap plate × 2'], ['top', 'top plate'],
    ['sprocket', 'sprocket × 2'], ['gear', 'gear × 2'], ['bearing_cap', 'bearing cap × 4'],
  ];
  // [part, what it is, file name if not the part's own, which one of a kind]
  const lv = k.splitH ? [['', ', lower part'], ['_top', ', upper part']] : [['', '']];
  const housing = [];
  for (const [sfx, txt] of lv) {
    housing.push([`body_plain${sfx}`, `wall, middle piece, plain side${txt}`], [`body_drive${sfx}`, `wall, middle piece, drive side${txt}`]);
    for (let i = 1; i <= k.wingN; i++) {
      housing.push([`wing${sfx}`, `wall, piece ${i} out${txt} × 2`, `wall_${i}${sfx}`, i],
        [`wing_mirror${sfx}`, `wall, piece ${i} out, mirrored${txt} × 2`, `wall_${i}_mirror${sfx}`, i]);
    }
  }
  if (k.coverSplit) housing.push(['cover', 'gear cover, left half', 'cover_left'], ['cover_right', 'gear cover, right half']);
  else housing.push(['cover', 'gear cover']);
  k.bars.forEach(([len, top, n], i) => housing.push(['bar', `${top ? 'top' : 'base'} bar ${len} mm × ${n}`, `bar_${i + 1}_${top ? 'top' : 'base'}_${len}`, i + 1]));
  if (k.splitH) housing.push(['strap', `strap × ${k.strapsN}`]);
  if (k.capOn) {
    if (k.splitH) housing.push(['end_cap', 'end cap, lower part × 2'], ['end_cap_top', 'end cap, upper part × 2']);
    else housing.push(['end_cap', 'end cap × 2']);
  }
  if (k.feetN > 0) housing.push(['foot', `foot × ${k.feetN}`]);
  const round = [
    ['sleeve', `spacer sleeve × ${2 * k.rodsN - 2}`], ['sleeve_short', 'short sleeve × 8'],
    ['hub_plain', 'hub, plain side × 2'], ['hub_drive', 'hub, drive side × 2'],
    ['axle_spacer', 'axle spacer × 2'], ['pinion', 'motor pinion'],
  ];
  const item = (kind, ext) => ([part, text, file, which]) =>
    ({ part: `${kind}_${part}`, text, file: `${file || part}.${ext}`, ext, dir: ext, extra: which ? ['-D', `which=${which}`] : [] });
  return {
    cut: flat.map(item('dxf', 'dxf')),
    print: [...housing, ...round, ...flat].map(item('plate', 'stl')),
  };
}

async function renderPart(f) {
  const out = '/out.' + f.ext;
  const fmt = f.ext === 'stl' ? ['--export-format=binstl'] : [];
  const r = await pool.run(['/zc/' + MODEL, '--backend=manifold', ...defineArgs(), ...f.extra, '-D', `part="${f.part}"`, ...fmt, '-o', out], out);
  if (!r.data) throw new Error(`OpenSCAD could not make ${f.file}`);
  // OpenSCAD's own DXF is one that cutting services refuse; hand over a plain R12 one
  if (f.ext === 'dxf') return new TextEncoder().encode(cleanDxf(new TextDecoder().decode(r.data)));
  return r.data;
}

function save(bytes, name, type) {
  const a = document.createElement('a');
  a.href = URL.createObjectURL(bytes instanceof Blob ? bytes : new Blob([bytes], { type }));
  a.download = name;
  document.body.appendChild(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(a.href), 10000);
}

function showFiles(k) {
  const lists = fileList(k);
  for (const [id, list] of [['#files-cut', lists.cut], ['#files-print', lists.print]]) {
    const host = $(id);
    host.textContent = '';
    for (const f of list) {
      const b = document.createElement('button');
      b.className = 'file';
      b.innerHTML = '<span></span><code></code>';
      b.firstChild.textContent = f.text;
      b.lastChild.textContent = f.file;
      b.addEventListener('click', async () => {
        b.disabled = true;
        try { save(await renderPart(f), `platechain-${f.file}`, f.ext === 'stl' ? 'model/stl' : 'image/vnd.dxf'); }
        catch (e) { setStatus(e.message, false); }
        b.disabled = false;
      });
      host.appendChild(b);
    }
  }
}

// a zip file with nothing compressed: enough to hand over a set of STLs
function zipStore(entries) {
  const table = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    table[n] = c >>> 0;
  }
  const crc32 = (b) => { let c = 0xffffffff; for (let i = 0; i < b.length; i++) c = table[(c ^ b[i]) & 0xff] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
  const enc = new TextEncoder();
  const chunks = [], central = [];
  let offset = 0;
  for (const { name, data } of entries) {
    const nm = enc.encode(name), crc = crc32(data);
    const head = new DataView(new ArrayBuffer(30));
    head.setUint32(0, 0x04034b50, true); head.setUint16(4, 20, true); head.setUint32(14, crc, true);
    head.setUint32(18, data.length, true); head.setUint32(22, data.length, true); head.setUint16(26, nm.length, true);
    chunks.push(new Uint8Array(head.buffer), nm, data);
    const cen = new DataView(new ArrayBuffer(46));
    cen.setUint32(0, 0x02014b50, true); cen.setUint16(4, 20, true); cen.setUint16(6, 20, true); cen.setUint32(16, crc, true);
    cen.setUint32(20, data.length, true); cen.setUint32(24, data.length, true); cen.setUint16(28, nm.length, true);
    cen.setUint32(42, offset, true);
    central.push(new Uint8Array(cen.buffer), nm);
    offset += 30 + nm.length + data.length;
  }
  const cenSize = central.reduce((n, c) => n + c.length, 0);
  const end = new DataView(new ArrayBuffer(22));
  end.setUint32(0, 0x06054b50, true); end.setUint16(8, entries.length, true); end.setUint16(10, entries.length, true);
  end.setUint32(12, cenSize, true); end.setUint32(16, offset, true);
  return new Blob([...chunks, ...central, new Uint8Array(end.buffer)], { type: 'application/zip' });
}

async function downloadAll() {
  const btn = $('#all');
  const k = state.kin;
  if (!k) return;
  btn.disabled = true;
  const lists = fileList(k);
  const list = [...lists.cut, ...lists.print];
  let done = 0;
  try {
    const entries = await Promise.all(list.map(async (f) => {
      const data = await renderPart(f);
      btn.textContent = `Rendering ${++done} / ${list.length}…`;
      return { name: `${f.dir}/${f.file}`, data };
    }));
    const notes = ['Plate zip chain actuator', `Made at ${location.href}`, '', `OpenSCAD settings: ${flagsText() || '(defaults)'}`, '',
      'dxf/  flat outlines to cut from sheet', 'stl/  the housing and the round parts to print, and the same flat parts as solids', '',
      ...$('#report').innerText.split('\n')].join('\n');
    entries.push({ name: 'parts.txt', data: new TextEncoder().encode(notes) });
    save(zipStore(entries), 'platechain-parts.zip', 'application/zip');
  } catch (e) {
    setStatus(e.message, false);
  }
  btn.textContent = 'Download all as .zip';
  btn.disabled = false;
}

// ---- what to look at -----------------------------------------------------------

function syncPlay() {
  $('#play').textContent = state.playing ? 'Pause' : 'Play';
  $('#play').setAttribute('aria-pressed', state.playing);
}

// The close-up runs slower, so there is time to see a hook swing round its rod.
function look(what) {
  const k = state.kin;
  if (!k) return;
  state.look = what;
  for (const b of document.querySelectorAll('.views button')) b.setAttribute('aria-pressed', b.dataset.look === what);
  if (what === 'all') {
    state.playRate = 1;
    viewer.cam.az = -68; viewer.cam.el = 14;
    frame(true);
    return;
  }
  // the near half of the housing is in the way of the close-up
  if (!state.cutaway) { state.cutaway = true; $('#cutaway').checked = true; }
  state.playRate = 0.12;
  viewer.cam.az = -84; viewer.cam.el = 5;
  const hx = k.w / 2 + 2 * k.Rp + k.P;
  viewer.fit([[-hx, -k.aRod, -k.Rp - k.P], [hx, k.aRod, k.Rp + 3.5 * k.P]]);
  if (!state.playing) { state.playing = true; syncPlay(); }
  drawScene();
}

// handy in the browser console
window.platechain = { state, renderPart, zipStore, fileList, rebuild, look, get viewer() { return viewer; } };

// ---- start -------------------------------------------------------------------

async function main() {
  try {
    viewer = new Viewer($('#view'));
  } catch (e) {
    setStatus(e.message, false);
    return;
  }

  setStatus('Loading the model…', true);
  const text = async (path) => {
    const r = await fetch(new URL(path, ROOT));
    if (!r.ok) throw new Error(`could not load ${path}`);
    return r.text();
  };
  const mainSrc = await text(MODEL);
  const files = { [MODEL]: mainSrc };
  const includes = [...mainSrc.matchAll(/^include\s*<(.+?)>/gm)].map((m) => m[1]);
  await Promise.all(includes.map(async (p) => { files[p] = await text(p); }));
  const presets = (JSON.parse(await text('platechain.json')).parameterSets) || {};

  state.groups = parseParams(mainSrc);
  for (const g of state.groups) for (const p of g.params) { state.params.set(p.name, p); state.values[p.name] = p.def; }
  buildControls(presets);
  readHash();
  syncControls();
  $('#flags').textContent = flagsText() || '(defaults)';

  setStatus('Loading OpenSCAD (11 MB, once)…', true);
  const module = await WebAssembly.compileStreaming(fetch(here('./vendor/openscad/openscad.wasm')));
  const size = Math.max(2, Math.min(4, (navigator.hardwareConcurrency || 4) - 1));
  pool = new ScadPool(size, module, files);

  // view controls
  const ext = $('#extend');
  ext.value = state.extend;
  ext.addEventListener('input', () => { state.extend = Number(ext.value); state.playing = false; syncPlay(); drawScene(); });
  $('#play').addEventListener('click', () => { state.playing = !state.playing; syncPlay(); });
  $('#cutaway').addEventListener('change', (ev) => { state.cutaway = ev.target.checked; drawScene(); });
  for (const b of document.querySelectorAll('.views button')) b.addEventListener('click', () => look(b.dataset.look));
  $('#all').addEventListener('click', downloadAll);
  $('#copy').addEventListener('click', async () => {
    await navigator.clipboard.writeText(flagsText());
    $('#copy').textContent = 'Copied';
    setTimeout(() => { $('#copy').textContent = 'Copy'; }, 1200);
  });
  window.addEventListener('hashchange', () => { readHash(); changed(); });

  let last = performance.now();
  viewer.onFrame = () => {
    const now = performance.now(), dt = Math.min(0.1, (now - last) / 1000);
    last = now;
    if (!state.playing || !state.kin) return;
    state.extend += (state.playDir * state.playRate * dt) / 7;     // seven seconds each way, slower in the close-up
    if (state.extend >= 1) { state.extend = 1; state.playDir = -1; }
    if (state.extend <= 0) { state.extend = 0; state.playDir = 1; }
    ext.value = state.extend;
    drawScene();
  };

  await rebuild();
}

main().catch((e) => {
  console.error(e);
  setStatus(e.message, false);
  $('#status').classList.add('error');
});
