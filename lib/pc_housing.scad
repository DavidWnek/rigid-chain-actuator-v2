// ---------------------------------------------------------------------------
//  Housing: flat plates on tie rods.
//
//  From the plain side (-Y) to the drive side (+Y):
//    plain side plate   - solid, holds one bearing of each axle
//    track layers       - the guide bearings on the ends of the chain's rods
//                         run in a slot cut right through these
//    (the chain)
//    track layers
//    drive side plate   - solid, with a hole for each hub to pass through
//    (the gears)
//    cover              - holds the other bearing of each axle, and the motor
//  A track layer comes out of the cutter as three pieces, one each side above
//  the chain and one below it.  The tie rods put them in place: every piece
//  has at least three.  Nuts on the tie rods each side of the cover set the
//  space for the gears.
// ---------------------------------------------------------------------------

module outline_2d() {
    r = 6;
    translate([-plate_x + r, plate_z0 + r]) offset(r = r) square([2 * plate_x - 2 * r, plate_z1 - plate_z0 - 2 * r]);
}
module tie_holes_2d() { for (p = tie_pos) translate(p) circle(d = tie_hole); }
module at_axles() { for (sx = [-1, 1]) translate([sx * CA[0], 0]) children(); }

// the path of the rods, r each side
module track_2d(r) {
    for (sx = [-1, 1]) scale([sx, 1]) {
        translate([-w / 2 - r, -eps]) square([2 * r, plate_z1 + 1]);
        translate(CA) ring_sector(Rp - r, Rp + r, -90, 0);
        translate([-plate_x - 1, -Rp - r]) square([plate_x + 1 + CA[0] + eps, 2 * r]);
    }
}

module rail_2d() {
    difference() {
        outline_2d();
        track_2d(r_track);
        // nothing between the two columns: the zipped column needs no guide there
        translate([-w / 2, -5]) square([w, plate_z1 + 6]);
        at_axles() circle(r = hub_r + 1.5);
        tie_holes_2d();
    }
}
module side_plain_2d() {
    difference() {
        outline_2d();
        tie_holes_2d();
        at_axles() { circle(d = bearing_od + 0.1); cap_pilots_2d(); }
    }
}
module side_drive_2d() {
    difference() {
        outline_2d();
        tie_holes_2d();
        at_axles() circle(r = hub_r + 1.5);
    }
}
module motor_holes_2d() {
    translate(motor_pos) {
        circle(d = motor_pilot + 0.5);
        for (sx = [-1, 1]) for (sz = [-1, 1]) translate([sx * motor_bolt / 2, sz * motor_bolt / 2]) circle(d = motor_screw + 0.5);
    }
}
module cover_2d() {
    difference() {
        outline_2d();
        tie_holes_2d();
        at_axles() { circle(d = bearing_od + 0.1); cap_pilots_2d(); }
        motor_holes_2d();
    }
}

// a flat shape drawn in (X, Z), stood up to fill Y from y0 to y1
module slab(y0, y1) { translate([0, y1, 0]) rotate([90, 0, 0]) linear_extrude(y1 - y0) children(); }

module place_rails(near)  { if (near) slab(-rail_a1, -rail_a0) rail_2d(); else slab(rail_a0, rail_a1) rail_2d(); }
module place_side_plain() { slab(-side_a1, -rail_a1) side_plain_2d(); }
module place_side_drive() { slab(rail_a1, side_a1) side_drive_2d(); }
module place_cover()      { slab(cover_a0, cover_a1) cover_2d(); }

tie_y0 = -side_a1 - washer_t - nut_h - 1;
module tie_rods() {
    for (p = tie_pos) translate([p[0], 0, p[1]]) {
        color("#c8c8c8") y_cyl(tie_d, tie_y0, tie_y0 + tie_len);
        for (y = [-side_a1 - nut_h, side_a1, cover_a0 - nut_h, cover_a1])
            color("#6f7780") translate([0, y + nut_h, 0]) rotate([90, 0, 0]) cylinder(d = nut_af / cos(30), h = nut_h, $fn = 6);
    }
}

module motor_placed(body = true) {
    translate([motor_pos[0], 0, motor_pos[1]]) {
        if (body) color("#2f3640") translate([-motor_face / 2, cover_a1, -motor_face / 2]) cube([motor_face, motor_len, motor_face]);
        color("#c8c8c8") y_cyl(motor_shaft_d, gear_a0 - 1, cover_a1);
    }
}
