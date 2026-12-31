// OpenSCAD writes its outlines as LWPOLYLINE entities in a file whose header
// claims to be AutoCAD R10, a version that has no such entity.  Forgiving
// programs read it anyway; strict ones, such as the upload checks of laser
// cutting services, reject the file.  This rewrites it as a plain R12 drawing:
// closed POLYLINE outlines, millimetres declared, nothing else.

const num = (v) => {
  const s = v.toFixed(4).replace(/\.?0+$/, '');
  return s === '-0' ? '0' : s;
};

// the outlines in a DXF as OpenSCAD wrote it: [{ closed, pts: [[x, y], ...] }]
export function readOutlines(text) {
  const lines = text.split(/\r?\n/);
  const pairs = [];
  for (let i = 0; i + 1 < lines.length; i += 2) pairs.push([parseInt(lines[i], 10), lines[i + 1].trim()]);
  const out = [];
  let cur = null, inEntities = false, lineRun = null;
  const flush = () => { if (cur && cur.pts.length > 1) out.push(cur); cur = null; };
  for (let i = 0; i < pairs.length; i++) {
    const [code, val] = pairs[i];
    if (code === 2 && val === 'ENTITIES') { inEntities = true; continue; }
    if (!inEntities) continue;
    if (code === 0) {
      flush();
      if (val === 'LWPOLYLINE') cur = { closed: false, pts: [] };
      else if (val === 'LINE') {
        // older OpenSCAD: loose segments; join the ones that follow on from each other
        const g = {};
        for (let j = i + 1; j < pairs.length && pairs[j][0] !== 0; j++) g[pairs[j][0]] = parseFloat(pairs[j][1]);
        const a = [g[10], g[20]], b = [g[11], g[21]];
        const near = (p, q) => Math.hypot(p[0] - q[0], p[1] - q[1]) < 1e-4;
        if (lineRun && near(lineRun.pts[lineRun.pts.length - 1], a)) lineRun.pts.push(b);
        else { lineRun = { closed: false, pts: [a, b] }; out.push(lineRun); }
        if (near(lineRun.pts[0], lineRun.pts[lineRun.pts.length - 1])) { lineRun.pts.pop(); lineRun.closed = true; lineRun = null; }
      } else if (val === 'ENDSEC') inEntities = false;
      continue;
    }
    if (!cur) continue;
    if (code === 70) cur.closed = (parseInt(val, 10) & 1) === 1;
    else if (code === 10) cur.pts.push([parseFloat(val), 0]);
    else if (code === 20 && cur.pts.length) cur.pts[cur.pts.length - 1][1] = parseFloat(val);
  }
  flush();
  // drop points that repeat the one before; they make zero-length cuts
  for (const o of out) {
    o.pts = o.pts.filter((p, i, a) => i === 0 || Math.hypot(p[0] - a[i - 1][0], p[1] - a[i - 1][1]) > 0.01);
    const n = o.pts.length;
    if (o.closed && n > 2 && Math.hypot(o.pts[0][0] - o.pts[n - 1][0], o.pts[0][1] - o.pts[n - 1][1]) <= 0.01) o.pts.pop();
  }
  return out.filter((o) => o.pts.length > (o.closed ? 2 : 1));
}

export function writeR12(outlines) {
  let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity;
  for (const o of outlines) for (const [x, y] of o.pts) { x0 = Math.min(x0, x); y0 = Math.min(y0, y); x1 = Math.max(x1, x); y1 = Math.max(y1, y); }
  if (!outlines.length) x0 = y0 = x1 = y1 = 0;
  const L = [];
  const put = (...kv) => { for (let i = 0; i < kv.length; i += 2) L.push(String(kv[i]).padStart(3), String(kv[i + 1])); };
  put(0, 'SECTION', 2, 'HEADER');
  put(9, '$ACADVER', 1, 'AC1009');
  put(9, '$INSUNITS', 70, 4);          // millimetres
  put(9, '$MEASUREMENT', 70, 1);       // metric
  put(9, '$EXTMIN', 10, num(x0), 20, num(y0), 30, 0);
  put(9, '$EXTMAX', 10, num(x1), 20, num(y1), 30, 0);
  put(0, 'ENDSEC');
  put(0, 'SECTION', 2, 'TABLES');
  put(0, 'TABLE', 2, 'LTYPE', 70, 1);
  put(0, 'LTYPE', 2, 'CONTINUOUS', 70, 0, 3, 'Solid line', 72, 65, 73, 0, 40, 0);
  put(0, 'ENDTAB');
  put(0, 'TABLE', 2, 'LAYER', 70, 1);
  put(0, 'LAYER', 2, '0', 70, 0, 62, 7, 6, 'CONTINUOUS');
  put(0, 'ENDTAB');
  put(0, 'ENDSEC');
  put(0, 'SECTION', 2, 'BLOCKS', 0, 'ENDSEC');
  put(0, 'SECTION', 2, 'ENTITIES');
  for (const o of outlines) {
    put(0, 'POLYLINE', 8, '0', 66, 1, 10, 0, 20, 0, 30, 0, 70, o.closed ? 1 : 0);
    for (const [x, y] of o.pts) put(0, 'VERTEX', 8, '0', 10, num(x), 20, num(y), 30, 0);
    put(0, 'SEQEND', 8, '0');
  }
  put(0, 'ENDSEC', 0, 'EOF');
  return L.join('\r\n') + '\r\n';
}

// DXF text from OpenSCAD in, DXF text for a cutting service out
export const cleanDxf = (text) => writeR12(readOutlines(text));
