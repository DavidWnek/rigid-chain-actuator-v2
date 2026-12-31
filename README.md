# Plate zip chain actuator

A parametric zip chain (rigid chain) actuator in OpenSCAD, sized for a column
about 3 x 3 inches (76 x 77 mm at the default sizes) and built the way a
roller chain is. Two chains that each bend only one way are driven up through
a housing by a pair of geared sprockets. As the links straighten they hook
into the opposite chain, half a pitch out of step, and leave the housing as
one rigid column. Run the motor backwards and the column unzips into two
flexible chains, which fold away into a cartridge on each side.

Nothing in the chain is a printed block. Every link is four flat plates, all
the same outline, strung on M8 threaded rod and held with lock nuts. 608 skate
bearings are the rollers: one in the middle of each rod for the sprocket and
one at each end to run in the housing's tracks.

**[Open the designer in your browser](https://davidwnek.github.io/rigid-chain-actuator-v2/)**
to set the sizes, watch it move, and download the cutting and printing files.
Nothing to install.

![the actuator with the near half of the housing removed](preview/plate_assembly.png)

![links zipping](preview/plate_zip.png) ![three links of each chain](preview/plate_links.png)

This has been checked in software only. Nothing has been cut, printed or load
tested, so treat the fits as starting points.

This is the second version. The first, a small one with solid printed links,
is at [DavidWnek/rigid-chain-actuator](https://github.com/DavidWnek/rigid-chain-actuator).

## How it works

**How it locks.** Each plate is a triangle: its own two rods, and a hook for
the rod of the opposite chain half a pitch below. The hook's slot is an arc
about the plate's own upper rod, so as a link straightens out of the sprocket
the hook swings round the other chain's rod and holds it from both sides. A
link can only let go by turning, and in the column it cannot turn. Rods,
plates and hooks make a triangulated truss, which is what makes the column
stiff. Chain B's plates are the same plate turned over.

**What is on a rod.** From the middle outwards, the same on both sides: half
the sprocket bearing, a washer, four lanes one plate wide, a washer, the guide
bearing, a washer, a lock nut. Chain A's plates use the two inner lanes, with
neighbouring links alternating between them, and chain B's the two outer
lanes. The lanes a chain does not use carry a spacer sleeve, and that sleeve
is what the other chain's hooks bear on. Do the nuts up until the stack has no
slack, then back them off until the links swing freely.

**The drive.** Each axle is a longer piece of the same rod, turning in a 608
bearing in the plain half of the housing and another in the cover. On it are
a hub, the sprocket, a second hub that passes out through the drive half, and
a gear. Three lengths of M5 rod through gear, hubs and sprocket carry the
torque. The two gears mesh and keep the sprockets in step; a pinion on the
motor (NEMA 23 by default) drives one of them. This drive does not hold the
column with the motor off: at the default sizes the reduction is 4.3:1 and one
motor turn lifts 53 mm, so use a motor with a brake or a gearbox if the load
must stay up.

## The housing

The housing is printed, and everything in it goes together with one size of
short screw (M4 x 12 by default) into heat-set threaded inserts. Nothing
dovetails and there are no long through bolts.

![a body half and a cartridge plate as they print](preview/plate_housing_parts.png)

- **Two body halves.** Each is a 6 mm wall with ribs standing on it. The guide
  bearings on the ends of the rods run in the pocket between the ribs. The
  plain half holds one bearing of each axle; the hubs pass through the drive
  half. They print outer face down, ribs up, with no support.
- **Bars** between the halves set the space for the chain: two along the top
  beside the column and two along the base. Each end of a bar has inserts.
  The screws come in from outside through a deep counterbore, so a 12 mm screw
  reaches through a 26 mm rib.
- **The cover** carries the motor and the outer axle bearings. It stands on
  six posts clear of the gears, and its screws go down the posts into inserts
  in the drive half.
- **A chain cartridge on each end.** Past the body the chain runs straight on,
  turns up through half a circle and comes back above itself. The hooks face
  outwards all the way round, so the two runs sit close and a cartridge is no
  taller than the body. Each is two plates like the body halves, with their own
  bars. The bars that cross the seam hold a cartridge on: four screws into the
  body and four into the cartridge, at the top and at the base, on each side.
  Set `cartridges = false` and the chains run straight out of both ends
  instead.

To build it: press the inserts into the bar ends and into the six bosses on
the outside of the drive half. Screw the bars to the drive half and its two
cartridge plates. Lay the chains, sprockets and hubs in. Close it with the
plain half and its cartridge plates. Then fit the gears, pinion and cover.
The four seam screws on the drive side of each cartridge sit under the cover,
so the cover comes off before a cartridge does.

## Use it in OpenSCAD

Open `platechain.scad`, show the Customizer, drag `extend`, and read the
console for the column size, the parts list and any warnings. Then:

```bash
node tools/check_plate.mjs
```

```bash
tools/export_plates.sh
```

The first sweeps the column through a pitch of travel twice, once where the
links zip and once with the column down and the cartridges full, and reports
anything that collides (about two minutes). The second writes a DXF outline of
every flat part to `plates/dxf`, an STL of every part to `plates/stl`, and the
parts list to `plates/parts.txt`. Both take `-D name=value` overrides. Neither
needs OpenSCAD installed: without it they run the WebAssembly build in
`web/vendor` under Node. `node tools/preview.mjs platechain.scad out.png -D 'part="assembly"'`
draws a picture the same way.

## What it takes (default sizes)

20 links per chain, 562 mm of travel, 1009 mm long with both cartridges.

| | |
|---|---|
| Chain | 160 link plates in 6 mm sheet, 42 rods M8 x 100, 126 bearings 608, 82 sleeves 12 x 12.4, 8 short sleeves, 252 washers, 84 lock nuts |
| Cut from sheet (or print) | the link plates, 2 cap plates, the top plate, 2 sprockets, 2 gears, 4 bearing caps |
| Print | 2 body halves 327 x 243 mm, 4 cartridge plates 341 x 243 mm, the cover, 16 bars, 4 hubs, 2 axle spacers, the pinion, and the sleeves unless you buy 12 mm tube |
| Housing fasteners | 106 screws M4 x 12 and 106 heat-set inserts M4 x 8, 8 self tapping screws for the bearing caps |

The body halves and cartridge plates need a bed about 350 mm long. A larger
`tail_len` or more links makes them longer.

## Things to know

- The cartridges are a fold, not a coil. The hooks stand 65 mm off the chain
  on the outside of any bend, so a spiral would need 80 mm between turns and
  come out about 410 mm square at these sizes.
- The stored chain is pushed round the turn when the column comes down. The
  guide bearings roll in the track, but nothing has been built to show how
  freely.
- The hook jaw is cut off level with the bearings to keep the 3 inch outline.
  That leaves 5 mm behind the rod on the line of pull: fine in metal, marginal
  in printed plastic.
- Not designed yet: a drive that holds position with the motor off, an
  enclosure, and feet or a base to stand it on.

## What is in here

| Path | What |
|---|---|
| `platechain.scad` | the model: parameters at the top, then the includes |
| `lib/` | links, chain path, sprockets and gears, housing and cartridges, cap and top plate, assembly |
| `platechain.json` | Customizer presets |
| `tools/check_plate.mjs` | collision sweep (Node) |
| `tools/export_plates.sh` | exports the DXF outlines, STLs and parts list to `plates/` |
| `tools/scad.mjs`, `tools/preview.mjs` | run the vendored OpenSCAD from the command line, and draw a part to a PNG, with nothing installed but Node |
| `index.html`, `web/` | the browser designer served by GitHub Pages |
| `web/vendor/openscad/` | the official OpenSCAD WebAssembly build (GPL, see its README) |
