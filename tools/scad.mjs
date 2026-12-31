#!/usr/bin/env node
// Runs the vendored OpenSCAD WebAssembly build as a command line program, for
// machines with Node but no OpenSCAD installed:
//   node tools/scad.mjs -o out.stl -D 'part="plate_hook_A"' platechain.scad
// Arguments are OpenSCAD's own.  The repository is mounted at /zc inside the
// sandbox; the file named by -o is copied back out.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const { default: OpenSCAD } = await import(path.join(ROOT, 'web/vendor/openscad/openscad.js'));

const args = process.argv.slice(2);
const quiet = args.includes('--quiet-log');
const pass = args.filter((a) => a !== '--quiet-log');
const log = [];
const inst = await OpenSCAD({
  noInitialRun: true,
  wasmBinary: fs.readFileSync(path.join(ROOT, 'web/vendor/openscad/openscad.wasm')),
  print: (t) => log.push(t),
  printErr: (t) => log.push(t),
});
inst.FS.mkdir('/zc');
inst.FS.mkdir('/zc/lib');
for (const f of fs.readdirSync(ROOT)) if (/\.(scad|json)$/.test(f)) inst.FS.writeFile('/zc/' + f, fs.readFileSync(path.join(ROOT, f)));
for (const f of fs.readdirSync(path.join(ROOT, 'lib'))) inst.FS.writeFile('/zc/lib/' + f, fs.readFileSync(path.join(ROOT, 'lib', f)));
inst.FS.chdir('/zc');

let out = null;
const inner = pass.map((a, i) => {
  if (pass[i - 1] === '-o') { out = a; return '/out' + path.extname(a); }
  return a;
});
let code = 0;
try { code = inst.callMain(inner); } catch (e) { if (e && e.name === 'ExitStatus') code = e.status; else throw e; }
if (!quiet) for (const l of log) console.log(l);
if (out && code === 0) {
  try { fs.writeFileSync(out, inst.FS.readFile('/out' + path.extname(out))); }
  catch (e) { console.error('no output written'); code = code || 1; }
}
process.exit(code);
