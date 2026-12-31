// ---------------------------------------------------------------------------
//  Housing: printed parts, held together with short screws into heat-set
//  threaded inserts.  Nothing dovetails and no screw is longer than screw_len.
//
//  From the plain side (-Y) to the drive side (+Y):
//    plain half   - a wall with ribs standing on it.  The guide bearings on
//                   the ends of the chain's rods run in a pocket between the
//                   ribs.  Holds one bearing of each axle.
//    (the chain, and the bars)
//    drive half   - the same, with a hole for each hub to pass through
//    (the gears)
//    cover        - stands on posts; holds the other bearing of each axle, and
//                   the motor
//  Bars between the two halves set the space for the chain.  Each end of a
//  bar has inserts; the screws come in through the halves from outside.
//
//  A chain cartridge on each end of the body is two more plates of the same
//  kind.  The bars that cross a seam are what hold a cartridge on: four
//  screws into the body, four into the cartridge, on each side.
//
//  The halves and cartridge plates are modelled the way they print: outer
//  face on the bed (Z = 0), ribs up.
// ---------------------------------------------------------------------------

module round_rect(x0, x1, z0, z1, r = 6) {
    translate([x0 + r, z0 + r]) offset(r = r) square([x1 - x0 - 2 * r, z1 - z0 - 2 * r]);
}
module outline_2d() { round_rect(-plate_x, plate_x, plate_z0, plate_z1); }
module cart_outline_2d() { round_rect(-cart_x1, -plate_x, plate_z0, plate_z1); }
module at_axles() { for (sx = [-1, 1]) translate([sx * CA[0], 0]) children(); }
module rim_2d() { difference() { children(); offset(delta = -rib) children(); } }
module both_ends() { children(); mirror([1, 0]) children(); }

// the path of the rods through the body, r each side
module track_2d(r) {
    for (sx = [-1, 1]) scale([sx, 1]) {
        translate([-w / 2 - r, -eps]) square([2 * r, plate_z1 + 1]);
        translate(CA) ring_sector(Rp - r, Rp + r, -90, 0);
        translate([-plate_x - 1, -Rp - r]) square([plate_x + 1 + CA[0] + eps, 2 * r]);
    }
}
// and through the left-hand cartridge: out, round the turn, and back
module cart_track_2d(r) {
    translate([x_turn - eps, -Rp - r]) square([cart_run + 1, 2 * r]);
    translate([x_turn, -Rp + Rc]) ring_sector(Rc - r, Rc + r, 90, 270);
    translate([x_turn - eps, -Rp + 2 * Rc - r]) square([cart_run - ret_gap, 2 * r]);
    translate([x_turn + cart_run - ret_gap, -Rp + 2 * Rc]) circle(r = r);
}

// where the bars touch a half (both ends of the machine)
module bar_feet_2d() { both_ends() for (b = bars_left) translate([b[0], b[2]]) square([b[1] - b[0], b[3] - b[2]]); }
module bar_screws() { both_ends() for (b = bars_left) for (x = b[4]) translate([x, (b[2] + b[3]) / 2]) children(); }

// a screw from the outer face (Z = 0) of something t thick
module screw_bore(t) {
    translate([0, 0, -1]) cylinder(d = screw_hole, h = t + 2);
    translate([0, 0, -1]) cylinder(d = screw_head_d, h = t - grip + 1);
}
module insert_bore() { translate([0, 0, -1]) cylinder(d = insert_d, h = insert_len + 2); }

// A half or a cartridge plate: a wall side_t thick, full thickness where
// "thick" says, less the track pocket and the screws for the bars.
module ribbed(t = block_t) {
    // children: 0 outline, 1 thick, 2 track
    difference() {
        union() {
            linear_extrude(side_t) children(0);
            linear_extrude(t) intersection() { children(0); children(1); }
        }
        translate([0, 0, side_t]) linear_extrude(t) children(2);
        intersection() {
            bar_screws() screw_bore(t);
            translate([0, 0, -2]) linear_extrude(t + 4) children(0);
        }
    }
}

