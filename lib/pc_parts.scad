// ---------------------------------------------------------------------------
//  Assembly, the parts to cut or print, and the fit check.
// ---------------------------------------------------------------------------

ext_mm = -1;            // set >= 0 from the command line to override "extend"
ext = ext_mm >= 0 ? ext_mm : ext_now;

// rotation of everything on the axles for a given extension
function psi_A(e)  = on_arc(chain_s(e, links_per_chain));            // sprocket A seat angle
function tau_A(e)  = psi_A(e) - key_rot();                           // gear A tooth angle
function tau_B(e)  = 180 + 180 / gear_T - tau_A(e);                  // gear B, meshed with A
function tau_P(e)  = motor_ang + 180 + 180 / pinion_teeth
                     - (tau_A(e) - motor_ang) * gear_T / pinion_teeth;

// everything that turns on one axle; rot is the sprocket's rotation
module axle_placed(sx, rot) {
    translate([sx * CA[0], 0, 0]) {
        color("#8a8f98") translate([0, sprocket_t / 2, 0]) rotate([90, 0, 0]) rotate(rot) linear_extrude(sprocket_t) sprocket_2d();
        color("#b5651d") translate([0, -sprocket_t / 2, 0]) rotate([90, 0, 0]) rotate(rot) hub_plain();
        color("#b5651d") translate([0, sprocket_t / 2, 0]) rotate([-90, 0, 0]) rotate(-rot) hub_drive();
        color("#5b8c5a") translate([0, gear_a0 + gear_w, 0]) rotate([90, 0, 0]) rotate(rot - key_rot()) gear_plate();
    }
}
// what does not need the rotation: rod, bearings, spacer, nuts, bearing caps
module axle_hw(sx) {
    y0 = -side_a1 - washer_t - nut_h - 1;
    translate([sx * CA[0], 0, 0]) {
        color("#c8c8c8") y_cyl(rod_d, y0, y0 + axle_len);
        bearing_at(-side_a1);
        bearing_at(brg_cover);
        color("#e07a3a") y_cyl(sleeve_d, gear_a0 + gear_w, brg_cover);
        for (y = [-side_a1 - washer_t - nut_h, cover_a1 + washer_t])
            color("#6f7780") translate([0, y + nut_h, 0]) rotate([90, 0, 0]) cylinder(d = nut_af / cos(30), h = nut_h, $fn = 6);
        color("#7d5ba6") slab(-side_a1 - cap_t, -side_a1) bearing_cap_2d();
        color("#7d5ba6") slab(cover_a1, cover_a1 + cap_t) bearing_cap_2d();
    }
}
module axles(e) {
    axle_placed(1, psi_A(e));
    axle_placed(-1, tau_B(e) + key_rot());   // B is driven through the gears
}
module pinion_placed(rot) {
    translate([motor_pos[0], gear_a0 + gear_w, motor_pos[1]]) rotate([90, 0, 0]) rotate(rot) pinion();
}

module assembly(e) {
    chain_A(e); chain_B(e);
    color("#7d5ba6") cap_placed(e);
    color("#7d5ba6") top_placed(e);
    axles(e);
    for (sx = [-1, 1]) axle_hw(sx);
    color("#d9534f") pinion_placed(tau_P(e));
    color("#d8d4cc") place_wall(true);
    color("#8d99a6") place_bars();
    color("#5f6b78") place_feet();
    color("#b9b4aa") place_end_caps();
    color("#d8d4cc", cutaway ? 0.3 : 1) place_cover();
    color("#5f6b78") place_straps(false);
    if (!cutaway) { color("#d8d4cc") place_wall(false); color("#5f6b78") place_straps(true); }
    motor_placed();
}

// moving parts only, close to the zip point
module zip_detail(e) {
    chain_A(e); chain_B(e);
    axles(e);
}

// three links of each chain, zipped, with one rod's parts pulled apart beside them
module link_pair() {
    for (i = [0:2]) {
        color("#e8b23a") translate([-w / 2, 0, i * P]) link_plates(own_lane("A", i));
        color("#3aa0c8") mirror([1, 0, 0]) translate([-w / 2, 0, (i + 0.5) * P]) link_plates(own_lane("B", i));
    }
    for (i = [0:3]) {
        translate([-w / 2, 0, i * P]) rod_hw([[2, 2]]);
        translate([w / 2, 0, (i + 0.5) * P]) rod_hw([[0, 2]]);
    }
}

// one rod of each chain with its two links, seen end on
module rod_stack() {
    translate([-w / 2, 0, 0]) {
        rod_hw([[2, 2]]);
        color("#e8b23a") { link_plates(0); translate([0, 0, -P]) link_plates(1); }
    }
    translate([w / 2, 0, P / 2]) {
        rod_hw([[0, 2]]);
        color("#3aa0c8") mirror([1, 0, 0]) { link_plates(2); translate([0, 0, -P]) link_plates(3); }
    }
}

