// ---------------------------------------------------------------------------
//  Cap: two flat plates that tie the top rod of each chain together, and a
//  flat top plate that stands on them.
//
//  The cap plates sit in lane 1 of both top rods.  Each has two tabs that go
//  up through slots in the top plate, and between them a T slot: a screw down
//  through the top plate turns into a nut held in the slot.
//
//  Cap plate frame: chain A's top rod on the origin, chain B's at [w, P/2].
// ---------------------------------------------------------------------------

cap_hw  = tab_x + tab_w / 2 + 4;                 // half width of the cap plate's top edge
tnut_w  = 1.75 * top_screw_d + 0.5;
tnut_h  = 0.8 * top_screw_d + 0.5;
cap_lane_y = lane_a(1) + side_gap / 2 + plate_t / 2;   // middle of a cap plate, from the middle of the rod

module cap_plate_2d() {
    difference() {
        union() {
            hull() {
                circle(r = eye_r);
                translate([w, P / 2]) circle(r = eye_r);
                translate([w / 2 - cap_hw, cap_top - 10]) square([2 * cap_hw, 10]);
            }
            for (s = [-1, 1]) translate([w / 2 + s * tab_x - tab_w / 2, cap_top - eps]) square([tab_w, plate_t]);
        }
        circle(d = rod_hole);
        translate([w, P / 2]) circle(d = rod_hole);
        translate([w / 2 - (top_screw_d + 0.3) / 2, cap_top - tslot_len]) square([top_screw_d + 0.3, tslot_len + 1]);
        translate([w / 2 - tnut_w / 2, cap_top - tslot_len + 3]) square([tnut_w, tnut_h]);
    }
}

// Top plate, seen from above: X across the two chains, Y along the rods.
module top_plate_2d() {
    m = max(8, top_hole_d + 4);
    difference() {
        translate([-top_size / 2 + 4, -top_size / 2 + 4]) offset(r = 4) square(top_size - 8);
        for (sy = [-1, 1]) {
            for (s = [-1, 1]) translate([s * tab_x, sy * cap_lane_y])
                square([tab_w + 2 * fit, plate_t + 2 * fit], center = true);
            translate([0, sy * cap_lane_y]) circle(d = top_screw_d + 0.4);
        }
        for (sx = [-1, 1]) for (sy = [-1, 1]) translate([sx * (top_size / 2 - m), sy * (top_size / 2 - m)]) circle(d = top_hole_d);
    }
}

module cap_placed(e) { translate([-w / 2, 0, e]) in_lane(1) cap_plate_2d(); }
module top_placed(e) { translate([0, 0, e + cap_top]) linear_extrude(plate_t) top_plate_2d(); }
