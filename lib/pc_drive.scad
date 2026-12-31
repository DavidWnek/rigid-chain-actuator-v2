// ---------------------------------------------------------------------------
//  Sprockets, hubs, the two gears that keep them in step, and the motor pinion.
//
//  Each axle is a length of threaded rod.  On it, from the plain side: a
//  bearing in the plain plate, a hub, the sprocket, a longer hub that passes
//  out through the drive plate, the gear, a spacer and a bearing in the cover.
//  Nuts on the ends of the rod clamp all of that between the two bearings'
//  inner rings.  Three bolts through gear, hubs and sprocket carry the torque,
//  so nothing depends on the grip of a nut.
// ---------------------------------------------------------------------------

module hub_holes_2d(d = hub_bolt_d + 0.4) {
    circle(d = rod_hole);
    for (i = [0:hub_n - 1]) rotate(i * 360 / hub_n) translate([hub_bc, 0]) circle(d = d);
}

// Sprocket outline.  A seat is centred on +X at rotation 0.
module sprocket_2d() {
    difference() {
        union() {
            polygon([for (i = [0:N - 1]) Rp * [cos(i * 360 / N), sin(i * 360 / N)]]);
            for (i = [0:N - 1]) rotate(i * 360 / N)
                intersection() {
                    circle(r = R_tip);
                    translate([Rp, 0]) circle(r = P - r_seat);
                    rotate(360 / N) translate([Rp, 0]) circle(r = P - r_seat);
                }
        }
        for (i = [0:N - 1]) rotate(i * 360 / N) translate([Rp, 0]) circle(r = r_seat);
        hub_holes_2d();
    }
}

// Hub between the sprocket and the bearing in the plain plate.  z = 0 is the
// face against the sprocket.  The far end has a small boss that touches only
// the bearing's inner ring, and pockets for the heads of the hub bolts.
module hub_plain() {
    L = hub_plain_len;
    difference() {
        union() {
            cylinder(r = hub_r, h = L - 1);
            cylinder(d = sleeve_d, h = L);
        }
        translate([0, 0, -1]) linear_extrude(L + 2) hub_holes_2d();
        for (i = [0:hub_n - 1]) rotate(i * 360 / hub_n) translate([hub_bc, 0, L - 1 - hub_cb_h])
            cylinder(d = hub_cb_d, h = hub_cb_h + 1);
    }
}
// Hub between the sprocket and the gear.
module hub_drive() {
    difference() {
        cylinder(r = hub_r, h = hub_drive_len);
        translate([0, 0, -1]) linear_extrude(hub_drive_len + 2) hub_holes_2d();
    }
}
module axle_spacer_part() {
    difference() {
        cylinder(d = sleeve_d, h = axle_spacer);
        translate([0, 0, -1]) cylinder(d = rod_hole, h = axle_spacer + 2);
    }
}

// ---- involute gears --------------------------------------------------------

function inv_deg(a) = tan(a) * 180 / PI - a;
function gear_flank(T, m, pa, bl, ha, hf, n = 10) =
    let (r = m * T / 2, rb = r * cos(pa), ra = r + ha * m, rf = r - hf * m,
         g = 90 / T + inv_deg(pa) - bl / (2 * r) * 180 / PI,
         r0 = max(rb, rf))
    concat([[rf - 0.2, g]], [for (i = [0:n]) let (R = r0 + (ra - r0) * i / n) [R, g - inv_deg(acos(rb / R))]]);
function gear_tooth(T, m, pa, bl, ha = 1, hf = 1.25) =
    let (up = gear_flank(T, m, pa, bl, ha, hf))
    concat([for (q = up) q[0] * [cos(q[1]), sin(q[1])]],
           [for (i = [len(up) - 1:-1:0]) up[i][0] * [cos(-up[i][1]), sin(-up[i][1])]]);

// A tooth is centred on +X at rotation 0.
module gear_2d(T, m, pa = 20, bl = 0.2) {
    circle(r = m * T / 2 - 1.25 * m);
    for (i = [0:T - 1]) rotate(i * 360 / T) polygon(gear_tooth(T, m, pa, bl));
}

// The sprockets are half a tooth out of step with each other, and the gears
// have to mesh.  key_rot turns the bolt pattern relative to the gear teeth by
// what that takes, so that both gears are the same part.
function key_rot() = 90 / N - 90 / gear_T;

gear_web_r0 = hub_r + 5;
gear_web_r1 = gear_m * gear_T / 2 - 1.25 * gear_m - 7;
module gear_plate_2d() {
    difference() {
        gear_2d(gear_T, gear_m);
        rotate(key_rot()) hub_holes_2d();
        // lightening holes
        if (gear_web_r1 - gear_web_r0 > 12)
            for (i = [0:5]) rotate(i * 60 + 30 + key_rot()) translate([(gear_web_r0 + gear_web_r1) / 2, 0])
                circle(d = min(gear_web_r1 - gear_web_r0, (gear_web_r0 + gear_web_r1) * PI / 6 - 8));
    }
}
module gear_plate() { linear_extrude(gear_w) gear_plate_2d(); }

// bore that pushes onto the motor's shaft
module motor_bore_2d() {
    d = motor_shaft_d + 0.25;
    intersection() {
        circle(d = d);
        if (motor_shaft_flat > 0)
            translate([-d, -d]) square([d + motor_shaft_flat - motor_shaft_d / 2 + 0.12, 2 * d]);
    }
}
module pinion() {
    linear_extrude(gear_w) difference() {
        gear_2d(pinion_teeth, gear_m);
        motor_bore_2d();
    }
}

// Ring that holds an axle bearing in its plate from outside.
cap_t = 3;
module bearing_cap_2d() {
    difference() {
        hull() for (a = [45, 225]) rotate(a) translate([cap_bc, 0]) circle(r = 6);
        circle(d = washer_d + 3);
        for (a = [45, 225]) rotate(a) translate([cap_bc, 0]) circle(d = 4.5);
    }
    difference() { circle(r = r_b + 3); circle(d = washer_d + 3); }
}
module cap_pilots_2d() { for (a = [45, 225]) rotate(a) translate([cap_bc, 0]) circle(d = cap_screw); }
