// ---------------------------------------------------------------------------
//  Derived dimensions shared by every module of the plate chain.
//
//  Link frame (2D):  x = toward the opposite chain,  y = along the chain.
//  Lower rod D at [0,0], upper rod U at [0,pitch].  The opposite chain's rods
//  are at x = chain_gap, half a pitch out of step: the one this link's hook
//  holds is M = [chain_gap, pitch/2].
//
//  Along the rod ("a", from the middle of the rod outwards, the same both
//  sides): half the sprocket bearing, a washer, four lanes one plate wide, a
//  washer, the guide bearing, a washer, the nut.
//    lane 0, 1 - chain A's plates, links alternating between the two
//    lane 2, 3 - chain B's plates
//  A rod of chain A carries a sleeve across lanes 2 and 3, and a rod of chain B
//  a sleeve across lanes 0 and 1: that is where the other chain's hooks land.
// ---------------------------------------------------------------------------

P   = pitch;
w   = chain_gap;
r_b = bearing_od / 2;

// along the rod
lane_w = plate_t + side_gap;
a_l0   = bearing_w / 2 + washer_t;             // inner face of lane 0
function lane_a(i) = a_l0 + i * lane_w;
a_out  = lane_a(4);                            // outer face of the last lane
a_g0   = a_out + washer_t;                     // guide bearing, inner face
a_roll = a_g0 + bearing_w;                     // guide bearing, outer face
col_w  = 2 * a_roll;                           // column width over the guide bearings
col_d  = w + bearing_od;                       // column depth over the bearings
rod_len = 5 * ceil((col_w + 2 * (washer_t + nut_h + 1)) / 5);   // cut length, rounded up to 5 mm
a_rod  = rod_len / 2;
sleeve_len = 2 * lane_w;
rod_hole = rod_d + rod_free;

// sprocket
N   = sprocket_teeth;
Rp  = P / (2 * sin(180 / N));      // pitch radius
r_seat    = r_b + seat_clear;
tooth_add = min(0.11 * P, 5);      // tooth tip above the pitch circle
R_tip     = Rp + tooth_add;
sprocket_t = min(plate_t, bearing_w - 0.8);
tilt_at_entry = 180 / N;           // lean of a link as its upper rod reaches the column

// hook: a slot about the link's own upper rod U, so that it swings straight
// round the opposite chain's rod M as the link straightens
RM      = norm([w, P / 2]);                    // U to M
phiM    = atan2(-P / 2, w);                    // direction of M seen from U
r_c     = sleeve_d / 2 + hook_clear;           // slot half width
Rj0     = RM + r_c;                            // pulling face of the outer jaw
Ro      = Rj0 + hook_t;                        // its back
phi_tip = phiM + asin(hook_rise / RM);
env_x   = w + r_b;                             // nothing reaches past the opposite chain's bearings
jaw_min = env_x - Rj0 * cos(phiM);             // metal left behind the rod on the line of pull
hook_swing = phi_tip - phiM + asin((sleeve_d / 2 + hook_t / 2 + 1) / RM);
reach   = env_x;                               // how far a plate reaches from its own rod line

// the drive
CD      = w + 2 * Rp;                          // centre distance of the two axles
gear_T  = max(12, round(CD / gear_module));    // sync gear teeth
gear_m  = CD / gear_T;                         // actual module
pin_PD  = gear_m * pinion_teeth;
reduction = gear_T / pinion_teeth;
travel_per_motor_rev = N * P / reduction;
hub_r   = min(Rp * cos(180 / N) - eye_r - 1.5, 22);   // clears the plates wrapped round the sprocket
hub_bc  = (rod_hole / 2 + hub_r) / 2 + 0.5;    // bolt circle radius
hub_n   = 3;
hub_cb_d = 2 * hub_bolt_d + 0.5;               // pocket for a bolt head or nut
hub_cb_h = hub_bolt_d + 1.5;

