// ---------------------------------------------------------------------------
//  Link plate, and everything that goes on a rod.
//
//  One outline serves the whole chain.  Chain B's plates are the same plate
//  turned over.  The plate is a triangle: its own two rods, and a seat for the
//  opposite chain's rod M.  Round M it becomes a hook:
//    seat       - a half round that M's sleeve comes to rest in
//    inner jaw  - the edge of the plate inside the slot, which stops M coming
//                 closer to this link's upper rod U
//    outer jaw  - the finger outside the slot, which stops M moving away
//  Both jaws are arcs about U, so the link can only let go of M by turning on
//  U, and in the column it cannot turn.  The jaw is cut off level with the
//  opposite chain's bearings, so that the column stays inside its 3 x 3 inch
//  outline and the hooks never touch the housing's tracks.
// ---------------------------------------------------------------------------

function arc_pts(r, a0, a1, n) =
    [for (i = [0:n]) let (a = a0 + (a1 - a0) * i / n) [r * cos(a), r * sin(a)]];

// slice of a ring about the origin, optionally with a rounded far end
module ring_sector(r0, r1, a0, a1, round_end = false) {
    n = max(8, ceil(abs(a1 - a0) / 2));
    polygon(concat(arc_pts(r1, a0, a1, n), arc_pts(r0, a1, a0, n)));
    if (round_end) rotate(a1) translate([(r0 + r1) / 2, 0]) circle(d = r1 - r0);
}

module link_blank_2d() {
    hull() {
        circle(r = eye_r);
        translate([0, P]) circle(r = eye_r);
        translate([w, P / 2]) circle(r = r_c + hook_t);
    }
}

// outline without the rod holes
module link_solid_2d() {
    // the two offsets round every outside corner
    offset(r = 0.75) offset(r = -0.75) difference() {
        intersection() {
            union() {
                hull() { circle(r = eye_r); translate([0, P]) circle(r = eye_r); }
                // inside the slot
                intersection() { link_blank_2d(); translate([0, P]) circle(r = RM - r_c); }
                // under the seat: everything on the far side of the line from U through M
                intersection() {
                    link_blank_2d();
                    translate([0, P]) rotate(phiM) translate([-2 * Ro, -4 * Ro]) square(4 * Ro);
                }
                // the outer jaw
                translate([0, P]) ring_sector(Rj0, Ro, phiM - 3, phi_tip, round_end = true);
            }
            translate([-eye_r - 1, -2 * Ro]) square([env_x + eye_r + 1, 4 * Ro]);
        }
        translate([w, P / 2]) circle(r = r_c);
    }
}

module link_plate_2d() {
    difference() {
        link_solid_2d();
        circle(d = rod_hole);
        translate([0, P]) circle(d = rod_hole);
    }
}

// A flat shape in the link frame, stood up in the model: x stays X, y becomes
// Z, and the plate fills a .. a + t along Y.
module stand(a, t) { translate([0, a + t, 0]) rotate([90, 0, 0]) linear_extrude(t) children(); }
// the same thing on both sides of the middle of the rod
module both_sides() { children(); mirror([0, 1, 0]) children(); }
module in_lane(i, t = plate_t) { both_sides() stand(lane_a(i) + side_gap / 2, t) children(); }

module link_plates(lane) { in_lane(lane) link_plate_2d(); }

// ---- what is on a rod ------------------------------------------------------
module y_cyl(d, a0, a1, bore = 0) {
    translate([0, a1, 0]) rotate([90, 0, 0]) difference() {
        cylinder(d = d, h = a1 - a0);
        if (bore > 0) translate([0, 0, -1]) cylinder(d = bore, h = a1 - a0 + 2);
    }
}
module bearing_at(a0) { color("#9aa3ad") y_cyl(bearing_od, a0, a0 + bearing_w); }
module sleeve_at(lane, lanes) { color("#e07a3a") y_cyl(sleeve_d, lane_a(lane) + side_gap / 2, lane_a(lane + lanes) - side_gap / 2); }

// Rod with its bearings, washers, sleeves and nuts.  "sleeves" is a list of
// [first lane, number of lanes].
module rod_hw(sleeves) {
    color("#c8c8c8") y_cyl(rod_d, -a_rod, a_rod);
    bearing_at(-bearing_w / 2);
    both_sides() {
        color("#d9d9d9") y_cyl(washer_d, bearing_w / 2, a_l0);
        color("#d9d9d9") y_cyl(washer_d, a_out, a_g0);
        bearing_at(a_g0);
        color("#d9d9d9") y_cyl(washer_d, a_roll, a_roll + washer_t);
        color("#6f7780") translate([0, a_roll + washer_t + nut_h, 0]) rotate([90, 0, 0])
            cylinder(d = nut_af / cos(30), h = nut_h, $fn = 6);
        for (s = sleeves) sleeve_at(s[0], s[1]);
    }
}

// The sleeves on rod j (0 = top) of a chain with n links.
//   chain A: its own plates in lanes 0 and 1, a long sleeve over 2 and 3
//   chain B: a long sleeve over 0 and 1, its own plates in 2 and 3
// The top and bottom rods carry one plate where the others carry two, so a
// short sleeve takes the empty lane.  The cap plates sit in lane 1 of both
// top rods.
function own_lane(kind, i) = (kind == "A" ? 0 : 2) + i % 2;
function rod_sleeves(kind, j, n) =
    let (base = kind == "A" ? 0 : 2,
         other = kind == "A" ? [[2, 2]] : (j == 0 ? [[0, 1]] : [[0, 2]]),
         spare = j == 0 ? (kind == "A" ? [] : [[base + 1, 1]])
               : j == n ? [[base + n % 2, 1]]
               : [])
    concat(other, spare);

// The printed (or bought) spacer sleeve, standing up.
module sleeve(lanes = 2) {
    difference() {
        cylinder(d = sleeve_d, h = lanes * lane_w - side_gap);
        translate([0, 0, -1]) cylinder(d = rod_hole, h = lanes * lane_w + 2);
    }
}
