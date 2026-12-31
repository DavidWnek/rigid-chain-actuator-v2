#!/usr/bin/env node
// Rewrites DXF files from OpenSCAD in place as plain R12 drawings that cutting
// services accept (see web/dxf.js):   node tools/fix_dxf.mjs plates/dxf/*.dxf
import fs from 'node:fs';
import { readOutlines, writeR12 } from '../web/dxf.js';

for (const f of process.argv.slice(2)) {
  const outlines = readOutlines(fs.readFileSync(f, 'utf8'));
  if (!outlines.length) { console.error(`${f}: no outlines found, left as it was`); process.exitCode = 1; continue; }
  const open = outlines.filter((o) => !o.closed).length;
  fs.writeFileSync(f, writeR12(outlines));
  console.log(`${f}: ${outlines.length} outline${outlines.length > 1 ? 's' : ''}${open ? `, ${open} NOT CLOSED` : ', all closed'}`);
}