// the printed housing parts for one end, laid out the way they print
module housing_parts() {
    for (i = [0:wing_n]) color(i % 2 ? "#b9b4aa" : "#d8d4cc") translate([-12 * i, 0, 0]) {
        wall_piece(i, true, 0);
        if (split_h) translate([0, 12, 0]) wall_piece(i, true, 1);
    }
    color("#8d99a6") for (k = [0:len(bar_types) - 1]) let (b = bars_left[bar_types[k]])
        translate([-end_x + (k % 2) * (bar_chunk + 20), plate_z0 - 40 - floor(k / 2) * 34, 0]) bar(b);
    color("#5f6b78") translate([x_c + 40, plate_z0 + foot_l / 2, 0]) foot();
    if (cap_on) color("#b9b4aa") translate([x_c + 70 + side_a1, 0, 0]) end_cap();
    color("#d8d4cc") translate([0, plate_h + 30, 0]) { cover(cover_split ? -1 : 0); if (cover_split) translate([12, 0, 0]) cover(1); }
}

// ---- fit check -------------------------------------------------------------
// Volume shared by parts that must never touch.  A clean design renders nothing.
check_what = "all";     // all | ab | aa | sprocket | cap | housing
module housing_solid() {
    place_wall(true); place_wall(false); place_cover();
    place_bars(); place_feet(); place_end_caps(); place_straps(true); place_straps(false);
}
module check_fit(e) {
    n = links_per_chain;
    // the zip: each chain's plates against the other chain's plates and rods
    if (check_what == "all" || check_what == "ab") {
        intersection() { chain_A(e, hw = false); chain_B(e); }
        intersection() { chain_B(e, hw = false); chain_A(e, plates = false); }
        intersection() { chain_A(e, plates = false); chain_B(e, plates = false); }
    }
    // one chain: plates that share a lane, and plates against their own rods
    if (check_what == "all" || check_what == "aa") {
        for (i = [0:n - 3]) {
            intersection() { chain_A(e, i, i, hw = false); chain_A(e, i + 2, i + 2, hw = false); }
            intersection() { chain_B(e, i, i, hw = false); chain_B(e, i + 2, i + 2, hw = false); }
        }
        intersection() { chain_A(e, hw = false); chain_A(e, plates = false); }
        intersection() { chain_B(e, hw = false); chain_B(e, plates = false); }
    }
    if (check_what == "all" || check_what == "sprocket") {
        intersection() { union() { chain_A(e); chain_B(e); } axles(e); }
    }
    if (check_what == "all" || check_what == "cap") {
        intersection() { cap_placed(e); union() { chain_A(e, 0, 3); chain_B(e, 0, 3); } }
        intersection() { top_placed(e); union() { cap_placed(e); chain_A(e, 0, 1); chain_B(e, 0, 1); } }
    }
    if (check_what == "all" || check_what == "housing") {
        intersection() { union() { chain_A(e); chain_B(e); } housing_solid(); }
        intersection() { union() { axles(e); pinion_placed(tau_P(e)); for (sx = [-1, 1]) axle_hw(sx); motor_placed(); } housing_solid(); }
        intersection() { axle_placed(1, psi_A(e)); axle_placed(-1, tau_B(e) + key_rot()); }
        intersection() { pinion_placed(tau_P(e)); axle_placed(1, psi_A(e)); }
        intersection() { union() { cap_placed(e); top_placed(e); } housing_solid(); }
    }
}

// ---- for the web page --------------------------------------------------------
// The page renders each part once, in place, and moves the copies itself, so
// it needs the parts one at a time and the numbers that place them.
web_name = "";
module web_part(name) {
    n = links_per_chain;
    if (name == "link0") link_plates(0);
    else if (name == "link1") link_plates(1);
    else if (name == "link2") link_plates(2);
    else if (name == "link3") link_plates(3);
    else if (name == "rodA") rod_hw(rod_sleeves("A", 1, n));
    else if (name == "rodA_end") rod_hw(rod_sleeves("A", n, n));
    else if (name == "rodB") rod_hw(rod_sleeves("B", 1, n));
    else if (name == "rodB_top") rod_hw(rod_sleeves("B", 0, n));
    else if (name == "rodB_end") rod_hw(rod_sleeves("B", n, n));
    else if (name == "cap") { cap_placed(0); top_placed(0); }
    else if (name == "axle") axle_placed(1, 0);
    else if (name == "axle_hw") for (sx = [-1, 1]) axle_hw(sx);
    else if (name == "pinion") pinion_placed(0);
    else if (name == "wall_far") { color("#d8d4cc") place_wall(true); color("#5f6b78") place_straps(false); }
    else if (name == "wall_near") { color("#d8d4cc") place_wall(false); color("#5f6b78") place_straps(true); }
    else if (name == "bars") place_bars();
    else if (name == "base") { color("#5f6b78") place_feet(); color("#b9b4aa") place_end_caps(); }
    else if (name == "cover") place_cover();
    else if (name == "motor") motor_placed();
}
module web_meta() {
    echo(str("PC|dims|", [P, w, links_per_chain, ext_min, ext_max, Rp, N, wrap_len, key_rot(), gear_T, pinion_teeth,
                          motor_ang, CA[0], motor_pos[0], motor_pos[1], plate_x, plate_z0, plate_z1, cap_top + plate_t,
                          side_a1, cover_a1 + motor_len, a_rod, top_size, plates_n, rods_n,
                          // 25: the cartridges, and how many of each bar
                          cart_on ? 1 : 0, Lst, Rc, end_x + (cap_on ? end_t : 0), wing_n, screws_total,
                          // 31: the pieces things are printed in
                          cover_split ? 1 : 0, feet ? 2 * len(foot_xs) : 0, cap_on ? 1 : 0, feet ? foot_t : 0, foot_y, foot_l, split_h ? 1 : 0, straps_n,
                          [for (i = bar_types) [round(bars_left[i][1] - bars_left[i][0]), bars_left[i][2] > 0 ? 1 : 0, bar_count(i)]]]));
    echo(str("PC|export| wings=", wing_n, " bars=", len(bar_types), " cover=", cover_split ? 2 : 1, " caps=", cap_on ? 1 : 0, " feet=", feet ? 1 : 0, " levels=", split_h ? 2 : 1, " |"));
}