// housing, across (Y).  The plain side is at -Y, the drive side at +Y.
rail_a0   = a_out + 0.6;                               // inner face of each half of the housing
rail_a1   = a_rod + 0.8;                               // floor of the track pocket
side_a1   = rail_a1 + side_t;                          // outer face of each half
block_t   = side_a1 - rail_a0;                         // thickness of a half where it is solid

// housing, in the plane of the chain (X, Z).  Z = 0 is the sprocket line.
guide_h   = guide_pitches * P;
floor_z   = -Rp - reach - 3;                   // lowest thing a hook reaches
plate_x   = w / 2 + 2 * Rp + tail_len;         // half width of the main body
plate_z0  = floor_z - base_t;
r_track   = r_b + track_clear;
cart_on   = cartridges;
Rc        = cart_r;
hook_top  = -Rp + 2 * Rc + reach + 3;          // top of the hooks on a cartridge's return run
bar_top_h = 20;                                // least height of the bars along the top
plate_z1  = cart_on ? max(guide_h, hook_top + bar_top_h) : guide_h;
top_z0    = cart_on ? hook_top : plate_z1 - bar_top_h;      // underside of the top bars
xb_in     = w / 2 + r_track + 4;               // the top bars stop this far from the middle

// screws and inserts.  Every screw goes through a counterbore that leaves
// "grip" of plastic under its head, into an insert in the part behind.
grip      = screw_len - (insert_len - 2);
screw_hole = screw_d + 0.5;
seam_lap  = 44;                                // a seam bar reaches this far each side of a seam

cap_bc    = r_b + 6;                           // bearing cap screw circle
cap_r     = cap_bc + 6;
cap_screw = 3.3;                               // pilot for an M4 self tapping screw

// motor
motor_face  = motor_size == 23 ? 56.4 : 42.3;
motor_bolt  = motor_size == 23 ? 47.14 : 31;
motor_pilot = motor_size == 23 ? 38.1 : 22;
motor_screw = motor_size == 23 ? 5 : 3;
motor_len   = motor_size == 23 ? 76 : 48;
motor_ang   = 180 - motor_angle;               // direction of the motor seen from the left-hand axle
CA = [-(w / 2 + Rp), 0];                       // sprocket A centre (X, Z)
motor_pos = CA + (gear_m * gear_T + pin_PD) / 2 * [cos(motor_ang), sin(motor_ang)];

// cap and top plate (cap plate frame: chain A's top rod on the origin)
cap_top  = P / 2 + r_b + 4;                    // top edge of the cap plates above chain A's top rod
tab_w    = 12;
tab_x    = min(w / 2 - 4, 16);                 // tabs this far each side of the middle
tslot_len = 14;                                // length of screw the T slot takes below the top plate

// travel.  ext is the height of chain A's top rod above the sprocket line.
wrap_len  = Rp * 90 * PI / 180;
ext_min   = max(plate_z1 + 3 - cap_top, 1.5 * P);
ext_max   = (links_per_chain - 1) * P - wrap_len - 0.5 * P;
travel    = ext_max - ext_min;
tail_run  = links_per_chain * P - ext_min - wrap_len;   // stored chain past each sprocket, column down
ext_now   = ext_min + (animate ? (0.5 - 0.5 * cos(360 * $t)) : extend) * travel;
check_base = plate_z1 + 1.3 * P;

// chain cartridges.  Past the body the chain runs straight on for cart_run,
// turns up and back through half a circle, and returns above itself.
ret_gap   = r_track + rib;                     // the return track stops this far short of the body
store     = tail_run + P / 2 - (Rp + tail_len);          // chain to put away past the body
cart_run  = cart_on ? 5 * ceil(max(P, (store - PI * Rc + ret_gap) / 2) / 5) : 0;
Lst       = Rp + tail_len + cart_run;          // straight run from under the sprocket to the turn
x_turn    = CA[0] - Lst;
cart_len  = cart_run + Rc + reach + 3 + rib;
cart_x1   = plate_x + cart_len;                // far end of a cartridge from the middle

