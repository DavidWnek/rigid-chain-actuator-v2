// ============================================================================
//  PLATE ZIP CHAIN ACTUATOR  -  flat plates on threaded rod
//
//  A zip chain (rigid chain) actuator with a column about 3 x 3 inches,
//  built the way a roller chain is: every link is four flat plates strung
//  on threaded rod, held with nuts.  Standard 608 skate bearings are the
//  rollers: one in the middle of each rod for the sprocket, one at each end to
//  run in the housing's tracks.
//
//  Each link plate carries a hook.  As a link straightens out of the sprocket
//  the hook swings round the rod of the opposite chain half a pitch below, and
//  holds it in a slot.  Chains, rods and hooks then make a pin jointed truss.
//
//  The chain's plates, sprockets and gears are flat outlines: cut them from
//  sheet (parts "dxf_...") or print them lying down (parts "plate_...").  The
//  housing is printed, and goes together with short screws into heat-set
//  threaded inserts.  A cartridge screwed to each end folds the stored chain
//  back over itself.
//
//  HOW TO USE
//    1. Open this file in OpenSCAD and show the Customizer.
//    2. Leave "part" on "assembly" and drag "extend" to watch it zip.
//    3. Set your sizes and read the console for the size of the column, the
//       bill of materials and any warnings.
//    4. Export the parts:  tools/export_plates.sh
//
//  All dimensions are millimetres.
// ============================================================================

/* [View] */
// What to show or export
part = "assembly"; // [assembly, zip_detail, link_pair, rod_stack, housing_parts, check_fit, none, plate_link, plate_sleeve, plate_sleeve_short, plate_cap, plate_top, plate_sprocket, plate_hub_plain, plate_hub_drive, plate_axle_spacer, plate_gear, plate_pinion, plate_bearing_cap, plate_body_plain, plate_body_drive, plate_body_plain_top, plate_body_drive_top, plate_wing, plate_wing_mirror, plate_wing_top, plate_wing_mirror_top, plate_cover, plate_cover_right, plate_bar, plate_end_cap, plate_end_cap_top, plate_strap, plate_foot, dxf_link, dxf_cap, dxf_top, dxf_sprocket, dxf_gear, dxf_bearing_cap]
// Which one to export, for the parts that come in several kinds: plate_wing... and plate_bar
which = 1; // [1:1:40]
// Column extension, 0 = fully down, 1 = fully up
extend = 0.5; // [0:0.01:1]
// Drive "extend" from the animation clock instead (View > Animate)
animate = false;
// Hide the near half of the housing so the chain path is visible
cutaway = true;

/* [Travel] */
// Links in EACH chain. Travel is roughly (links - 6) x pitch.
links_per_chain = 20; // [8:1:120]

/* [Chain] */
// Rod to rod distance along a chain (38.1 = 1.5 inch)
pitch = 38.1; // [30:0.1:80]
// Distance between the rod lines of the two chains. The column is this plus one bearing across.
chain_gap = 54; // [40:0.5:120]
// Thickness of the link plates (the sheet you cut them from)
plate_t = 6; // [3:0.1:12]
// Radius of a link plate round each rod. Keep it under the bearing's radius so the rollers, not the plates, touch the tracks.
eye_r = 10.5; // [7:0.25:20]
// Threaded rod diameter (M8 fits a 608 bearing)
rod_d = 8; // [5:0.1:12]
// Outside diameter of the spacer sleeves on the rods. The other chain's hooks bear on these. 12 matches the inner ring of a 608.
sleeve_d = 12; // [9:0.5:18]

/* [Bearing and hardware] */
// Bearing outside diameter (608 is 22)
bearing_od = 22; // [10:0.5:40]
// Bearing width (608 is 7)
bearing_w = 7; // [4:0.5:14]
// Thickness of the washers each side of a bearing
washer_t = 1.6; // [0.5:0.1:3]
// Washer outside diameter
washer_d = 16; // [10:0.5:24]
// Height of the nuts on the rod ends (a nyloc M8 is 8, a plain one 6.5)
nut_h = 8; // [4:0.5:10]
// Nut size across the flats
nut_af = 13; // [8:0.5:19]

