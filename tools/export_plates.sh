#!/bin/sh
# Export every part of the plate chain (platechain.scad): the chain's flat parts
# as DXF outlines for cutting in ./plates/dxf, and every part as an STL for
# printing in ./plates/stl.  The housing comes in as many pieces as the bed
# size (bed_x, bed_y) needs.  Extra arguments go to OpenSCAD, e.g.
#   tools/export_plates.sh -D pitch=45 -D bed_x=220 -D bed_y=220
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

# how many pieces this design comes in
run -o plates/meta.echo -D 'part="web_meta"' "$@" platechain.scad >/dev/null 2>&1 || true
count() { sed -n "s/.*PC|export|.* $1=\([0-9]*\) .*/\1/p" plates/meta.echo; }
wings=$(count wings); bars=$(count bars); cover=$(count cover); caps=$(count caps); feet=$(count feet); levels=$(count levels)
if [ -z "$wings" ]; then echo "OpenSCAD could not evaluate the design" >&2; exit 1; fi
sed -n 's/^ECHO: "\(.*\)"$/\1/p' plates/meta.echo | grep -v -e '^pitch=' -e '^PC|' > plates/parts.txt || true
rm -f plates/meta.echo
grep WARNING plates/parts.txt || true

flat="link cap top sprocket gear bearing_cap"
round="sleeve sleeve_short hub_plain hub_drive axle_spacer pinion"
for p in $flat; do
    echo "exporting plates/dxf/$p.dxf"
    run -o "plates/dxf/$p.dxf" -D "part=\"dxf_$p\"" "$@" platechain.scad 2>&1 | grep -E "ERROR" || true
done

# OpenSCAD's DXF is one that cutting services refuse; rewrite each as a plain R12 drawing
if command -v node >/dev/null 2>&1; then node tools/fix_dxf.mjs plates/dxf/*.dxf
else echo "node not found: the DXF files are as OpenSCAD wrote them, which some cutting services reject" >&2; fi

# the solids: "file part which" per line
list=$(
    for p in $flat $round; do echo "$p $p 1"; done
    for sfx in "" $([ "$levels" = 2 ] && echo _top); do
        echo "wall_middle_plain$sfx body_plain$sfx 1"
        echo "wall_middle_drive$sfx body_drive$sfx 1"
        i=1; while [ "$i" -le "$wings" ]; do
            echo "wall_${i}$sfx wing$sfx $i"
            echo "wall_${i}_mirror$sfx wing_mirror$sfx $i"
            i=$((i + 1))
        done
        [ "$caps" = 1 ] && echo "end_cap$sfx end_cap$sfx 1"
    done
    if [ "$cover" = 2 ]; then echo "cover_left cover 1"; echo "cover_right cover_right 1"; else echo "cover cover 1"; fi
    i=1; while [ "$i" -le "$bars" ]; do echo "bar_$i bar $i"; i=$((i + 1)); done
    [ "$levels" = 2 ] && echo "strap strap 1"
    [ "$feet" = 1 ] && echo "foot foot 1"
    true
)
echo "$list" | while read -r file part which; do
    echo "exporting plates/stl/$file.stl"
    run -o "plates/stl/$file.stl" --export-format binstl -D "part=\"plate_$part\"" -D "which=$which" "$@" platechain.scad 2>&1 | grep -E "ERROR" || true
done
echo "done: $(ls plates/dxf | wc -l | tr -d ' ') outlines, $(ls plates/stl | wc -l | tr -d ' ') solids, and the parts list (with how many of each) in plates/parts.txt"
