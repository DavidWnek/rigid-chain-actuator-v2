#!/usr/bin/env node
// Sweep the plate chain's column through a pitch of travel, zipping and
// stowed, and report any place where parts would occupy the same space.
//
//   node tools/check_plate.mjs                       # check the defaults
//   node tools/check_plate.mjs -D pitch=45 -D chain_gap=60
//
// Extra arguments go straight to OpenSCAD.  Uses the `openscad` command if
// there is one, otherwise the WebAssembly build in web/vendor.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const SCAD = path.join(HERE, '..', 'platechain.scad');
const STEPS = 12;
const GROUPS = [
  ['ab', 'chain A against chain B (the zip)'],
  ['aa', 'each chain against itself'],
  ['sprocket', 'chains against sprockets, hubs and gears'],
  ['cap', 'cap and top plate against the top links'],
  ['housing', 'everything against the housing'],
];
const extra = process.argv.slice(2);
const native = spawnSync('openscad', ['--version']).status === 0;
function scad(args) {
  const r = native ? spawnSync('openscad', [...args, SCAD], { encoding: 'utf8' })
                   : spawnSync(process.execPath, [path.join(HERE, 'scad.mjs'), ...args, 'platechain.scad'], { encoding: 'utf8' });
  return (r.stdout || '') + (r.stderr || '');
}
function stlVolume(file) {
  const d = fs.readFileSync(file), n = d.readUInt32LE(80);
  let vol = 0; const lo = [1e18, 1e18, 1e18], hi = [-1e18, -1e18, -1e18];
  for (let i = 0; i < n; i++) {
    const o = 84 + i * 50 + 12, p = [];
    for (let k = 0; k < 9; k++) p.push(d.readFloatLE(o + 4 * k));
    vol += (p[0] * (p[4] * p[8] - p[5] * p[7]) - p[1] * (p[3] * p[8] - p[5] * p[6]) + p[2] * (p[3] * p[7] - p[4] * p[6])) / 6;
    for (let k = 0; k < 9; k++) { lo[k % 3] = Math.min(lo[k % 3], p[k]); hi[k % 3] = Math.max(hi[k % 3], p[k]); }
  }
  return { vol: Math.abs(vol), lo, hi };
}
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'pc-'));
const info = scad(['-o', path.join(tmp, 'x.echo'), '-D', 'part="none"', ...extra]) + (fs.existsSync(path.join(tmp, 'x.echo')) ? fs.readFileSync(path.join(tmp, 'x.echo'), 'utf8') : '');
const val = (name) => { const m = info.match(new RegExp(name + '=([-0-9.]+)')); if (!m) { console.error('could not read ' + name + ' from OpenSCAD:\n' + info.slice(-600)); process.exit(2); } return +m[1]; };
const pitch = val('pitch'), base = val('check_base'), extMin = val('ext_min');
for (const l of info.split('\n')) if (l.includes('WARNING')) console.log(l.replace(/^ECHO: "|"$/g, ''));
// Two sweeps of one pitch each: high, where the links zip and meet the
// sprockets, and with the column right down, where the stored chain is as far
// round the cartridges as it goes.
const SWEEPS = [
  { name: 'zipping', base, links: 8, groups: GROUPS },
  { name: 'stowed', base: extMin, links: 14, groups: GROUPS.filter(([k]) => k === 'aa' || k === 'housing') },
];
let worst = 0;
for (const sweep of SWEEPS) {
  console.log(`-- ${sweep.name} --`);
  for (const [key, label] of sweep.groups) {
    let g = 0;
    for (let k = 0; k < STEPS; k++) {
      const ext = sweep.base + pitch * k / STEPS, out = path.join(tmp, 'c.stl');
      fs.rmSync(out, { force: true });
      const log = scad(['-o', out, '--export-format', 'binstl', '--backend=manifold', '-D', 'part="check_fit"', '-D', `check_what="${key}"`,
                        '-D', `links_per_chain=${sweep.links}`, '-D', `ext_mm=${ext}`, ...extra]);
      if (!fs.existsSync(out)) {
        if (/empty/i.test(log)) continue;
        console.error('OpenSCAD failed:\n' + log.slice(-800)); process.exit(2);
      }
      const { vol, lo, hi } = stlVolume(out);
      g = Math.max(g, vol);
      if (vol > 0.01) console.log(`  overlap ${vol.toFixed(2)} mm^3 at extension ${ext.toFixed(1)}, X ${lo[0].toFixed(1)}..${hi[0].toFixed(1)}  Y ${lo[1].toFixed(1)}..${hi[1].toFixed(1)}  Z ${lo[2].toFixed(1)}..${hi[2].toFixed(1)}`);
    }
    console.log(label.padEnd(48) + (g <= 0.01 ? 'clear' : `COLLIDES (${g.toFixed(2)} mm^3)`));
    worst = Math.max(worst, g);
  }
}
console.log('\nRESULT: ' + (worst <= 0.01 ? 'nothing collides' : 'parts collide - see above'));
process.exit(worst <= 0.01 ? 0 : 1);