module pc_main() {
    pc_report();
    if (part == "assembly") assembly(ext);
    else if (part == "zip_detail") zip_detail(ext);
    else if (part == "link_pair") link_pair();
    else if (part == "rod_stack") rod_stack();
    else if (part == "housing_parts") housing_parts();
    else if (part == "check_fit") check_fit(ext);
    else if (part == "web") web_part(web_name);
    else if (part == "web_meta") web_meta();
    // flat outlines, for cutting from sheet
    else if (part == "dxf_link") link_plate_2d();
    else if (part == "dxf_cap") cap_plate_2d();
    else if (part == "dxf_top") top_plate_2d();
    else if (part == "dxf_sprocket") sprocket_2d();
    else if (part == "dxf_gear") gear_plate_2d();
    else if (part == "dxf_bearing_cap") bearing_cap_2d();
    // the same, and the round parts, as solids for printing
    else if (part == "plate_link") linear_extrude(plate_t) link_plate_2d();
    else if (part == "plate_cap") linear_extrude(plate_t) cap_plate_2d();
    else if (part == "plate_top") linear_extrude(plate_t) top_plate_2d();
    else if (part == "plate_sprocket") linear_extrude(sprocket_t) sprocket_2d();
    else if (part == "plate_gear") gear_plate();
    else if (part == "plate_pinion") pinion();
    else if (part == "plate_bearing_cap") linear_extrude(cap_t) bearing_cap_2d();
    else if (part == "plate_body_plain") mirror([1, 0, 0]) wall_piece(0, false, 0);
    else if (part == "plate_body_drive") wall_piece(0, true, 0);
    else if (part == "plate_body_plain_top") { if (split_h) mirror([1, 0, 0]) wall_piece(0, false, 1); }
    else if (part == "plate_body_drive_top") { if (split_h) wall_piece(0, true, 1); }
    else if (part == "plate_wing") { if (which <= wing_n) translate([-piece_x(which)[0], 0, 0]) wall_piece(which, true, 0); }
    else if (part == "plate_wing_mirror") { if (which <= wing_n) mirror([1, 0, 0]) translate([-piece_x(which)[0], 0, 0]) wall_piece(which, true, 0); }
    else if (part == "plate_wing_top") { if (split_h && which <= wing_n) translate([-piece_x(which)[0], 0, 0]) wall_piece(which, true, 1); }
    else if (part == "plate_wing_mirror_top") { if (split_h && which <= wing_n) mirror([1, 0, 0]) translate([-piece_x(which)[0], 0, 0]) wall_piece(which, true, 1); }
    else if (part == "plate_cover") cover(cover_split ? -1 : 0);
    else if (part == "plate_cover_right") { if (cover_split) cover(1); }
    else if (part == "plate_bar") { if (which <= len(bar_types)) bar(bars_left[bar_types[which - 1]]); }
    else if (part == "plate_end_cap") { if (cap_on) end_cap(split_h ? 0 : -1); }
    else if (part == "plate_end_cap_top") { if (cap_on && split_h) end_cap(1); }
    else if (part == "plate_strap") { if (split_h) strap(); }
    else if (part == "plate_foot") { if (feet) foot(); }
    else if (part == "plate_sleeve") sleeve(2);
    else if (part == "plate_sleeve_short") sleeve(1);
    else if (part == "plate_hub_plain") hub_plain();
    else if (part == "plate_hub_drive") hub_drive();
    else if (part == "plate_axle_spacer") axle_spacer_part();
}
