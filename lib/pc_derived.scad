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
gear_gap  = 2;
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
lap       = cart_on ? seam_lap : 0;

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

// bars between the two halves: [x0, x1, z0, z1, screws at x, name], left-hand side
function spread(x0, x1, n) = [for (i = [0:n - 1]) x0 + 12 + i * (x1 - x0 - 24) / (n - 1)];
function screws_n(x0, x1) = max(2, ceil((x1 - x0 - 24) / 90) + 1);
function seam_xs(x) = [x - 32, x - 12, x + 12, x + 32];
cart_bar_n   = cart_on ? ceil((cart_len - lap) / 160) : 0;
cart_bar_len = cart_on ? (cart_len - lap) / cart_bar_n : 0;
bars_left = concat(
    [[-(plate_x - lap), -xb_in, top_z0, plate_z1, spread(-(plate_x - lap), -xb_in, 2), "body_top"],
     [-(plate_x - lap), -1, plate_z0, floor_z, spread(-(plate_x - lap), -1, screws_n(-(plate_x - lap), -1)), "body_floor"]],
    cart_on ? [[-plate_x - lap, -plate_x + lap, top_z0, plate_z1, seam_xs(-plate_x), "seam_top"],
               [-plate_x - lap, -plate_x + lap, plate_z0, floor_z, seam_xs(-plate_x), "seam_floor"]] : [],
    [for (i = [0:1:cart_bar_n - 1]) let (x0 = -cart_x1 + i * cart_bar_len, x1 = x0 + cart_bar_len)
        each [[x0, x1, top_z0, plate_z1, spread(x0, x1, screws_n(x0, x1)), "cart_top"],
              [x0, x1, plate_z0, floor_z, spread(x0, x1, screws_n(x0, x1)), "cart_floor"]]]);
function bar_named(name) = [for (b = bars_left) if (b[5] == name) b][0];
bar_screws_n = 4 * len([for (b = bars_left) each b[4]]);       // both ends, both sides of the machine

// the cover stands off the drive half on posts, clear of the gears
post_h    = cover_a0 - side_a1;
post_d    = screw_head_d + 5;
bt = bar_named("body_top"); bf = bar_named("body_floor");
post_left = [[(bt[4][0] + bt[4][1]) / 2, plate_z1 - rib], [(bf[4][0] + bf[4][1]) / 2, plate_z0 + rib]];
post_pos  = concat([[0, plate_z1 - rib], [0, plate_z0 + rib]], post_left, [for (p = post_left) [-p[0], p[1]]]);
screws_total = bar_screws_n + len(post_pos);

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
    echo(str("housing: 2 printed halves ", ceil(2 * plate_x), " x ", ceil(plate_z1 - plate_z0), " mm, ", r1(block_t), " mm thick at the ribs and ", side_t, " mm between them; a cover on ", len(post_pos), " posts; ", ceil(side_a1 + cover_a1), " mm deep"));
    if (cart_on)
        echo(str("cartridges: 4 printed plates ", ceil(cart_len), " x ", ceil(plate_z1 - plate_z0), " mm (2 as drawn, 2 mirrored); each holds ", round(2 * cart_run - ret_gap + PI * Rc), " mm of chain; the machine is ", ceil(2 * cart_x1), " mm long"));
    else
        echo(str("stored chain: with the column down ", round(tail_run), " mm of each chain lies past its sprocket, ", round(max(0, tail_run - Rp - tail_len)), " mm of it outside the housing"));
    echo(str("bars: ", len(bars_left) * 2, " printed bars ", r1(2 * rail_a0), " mm long hold the halves apart", cart_on ? ", and the four across the seams hold the cartridges on" : ""));
    echo(str("screws: ", screws_total, " screws M", screw_d, " x ", screw_len, " and ", screws_total, " heat-set inserts M", screw_d, " x ", insert_len, " (", bar_screws_n, " in the bars, ", len(post_pos), " under the cover); 8 self tapping screws for the bearing caps"));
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
    if (plate_x - lap - xb_in < 30)
        echo("WARNING: the top bars of the body are too short. Raise tail_len.");
    if (top_z0 < R_tip + 3)
        echo("WARNING: the top bars would touch the sprockets. Raise guide_pitches.");
    if (travel <= 0)
        echo("WARNING: not enough links for any travel.");
}