// ---- splitting for the printer bed ------------------------------------------
// Each side of the housing is one long wall, cut into a middle piece that
// holds both axles and equal pieces out to each end.  A piece lies on the bed
// with its height along one side, so the bed's other side limits its length.
// A wall taller than the bed is also cut along its length, at z_s, in the
// clear band between the chain's tracks and the top bars.  Straps on the
// outside join the two.
plate_h   = plate_z1 - plate_z0;
bed_max   = max(bed_x, bed_y);
split_h   = plate_h > bed_max;
band_lo   = max(hub_r + 1.5 + rib, cart_on ? -Rp + 2 * Rc + r_track + rib : 0);
band_h    = 12;                                // the wall is solid this far each side of the cut
z_s       = (band_lo + top_z0) / 2;
piece_h   = split_h ? z_s - plate_z0 : plate_h;                // height of the tallest piece
max_len   = max(piece_h <= bed_y ? bed_x : 0, piece_h <= bed_x ? bed_y : 0);
bed_len   = max_len > 0 ? max_len : bed_max;
strap_t   = grip;
strap_w   = 40;
strap_h   = 2 * band_h + 10;

// across the machine again, now that the straps are known
gear_gap  = split_h ? strap_t + screw_d + 1.5 : 2;      // room for the straps and their screw heads
gear_a0   = side_a1 + gear_gap;                        // gear, face toward the housing
cover_a0  = gear_a0 + gear_w + hub_bolt_d + 2.5;       // cover, inner face (room for the hub bolts' nuts)
cover_a1  = cover_a0 + side_t;
brg_plain = side_a1 - bearing_w;                       // axle bearing in the plain plate: its inner face (a, on -Y)
brg_cover = cover_a1 - bearing_w;                      // axle bearing in the cover: its inner face
hub_plain_len = brg_plain - sprocket_t / 2;            // sprocket to the plain bearing
hub_drive_len = gear_a0 - sprocket_t / 2;              // sprocket to the gear
axle_spacer   = brg_cover - (gear_a0 + gear_w);        // gear to the cover bearing
axle_len  = 5 * ceil((side_a1 + cover_a1 + 2 * (washer_t + nut_h + 1)) / 5);
hub_bolt_len = hub_plain_len - hub_cb_h + sprocket_t + hub_drive_len + gear_w;   // under the head to the far face of the gear

end_x     = cart_on ? cart_x1 : plate_x;       // end of the machine from the middle
x_c_min   = -CA[0] + hub_r + 1.5 + rib + 2;    // the middle piece must reach past the axles
split_body = 2 * end_x > bed_len;
wing_min  = 60;                                // shortest end piece a seam bar can hold
x_c       = split_body ? max(x_c_min, min(floor(bed_len / 2), end_x - wing_min)) : end_x;    // half width of the middle piece
wing_len  = end_x - x_c;
wing_n    = wing_len > 1 ? ceil(wing_len / bed_len) : 0;
wing_piece = wing_n > 0 ? wing_len / wing_n : 0;
seams     = [for (k = [0:1:wing_n - 1]) x_c + k * wing_piece];          // distance of each seam from the middle
function piece_x(i) = i == 0 ? [-x_c, x_c] : [-(x_c + i * wing_piece), -(x_c + (i - 1) * wing_piece)];

// ---- bars between the two walls ---------------------------------------------
// [x0, x1, z0, z1, screws at x, key, has end cap inserts, foot at x or false], left-hand side.
// A bar centred on every seam holds the two pieces of wall together; plain
// bars fill the rest of the top and the base.
bar_chunk = min(160, max(bed_x, bed_y));
function spread(x0, x1, n) = [for (i = [0:n - 1]) x0 + 12 + i * (x1 - x0 - 24) / (n - 1)];
function screws_n(x0, x1) = max(2, ceil((x1 - x0 - 24) / 90) + 1);
function seam_xs(x) = [x - 32, x - 12, x + 12, x + 32];
seam_tight = wing_piece - 2 * seam_lap < 40;   // no room for a plain bar between two seam bars
function lap_out(k) = k < wing_n - 1 ? (seam_tight ? wing_piece / 2 : seam_lap)
                                     : (wing_piece - seam_lap < 40 ? wing_piece : seam_lap);