module body_thick_2d(drive) {
    offset(r = rib) track_2d(r_track);
    rim_2d() outline_2d();
    bar_feet_2d();
    at_axles() circle(r = hub_r + 1.5 + rib);
    if (drive) for (p = post_pos) translate(p) circle(d = insert_d + 8);
}
module body(drive) {
    difference() {
        ribbed() { outline_2d(); body_thick_2d(drive); track_2d(r_track); }
        at_axles() {
            // the hub runs through the ribs; on the plain side a bearing sits in the wall
            translate([0, 0, drive ? -1 : side_t]) cylinder(r = hub_r + 1.5, h = block_t + 2);
            if (!drive) translate([0, 0, -1]) {
                cylinder(d = bearing_od + 0.1, h = side_t + 2);
                linear_extrude(side_t + 2) cap_pilots_2d();
            }
        }
        if (drive) for (p = post_pos) translate(p) insert_bore();
    }
}

module cart_thick_2d() {
    offset(r = rib) cart_track_2d(r_track);
    rim_2d() cart_outline_2d();
    bar_feet_2d();
}
// the cartridge plate on the left-hand end of the drive half
module cartridge() {
    ribbed() { cart_outline_2d(); cart_thick_2d(); cart_track_2d(r_track); }
}

// a bar, lying the way it prints: length along X, inserts in the top and bottom faces
module bar(b) {
    L = b[1] - b[0]; h = b[3] - b[2]; wd = 2 * rail_a0;
    difference() {
        cube([L, h, wd]);
        for (x = b[4]) translate([x - b[0], h / 2, 0]) {
            insert_bore();
            translate([0, 0, wd]) mirror([0, 0, 1]) insert_bore();
        }
    }
}

module motor_holes_2d() {
    translate(motor_pos) {
        circle(d = motor_pilot + 0.5);
        for (sx = [-1, 1]) for (sz = [-1, 1]) translate([sx * motor_bolt / 2, sz * motor_bolt / 2]) circle(d = motor_screw + 0.5);
    }
}
// the cover, outer face on the bed, posts up
module cover() {
    t = side_t + post_h;
    difference() {
        union() {
            linear_extrude(side_t) outline_2d();
            for (p = post_pos) translate(p) cylinder(d = post_d, h = t);
        }
        translate([0, 0, -1]) linear_extrude(side_t + 2) {
            at_axles() { circle(d = bearing_od + 0.1); cap_pilots_2d(); }
            motor_holes_2d();
        }
        for (p = post_pos) translate(p) screw_bore(t);
    }
}

// a flat shape drawn in (X, Z), stood up to fill Y from y0 to y1
module slab(y0, y1) { translate([0, y1, 0]) rotate([90, 0, 0]) linear_extrude(y1 - y0) children(); }

// ---- where they go ----------------------------------------------------------
// stand a printed plate up on the drive side: its outer face at Y = y1, ribs toward -Y
module stand_up(y1) { translate([0, y1, 0]) rotate([90, 0, 0]) children(); }

module place_body(drive) {
    if (drive) stand_up(side_a1) body(true);
    else mirror([0, 1, 0]) stand_up(side_a1) body(false);
}
module place_cover() { stand_up(cover_a1) cover(); }
// sx = -1 left, 1 right; near = the plain side
module place_cartridge(sx, near) {
    if (cart_on) mirror([sx > 0 ? 1 : 0, 0, 0]) mirror([0, near ? 1 : 0, 0]) stand_up(side_a1) cartridge();
}
module place_cartridges(near) { for (sx = [-1, 1]) place_cartridge(sx, near); }
module place_bars() {
    for (m = [0, 1]) mirror([m, 0, 0]) for (b = bars_left)
        translate([b[0], rail_a0, b[2]]) rotate([90, 0, 0]) bar(b);
}

module motor_placed(body = true) {
    translate([motor_pos[0], 0, motor_pos[1]]) {
        if (body) color("#2f3640") translate([-motor_face / 2, cover_a1, -motor_face / 2]) cube([motor_face, motor_len, motor_face]);
        color("#c8c8c8") y_cyl(motor_shaft_d, gear_a0 - 1, cover_a1);
    }
}