/* [Hook] */
// Thickness of the hook's outer jaw and of the wall under its seat
hook_t = 6; // [3:0.25:12]
// How far the jaw reaches past the middle of the rod it holds
hook_rise = 5; // [2:0.5:12]
// Clearance between the hook's slot and the sleeve, on the radius
hook_clear = 0.4; // [0.1:0.05:1]

/* [Drive] */
// Teeth on each chain sprocket (6 is compact, 8 runs smoother)
sprocket_teeth = 6; // [5:1:12]
// Target module (tooth size) for the two gears that keep the sprockets in step
gear_module = 2.5; // [1.5:0.25:5]
// Width of the gears and the pinion
gear_w = 8; // [5:1:20]
// Teeth on the motor pinion
pinion_teeth = 12; // [9:1:24]
// Motor frame
motor_size = 23; // [17:NEMA 17, 23:NEMA 23]
// Motor shaft diameter (NEMA 23 is usually 6.35 or 8, NEMA 17 is 5)
motor_shaft_d = 6.35; // [4:0.05:14]
// Flat on the motor shaft, measured from the flat to the far side (0 = round)
motor_shaft_flat = 5.85; // [0:0.05:14]
// Where the motor sits round the left-hand gear, in degrees up from straight out to the left
motor_angle = 60; // [-90:5:90]
// Bolts that tie each sprocket, its hubs and its gear together
hub_bolt_d = 5; // [3:0.5:8]

/* [Housing] */
// Thickness of the wall behind the chain tracks, and of the cover
side_t = 6; // [4:0.5:15]
// Width of the full-thickness rib each side of a track, and round the edge of each printed plate
rib = 8; // [5:0.5:20]
// How many pitches of zipped column the housing grips above the sprockets
guide_pitches = 3; // [1.5:0.25:6]
// Length of chain track on each side inside the main body
tail_len = 60; // [20:5:400]
// Height of the base bars under the chain
base_t = 22; // [16:1:60]

/* [Chain cartridges] */
// A cartridge screwed to each end of the body folds the stored chain back over itself. Off: the chains run straight out of both ends.
cartridges = true;
// Radius of the turn inside a cartridge
cart_r = 30; // [24:1:80]

/* [Base and enclosure] */
// Feet across the machine to stand it on
feet = true;
// Length of each foot, front to back
foot_len = 240; // [120:10:500]
// Close the machine in: an end cap on each cartridge and a wall round the gears
enclosure = true;

/* [Printer] */
// Bed size. Any printed part longer than the bed is made in pieces that screw together.
bed_x = 256; // [150:1:1000]
bed_y = 256; // [150:1:1000]

/* [Screws and inserts] */
// Screw that holds the housing together (4 = M4)
screw_d = 4; // [3:0.5:6]
// Length of those screws, under the head
screw_len = 12; // [8:1:25]
// Diameter of the pocket for the screw's head
screw_head_d = 7.6; // [5:0.1:12]
// Diameter of the hole a heat-set threaded insert is pressed into
insert_d = 5.6; // [3.5:0.1:9]
// Length of the insert
insert_len = 8; // [4:0.5:14]

/* [Top] */
// Side of the square top plate
top_size = 100; // [60:5:300]
// Diameter of the four mounting holes in the top plate
top_hole_d = 5.5; // [3:0.1:10]
// Screw that holds the top plate down into each cap plate
top_screw_d = 4; // [3:0.5:6]

/* [Fits] */
// Extra on the holes the rods pass through
rod_free = 0.4; // [0.1:0.05:1]
// Room left beside each plate along the rod
side_gap = 0.2; // [0.05:0.05:0.6]
// Clearance of the sprocket seat round the bearing
seat_clear = 0.7; // [0.2:0.05:1.5]
// Clearance between a guide bearing and each wall of its track
track_clear = 0.3; // [0.1:0.05:1]
// General sliding or slip fit
fit = 0.2; // [0.05:0.01:0.5]

/* [Hidden] */
$fa = 4;
$fs = 0.5;
eps = 0.01;

include <lib/pc_derived.scad>
include <lib/pc_link.scad>
include <lib/pc_drive.scad>
include <lib/pc_path.scad>
include <lib/pc_housing.scad>
include <lib/pc_cap.scad>
include <lib/pc_parts.scad>

pc_main();