function lap_in(k, inner) = k > 0 ? (seam_tight ? wing_piece / 2 : seam_lap)
                                  : (x_c - seam_lap - inner < 30 ? x_c - inner : seam_lap);
function chunks(a, b) = let (n = ceil((b - a) / bar_chunk)) [for (i = [0:n - 1]) [a + i * (b - a) / n, a + (i + 1) * (b - a) / n]];
function plain_bars(a, b) = b - a < 24 ? [] : [for (c = chunks(a, b)) [c[0], c[1], spread(c[0], c[1], screws_n(c[0], c[1]))]];
// one row of bars from the end of the machine in to "inner" from the middle
function bar_row(inner) = wing_n == 0 ? plain_bars(-end_x, -inner) : concat(
    lap_out(wing_n - 1) < wing_piece ? plain_bars(-end_x, -(seams[wing_n - 1] + seam_lap)) : [],
    [for (k = [wing_n - 1:-1:0]) each concat(
        [[-(seams[k] + lap_out(k)), -(seams[k] - lap_in(k, inner)), seam_xs(-seams[k])]],
        k > 0 && !seam_tight ? plain_bars(-(seams[k] - seam_lap), -(seams[k - 1] + seam_lap)) : [])],
    lap_in(0, inner) == seam_lap ? plain_bars(-(x_c - seam_lap), -inner) : []);
function bar_key(tag, b, cap, foot) = str(tag, round(10 * (b[1] - b[0])), [for (x = b[2]) round(10 * (x - b[0]))], cap ? "c" : "", is_num(foot) ? "f" : "");
function with_extras(tag, row, z0, z1, feet) = [for (i = [0:len(row) - 1]) let (
        b = row[i],
        cap = cart_on && enclosure && i == 0,
        foot = feet && (i == 0 || i == len(row) - 1) ? (i == 0 && cap ? b[2][1] : b[2][0]) : false)
    [b[0], b[1], z0, z1, b[2], bar_key(tag, b, cap, foot), cap, foot]];
bars_left = concat(with_extras("top", bar_row(xb_in), top_z0, plate_z1, false),
                   with_extras("base", bar_row(1), plate_z0, floor_z, feet));
bar_keys  = [for (b = bars_left) b[5]];
bar_types = [for (i = [0:len(bars_left) - 1]) if (len([for (j = [0:1:i - 1]) if (bar_keys[j] == bar_keys[i]) 1]) == 0) i];
function bar_count(i) = 2 * len([for (k = bar_keys) if (k == bar_keys[i]) 1]);
bar_screws_n = 4 * len([for (b = bars_left) each b[4]]);       // both ends, both sides of the machine

// the base: feet across the machine, screwed up into the base bars
foot_xs   = [for (b = bars_left) if (is_num(b[7])) b[7]];
foot_t    = grip + 5;
foot_w    = 30;
foot_y    = (cover_a1 - side_a1) / 2;          // middle of the machine, front to back
foot_sy   = 12;                                // its two screws are this far each side of the chain's middle
// end caps close the ends of the cartridges
cap_on    = cart_on && enclosure;
end_t     = grip;
end_sy    = 15;

