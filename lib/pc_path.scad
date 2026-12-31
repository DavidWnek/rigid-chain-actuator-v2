// ---------------------------------------------------------------------------
//  Where the chain goes.
//
//  Global frame: the column rises along +Z on the Z axis, the rods lie along Y.
//  Chain A is on the -X side; chain B is its mirror image, half a pitch higher.
//  s is distance along chain A's rod path: 0 where the chain leaves the
//  sprocket (the "sprocket line", Z = 0), positive up the column.  Below that
//  it wraps a quarter of the sprocket and runs straight out along the floor,
//  then, with cartridges, turns up through half a circle and comes back.
// ---------------------------------------------------------------------------

function path_A(s) =
    s >= 0          ? [-w / 2, s]
  : s >= -wrap_len  ? CA + Rp * [cos(s / Rp * 180 / PI), sin(s / Rp * 180 / PI)]
  : let (u = -s - wrap_len)
    (!cart_on || u <= Lst)  ? [CA[0] - u, -Rp]
  : u <= Lst + PI * Rc      ? let (a = -90 - (u - Lst) / Rc * 180 / PI) [x_turn + Rc * cos(a), -Rp + Rc + Rc * sin(a)]
  :                           [x_turn + (u - Lst - PI * Rc), -Rp + 2 * Rc];

// path position of the rod one pitch further down the chain (bisection on chord length)
function prev_s(s, lo = undef, hi = undef, n = 26) =
    let (l = is_undef(lo) ? s - 1.35 * P : lo,
         h = is_undef(hi) ? s - 0.98 * P : hi,
         m = (l + h) / 2)
    n == 0 ? m
  : norm(path_A(m) - path_A(s)) > P ? prev_s(s, m, h, n - 1)
  :                                    prev_s(s, l, m, n - 1);

function chain_s(s0, n) = n == 0 ? [s0] : concat([s0], chain_s(prev_s(s0), n - 1));

// sprocket rotation (degrees) that puts a seat under whichever rod is on the arc
function on_arc(ss, i = 0) =
    i >= len(ss) ? 0
  : (ss[i] <= 0 && ss[i] >= -wrap_len) ? ss[i] / Rp * 180 / PI
  : on_arc(ss, i + 1);

// put a link (drawn in its own frame, lower rod on the origin) between two rod positions
module place_link(D, U) {
    translate([D[0], 0, D[1]]) rotate([0, atan2(U[0] - D[0], U[1] - D[1]), 0]) children();
}

// Chain A with its top rod at height s0.  first/last limit which links are
// drawn; a rod is drawn with the link below it, and the bottom rod with the
// last link.
module chain(s0, kind = "A", first = 0, last = 1e9, plates = true, hw = true) {
    n  = links_per_chain;
    ss = chain_s(s0, n);
    if (plates) for (i = [max(0, first):min(n - 1, last)])
        color(kind == "A" ? "#e8b23a" : "#3aa0c8")
            place_link(path_A(ss[i + 1]), path_A(ss[i])) link_plates(own_lane(kind, i));
    if (hw) for (j = [max(0, first):min(n, last + (last >= n - 1 ? 1 : 0))])
        translate([path_A(ss[j])[0], 0, path_A(ss[j])[1]]) rod_hw(rod_sleeves(kind, j, n));
}

module chain_A(ext, first = 0, last = 1e9, plates = true, hw = true) { chain(ext, "A", first, last, plates, hw); }
module chain_B(ext, first = 0, last = 1e9, plates = true, hw = true) {
    mirror([1, 0, 0]) chain(ext + P / 2, "B", first, last, plates, hw);
}
