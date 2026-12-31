#!/bin/sh
# Export every part of the plate chain (platechain.scad): the chain's flat parts
# as DXF outlines for cutting in ./plates/dxf, and every part as an STL for
# printing in ./plates/stl.  Extra arguments go to OpenSCAD, e.g.
#   tools/export_plates.sh -D pitch=45 -D chain_gap=60
# Uses the `openscad` command if there is one, otherwise Node and the
# WebAssembly build in web/vendor.
set -e
cd "$(dirname "$0")/.."
if command -v openscad >/dev/null 2>&1; then run() { openscad "$@"; }
elif [ -x /Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD ]; then run() { /Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD "$@"; }
else run() { node tools/scad.mjs "$@"; }
fi
mkdir -p plates/dxf plates/stl
rm -f plates/dxf/*.dxf plates/stl/*.stl

flat="link cap top sprocket gear bearing_cap"
round="sleeve sleeve_short hub_plain hub_drive axle_spacer pinion"
housing="body_plain body_drive cover bar_body_top bar_body_floor"
cart="cartridge cartridge_mirror bar_seam_top bar_seam_floor bar_cart_top bar_cart_floor"
for p in $flat; do
    echo "exporting plates/dxf/$p.dxf"
    run -o "plates/dxf/$p.dxf" -D "part=\"dxf_$p\"" "$@" platechain.scad 2>&1 | grep -E "WARNING|ERROR" || true
done
for p in $flat $round $housing $cart; do
    echo "exporting plates/stl/$p.stl"
    run -o "plates/stl/$p.stl" --export-format binstl -D "part=\"plate_$p\"" "$@" platechain.scad 2>&1 | grep -E "WARNING|ERROR" || true
done
# with cartridges = false the cartridge parts are empty: leave no files behind for them
for p in $cart; do [ -s "plates/stl/$p.stl" ] || rm -f "plates/stl/$p.stl"; done
run -o plates/report.echo -D 'part="none"' "$@" platechain.scad >/dev/null 2>&1 || true
sed -n 's/^ECHO: "\(.*\)"$/\1/p' plates/report.echo | grep -v '^pitch=' > plates/parts.txt || true
rm -f plates/report.echo
echo "done: $(ls plates/dxf | wc -l | tr -d ' ') outlines, $(ls plates/stl | wc -l | tr -d ' ') solids, and the parts list in plates/parts.txt"
