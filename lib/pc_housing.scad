// ---------------------------------------------------------------------------
//  Housing: printed parts, held together with short screws into heat-set
//  threaded inserts.  Nothing dovetails and no screw is longer than screw_len.
//
//  From the plain side (-Y) to the drive side (+Y):
//    plain wall   - a thin wall with ribs standing on it.  The guide bearings
//                   on the ends of the chain's rods run in a pocket between
//                   the ribs.  Holds one bearing of each axle.
//    (the chain, and the bars)
//    drive wall   - the same, with a hole for each hub to pass through
//    (the gears)
//    cover        - stands on posts; holds the other bearing of each axle, and
//                   the motor.  A wall round its edge closes the gears in.
//  Each wall runs the whole length of the machine, cartridges included, and
//  is cut into pieces that fit the printer bed: a middle piece with both
//  axles, and equal pieces out to each end.
//
//  Bars between the two walls set the space for the chain.  Each end of a bar
//  has inserts; the screws come in through the walls from outside.  A bar is
//  centred on every seam, with four screws into the piece on each side, and
//  that is what joins the pieces.
//
//  Feet screw up into the base bars, and an end cap screws to the last bars
//  at each end.
//
//  Wall pieces and the cover are modelled the way they print: outer face on
//  the bed (Z = 0), ribs up.
// ---------------------------------------------------------------------------

module round_rect(x0, x1, z0, z1, r = 6) {
    translate([x0 + r, z0 + r]) offset(r = r) square([x1 - x0 - 2 * r, z1 - z0 - 2 * r]);
}
module outline_2d() { round_rect(-plate_x, plate_x, cover_z0, cover_z1); }          // the cover
module wall_outline_2d() { round_rect(-end_x, end_x, plate_z0, plate_z1); }
module at_axles() { for (sx = [-1, 1]) translate([sx * CA[0], 0]) children(); }
module rim_2d(t = rib) { difference() { children(); offset(delta = -t) children(); } }
module both_ends() { children(); mirror([1, 0]) children(); }
module x_band(x0, x1) { translate([x0, plate_z0 - 1]) square([x1 - x0, plate_h + 2]); }

// the path of the rods through the middle of the machine, r each side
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
module wall_track_2d(r) {
    track_2d(r);
    if (cart_on) both_ends() cart_track_2d(r);
}

// where the bars touch a wall (both ends of the machine)
module bar_feet_2d() { both_ends() for (b = bars_left) translate([b[0], b[2]]) square([b[1] - b[0], b[3] - b[2]]); }
module bar_screws() { both_ends() for (b = bars_left) for (x = b[4]) translate([x, (b[2] + b[3]) / 2]) children(); }

// a screw from the outer face (Z = 0) of something t thick
module screw_bore(t) {
    translate([0, 0, -1]) cylinder(d = screw_hole, h = t + 2);
    translate([0, 0, -1]) cylinder(d = screw_head_d, h = t - grip + 1);
}
module insert_bore() { translate([0, 0, -1]) cylinder(d = insert_d, h = insert_len + 2); }

// where a wall is full thickness
module wall_thick_2d(drive) {
    offset(r = rib) wall_track_2d(r_track);
    rim_2d() wall_outline_2d();
    bar_feet_2d();
    both_ends() for (s = seams) x_band(-s - rib, -s + rib);      // a rib each side of every seam
    at_axles() circle(r = hub_r + 1.5 + rib);
    if (split_h) translate([-end_x, z_s - band_h]) square([2 * end_x, 2 * band_h]);    // solid each side of the lengthwise cut
    if (drive) for (p = post_pos) translate(p) circle(d = insert_d + 8);
}
// A whole wall: side_t thick, full thickness at the ribs, less the track
// pocket, the screws for the bars and the holes at the axles.
module wall(drive) {
    difference() {
        union() {
            linear_extrude(side_t) wall_outline_2d();
            linear_extrude(block_t) intersection() { wall_outline_2d(); wall_thick_2d(drive); }
        }
        translate([0, 0, side_t]) linear_extrude(block_t) wall_track_2d(r_track);
        bar_screws() screw_bore(block_t);
        at_axles() {
            // the hub runs through the ribs; on the plain side a bearing sits in the wall
            translate([0, 0, drive ? -1 : side_t]) cylinder(r = hub_r + 1.5, h = block_t + 2);
            if (!drive) translate([0, 0, -1]) {
                cylinder(d = bearing_od + 0.1, h = side_t + 2);
                linear_extrude(side_t + 2) cap_pilots_2d();
            }
        }
        if (drive) for (p = post_pos) translate(p) insert_bore();
        both_ends() for (x = strap_xs) for (p = strap_holes(x)) translate(p) insert_bore();
    }
}
// Piece i of the left-hand end of a wall: 0 is the middle, 1 the next one
// out, and so on.  level = 1 for the strip above the lengthwise cut.
module level_band(level) {
    if (!split_h) translate([-end_x - 2, plate_z0 - 2]) square([2 * end_x + 4, plate_h + 4]);
    else if (level == 0) translate([-end_x - 2, plate_z0 - 2]) square([2 * end_x + 4, z_s - plate_z0 + 2]);
    else translate([-end_x - 2, z_s]) square([2 * end_x + 4, plate_z1 - z_s + 2]);
}
module wall_piece(i, drive, level = 0) {
    px = piece_x(i);
    intersection() {
        wall(drive);
        translate([0, 0, -1]) linear_extrude(block_t + 2) intersection() { x_band(px[0], px[1]); level_band(level); }
    }
}
// a strap across the lengthwise cut, flat
module strap_2d(x) { round_rect(x - strap_w / 2, x + strap_w / 2, z_s - strap_h / 2, z_s + strap_h / 2, 3); }
module strap() {
    difference() {
        linear_extrude(strap_t) strap_2d(0);
        for (p = strap_holes(0)) translate([p[0], p[1], -1]) cylinder(d = screw_hole, h = strap_t + 2);
    }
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
        // for the end cap, in the outer end
        if (b[6]) for (sy = [-1, 1]) translate([0, h / 2, wd / 2 + sy * end_sy]) rotate([0, 90, 0]) insert_bore();
        // for a foot, in the underside
        if (is_num(b[7])) for (sy = [-1, 1]) translate([b[7] - b[0], 0, wd / 2 + sy * foot_sy]) rotate([-90, 0, 0]) insert_bore();
    }
}