// the cover stands off the drive wall on posts, clear of the gears.  When it
// is too long for the bed it is made as two halves that meet between the axles.
post_h    = cover_a0 - side_a1;
post_d    = screw_head_d + 5;
gear_tip  = gear_m * (gear_T + 2) / 2;
cover_z0  = max(plate_z0, -(gear_tip + post_d + rib));         // the cover stops below the gears
cover_low = max(gear_tip + post_d + rib, motor_pos[1] + motor_face / 2 + post_d + rib);
cover_z1  = plate_z1 - cover_z0 <= bed_max ? plate_z1 : min(plate_z1, cover_low);   // and, if it must, just above them
cover_h   = cover_z1 - cover_z0;
cover_len = max(cover_h <= bed_y ? bed_x : 0, cover_h <= bed_x ? bed_y : 0);
cover_split = 2 * plate_x > cover_len;
post_x    = min(x_c, plate_x) - 22;
post_cx   = (w / 2 - r_track) / 2;
post_pos  = concat(
    [for (sx = [-1, 1]) each [[sx * post_x, cover_z1 - rib], [sx * post_x, cover_z0 + rib]]],
    cover_split ? [for (sx = [-1, 1]) each [[sx * post_cx, cover_z1 - rib], [sx * 25, cover_z0 + rib]]]
                : [[0, cover_z1 - rib], [0, cover_z0 + rib]]);
guard_t   = 2.4;                               // wall round the gears

// straps across the lengthwise cut: x of each on the left-hand end of a wall
strap_xs  = !split_h ? [] : concat([-(xb_in + x_c) / 2],
    [for (i = [1:1:wing_n]) each (wing_piece < 110 ? [(piece_x(i)[0] + piece_x(i)[1]) / 2]
                                                  : [piece_x(i)[0] + 30, piece_x(i)[1] - 30])]);
straps_n  = 4 * len(strap_xs);
function strap_holes(x) = [for (sx = [-1, 1]) for (sz = [-1, 1]) [x + sx * 11, z_s + sz * (band_h - 5)]];
foot_l    = min(foot_len, bed_max);
screws_total = bar_screws_n + len(post_pos) + 4 * len(foot_xs) + (cap_on ? 8 : 0) + 4 * straps_n;

// counts
rods_n     = 2 * (links_per_chain + 1);
plates_n   = 8 * links_per_chain;
bearings_n = 3 * rods_n + 4;

function r1(x) = round(x * 10) / 10;
function r2(x) = round(x * 100) / 100;