// a foot, the way it prints: underside up, so the pockets for the screw heads need no support
module foot() {
    difference() {
        translate([-foot_w / 2, -foot_l / 2, 0]) cube([foot_w, foot_l, foot_t]);
        // up into the base bar
        for (sy = [-1, 1]) translate([0, sy * foot_sy - foot_y, foot_t]) mirror([0, 0, 1]) screw_bore(foot_t);
        // down into whatever it stands on
        for (sy = [-1, 1]) translate([0, sy * (foot_l / 2 - 12), -1]) cylinder(d = 5.5, h = foot_t + 2);
    }
}
// an end cap, flat.  level as for wall_piece.
module end_cap(level = -1) {
    difference() {
        linear_extrude(end_t) intersection() {
            round_rect(-side_a1, side_a1, plate_z0, plate_z1, 3);
            if (level >= 0) level_band(level); else square(4 * end_x, center = true);
        }
        for (z = [(top_z0 + plate_z1) / 2, (plate_z0 + floor_z) / 2]) for (sy = [-1, 1])
            translate([sy * end_sy, z, -1]) cylinder(d = screw_hole, h = end_t + 2);
    }
}

module motor_holes_2d() {
    translate(motor_pos) {
        circle(d = motor_pilot + 0.5);
        for (sx = [-1, 1]) for (sz = [-1, 1]) translate([sx * motor_bolt / 2, sz * motor_bolt / 2]) circle(d = motor_screw + 0.5);
    }
}
// The cover, outer face on the bed, posts and gear guard up.  half = 0 for
// all of it, -1 or 1 for the left or right half of a cover made in two.
module cover(half = 0) {
    t = side_t + post_h;
    intersection() {
        difference() {
            union() {
                linear_extrude(side_t) outline_2d();
                for (p = post_pos) translate(p) cylinder(d = post_d, h = t);
                if (enclosure) linear_extrude(t) difference() {
                    rim_2d(guard_t) outline_2d();
                    both_ends() for (x = strap_xs) offset(delta = 0.6) strap_2d(x);     // let the straps through
                }
            }
            translate([0, 0, -1]) linear_extrude(side_t + 2) {
                at_axles() { circle(d = bearing_od + 0.1); cap_pilots_2d(); }
                motor_holes_2d();
            }
            for (p = post_pos) translate(p) screw_bore(t);
        }
        if (half != 0) translate([0, 0, -1]) linear_extrude(t + 2) x_band(half < 0 ? -plate_x - 1 : 0, half < 0 ? 0 : plate_x + 1);
    }
}

// a flat shape drawn in (X, Z), stood up to fill Y from y0 to y1
module slab(y0, y1) { translate([0, y1, 0]) rotate([90, 0, 0]) linear_extrude(y1 - y0) children(); }

// ---- where they go ----------------------------------------------------------
// stand a printed plate up on the drive side: its outer face at Y = y1, ribs toward -Y
module stand_up(y1) { translate([0, y1, 0]) rotate([90, 0, 0]) children(); }

module place_wall(drive) {
    if (drive) stand_up(side_a1) wall(true);
    else mirror([0, 1, 0]) stand_up(side_a1) wall(false);
}
module place_cover() { stand_up(cover_a1) cover(); }
module place_bars() {
    for (m = [0, 1]) mirror([m, 0, 0]) for (b = bars_left)
        translate([b[0], rail_a0, b[2]]) rotate([90, 0, 0]) bar(b);
}
// near = the plain side
module place_straps(near) {
    mirror([0, near ? 1 : 0, 0]) for (m = [0, 1]) mirror([m, 0, 0]) for (x = strap_xs)
        translate([0, side_a1 + strap_t, 0]) rotate([90, 0, 0]) linear_extrude(strap_t) difference() {
            strap_2d(x);
            for (p = strap_holes(x)) translate(p) circle(d = screw_hole);
        }
}
module place_feet() {
    if (feet) for (m = [0, 1]) mirror([m, 0, 0]) for (x = foot_xs)
        translate([x, foot_y, plate_z0]) mirror([0, 0, 1]) foot();
}
module place_end_caps() {
    if (cap_on) for (m = [0, 1]) mirror([m, 0, 0])
        translate([-end_x, 0, 0]) rotate([0, -90, 0]) rotate([0, 0, -90]) end_cap();
}

module motor_placed(body = true) {
    translate([motor_pos[0], 0, motor_pos[1]]) {
        if (body) color("#2f3640") translate([-motor_face / 2, cover_a1, -motor_face / 2]) cube([motor_face, motor_len, motor_face]);
        color("#c8c8c8") y_cyl(motor_shaft_d, gear_a0 - 1, cover_a1);
    }
}