module pc_report() {
    echo(str("pitch=", P, " check_base=", check_base, " ext_min=", ext_min));
    echo("=== PLATE ZIP CHAIN ===");
    echo(str("column: ", r1(col_d), " x ", r1(col_w), " mm over the bearings (", r2(col_d / 25.4), " x ", r2(col_w / 25.4), " in)"));
    echo(str("travel: ", round(travel), " mm, top rod from ", round(ext_min), " to ", round(ext_max), " mm above the sprocket line; top plate ", round(ext_min + cap_top - plate_z0), " to ", round(ext_max + cap_top - plate_z0), " mm above the base"));
    echo(str("chain: 2 x ", links_per_chain, " links, ", plates_n, " link plates (all the same outline, ", plate_t, " mm sheet), ", rods_n, " rods M", rod_d, " x ", rod_len, " mm"));
    echo(str("on the rods: ", bearings_n - 4, " bearings ", bearing_od, " x ", rod_d, " x ", bearing_w, " (3 per rod), ", 2 * rods_n - 2, " sleeves ", sleeve_d, " x ", r1(sleeve_len), " mm, 8 short sleeves ", sleeve_d, " x ", r1(lane_w), " mm, ", 6 * rods_n, " washers, ", 2 * rods_n, " lock nuts"));
    echo(str("cap: 2 cap plates and the top plate, 2 screws M", top_screw_d, " x ", plate_t + tslot_len - 2, " with square or hex nuts"));
    echo(str("sprocket: ", N, " teeth, pitch radius ", r1(Rp), " mm, ", sprocket_t, " mm thick; axles ", r1(CD), " mm apart"));
    echo(str("axles: 2 rods M", rod_d, " x ", axle_len, " mm, 4 bearings, 4 bearing caps, 2 spacers ", sleeve_d, " x ", r1(axle_spacer), " mm; hubs ", r1(2 * hub_r), " mm across, ", r1(hub_plain_len), " and ", r1(hub_drive_len), " mm long; ", 2 * hub_n, " lengths of M", hub_bolt_d, " threaded rod x ", 5 * ceil((hub_bolt_len + hub_bolt_d) / 5), " mm, ", 4 * hub_n, " nuts"));
    echo(str("gears: 2 x ", gear_T, "T, module ", r2(gear_m), ", and a ", pinion_teeth, "T pinion; reduction ", r2(reduction), ":1; one motor turn lifts ", r1(travel_per_motor_rev), " mm"));
    echo(str("bed: ", bed_x, " x ", bed_y, " mm; the largest piece of wall is ", ceil(max(2 * x_c, wing_piece)), " x ", ceil(piece_h), " mm"));
    echo(str("housing: 2 walls ", ceil(2 * end_x), " x ", ceil(plate_h), " mm, each printed as ", (split_h ? 2 : 1) * (1 + 2 * wing_n), (split_h ? 2 : 1) * (1 + 2 * wing_n) == 1 ? " piece (" : " pieces (a middle ", ceil(2 * x_c), " mm long", wing_n > 0 ? str(" and ", 2 * wing_n, " of ", ceil(wing_piece), " mm") : "", split_h ? str(", each cut in two ", round(z_s - plate_z0), " mm up and joined by ", straps_n, " straps") : "", "); ", r1(block_t), " mm thick at the ribs and ", side_t, " mm between them; ", ceil(side_a1 + cover_a1), " mm deep"));
    echo(str("cover: ", cover_split ? "2 halves" : "1 piece", " on ", len(post_pos), " posts, with a wall round the gears"));
    if (cart_on)
        echo(str("cartridges: each end holds ", round(2 * cart_run - ret_gap + PI * Rc), " mm of chain, folded back over itself; the machine is ", ceil(2 * end_x + (cap_on ? 2 * end_t : 0)), " mm long"));
    else
        echo(str("stored chain: with the column down ", round(tail_run), " mm of each chain lies past its sprocket, ", round(max(0, tail_run - Rp - tail_len)), " mm of it outside the housing"));
    echo(str("bars: ", len(bars_left) * 2, " printed bars ", r1(2 * rail_a0), " mm long between the walls, in ", len(bar_types), " kinds; one centred on every seam joins the pieces of wall"));
    echo(str("bar kinds: ", [for (k = [0:len(bar_types) - 1]) let (b = bars_left[bar_types[k]]) str(k + 1, " = ", b[2] > 0 ? "top " : "base ", round(b[1] - b[0]), " mm x ", bar_count(bar_types[k]))]));
    if (feet)
        echo(str("base: ", 2 * len(foot_xs), " feet ", foot_l, " x ", foot_w, " x ", foot_t, " mm across the machine, each with two holes for screwing it down"));
    if (cap_on)
        echo("enclosure: an end cap on each cartridge and the wall round the gears; the walls, bars and cover close the rest");
    echo(str("screws: ", screws_total, " screws M", screw_d, " x ", screw_len, " and ", screws_total, " heat-set inserts M", screw_d, " x ", insert_len, " (", bar_screws_n, " in the bars, ", len(post_pos), " under the cover", feet ? str(", ", 4 * len(foot_xs), " in the feet") : "", cap_on ? ", 8 in the end caps" : "", split_h ? str(", ", 4 * straps_n, " in the straps") : "", "); 8 self tapping screws for the bearing caps"));
    echo(str("hook: needs about ", r1(hook_swing), " deg of link swing; links enter at ", r1(tilt_at_entry), " deg; ", r1(jaw_min), " mm of jaw behind the rod"));
    if (hook_swing > tilt_at_entry - 2)
        echo("WARNING: the hook is too long for this sprocket. Lower hook_rise or hook_t, or use fewer sprocket teeth.");
    if (jaw_min < 3.5)
        echo(str("WARNING: only ", r1(jaw_min), " mm of jaw is left behind the rod, because the hook is cut off level with the bearings. Use a smaller sleeve_d or a larger bearing."));
    if (eye_r > r_b - 0.3)
        echo("WARNING: the plates are as wide as the bearings, so they will rub in the tracks. Lower eye_r.");
    if (eye_r - rod_hole / 2 < 4)
        echo("WARNING: less than 4 mm of plate round the rod. Raise eye_r.");
    if (hub_r < rod_hole / 2 + 2 * hub_bolt_d + 2)
        echo("WARNING: no room for the hub bolts inside the chain wrapped round the sprocket. Use more sprocket teeth or a smaller hub_bolt_d.");
    if (w - r_b - eye_r < r_c + 2)
        echo("WARNING: the two chains are too close for the hooks. Raise chain_gap.");
    if (axle_spacer < 0)
        echo("WARNING: the cover bearing runs into the gear. Raise side_t or gear_w.");
    if (abs(motor_pos[0]) + motor_face / 2 > plate_x || motor_pos[1] + motor_face / 2 > plate_z1 || motor_pos[1] - motor_face / 2 < plate_z0)
        echo("WARNING: the motor hangs over the edge of the cover. Change motor_angle, tail_len or guide_pitches.");
    if (grip < 3)
        echo("WARNING: less than 3 mm of plastic under the screw heads. Use a longer screw or a shorter insert.");
    if (grip > block_t - 2 || grip > side_t + post_h - 2)
        echo("WARNING: the screws are too long for the parts they go through. Lower screw_len.");
    if (insert_len + 2 > block_t || insert_d + 6 > min(base_t, plate_z1 - top_z0))
        echo("WARNING: the bars are too thin for the inserts. Raise base_t or use a smaller insert.");
    if (cart_on && 2 * Rc < 1.15 * P)
        echo("WARNING: the turn in the cartridges is too tight for this pitch. Raise cart_r.");
    if (cart_on && Rc < r_track + 4)
        echo("WARNING: no room for a wall between the two runs in the cartridges. Raise cart_r.");
    if (max_len == 0)
        echo(str("WARNING: even cut in two, the walls are ", ceil(piece_h), " mm high, more than either side of the bed. Lower guide_pitches or base_t, or set a larger bed."));
    if (split_h && top_z0 - band_lo < 2 * band_h + 4)
        echo("WARNING: no clear band to cut the walls along. Raise guide_pitches or set a larger bed.");
    if (cover_len == 0)
        echo(str("WARNING: the cover is ", ceil(cover_h), " mm high, more than either side of the bed."));
    if (foot_l < foot_len)
        echo(str("WARNING: the feet are shortened to ", foot_l, " mm to fit the bed."));
    if (split_body && bed_len / 2 < x_c_min)
        echo(str("WARNING: the middle piece of each wall cannot be shorter than ", ceil(2 * x_c_min), " mm, which is longer than the bed."));
    if (cover_split && plate_x > cover_len && cover_len > 0)
        echo("WARNING: half the cover is longer than the bed. Lower tail_len.");
    if (wing_n > 0 && wing_piece < 40)
        echo("WARNING: the end pieces of the walls are too short to join. Raise tail_len or turn the cartridges on.");
    if (x_c - seam_lap < xb_in && wing_n > 0)
        echo("WARNING: the first seam is too close to the column for its bar. Set a larger bed.");
    if (cover_split && post_cx < post_d / 2 + 0.3)
        echo("WARNING: no room between the two halves of the column track for the cover's middle posts. Raise chain_gap.");
    if (top_z0 < R_tip + 3)
        echo("WARNING: the top bars would touch the sprockets. Raise guide_pitches.");
    if (travel <= 0)
        echo("WARNING: not enough links for any travel.");
}
