// The whole keycap as one polyhedron: walls, a filleted rim and a dished top, with
// no minkowski, hull or dish subtraction. Used when $hull_shape_type is "mesh".
//
// It reads the same variables as the other hulls, so it works with any profile:
// the outline comes from $key_shape_type ($corner_radius and the sculpting
// functions included), and the top from $total_depth, $top_tilt, $top_skew and
// the $dish_* variables. On top of those it has
//   $wall_curve     1 is a straight wall, above 1 curves in toward the top
//   $rim_fillet     radius of the rounding between the walls and the top
//   $dish_flatness  0 is a plain dish, towards 1 the middle flattens out

MESH_SPACING = 1.2; // longest edge left in an outline
MESH_WALL = 14;
MESH_FILLET = 6;
MESH_TOP = 9;

// numpy's interp: xs must be increasing, and x is clamped to its ends
function mesh_interp(x, xs, ys, i = 0) =
  x <= xs[0] ? ys[0] :
  i >= len(xs) - 1 ? ys[len(xs) - 1] :
  x <= xs[i + 1] ? ys[i] + (ys[i + 1] - ys[i]) * (x - xs[i]) / max(xs[i + 1] - xs[i], 1e-9) :
  mesh_interp(x, xs, ys, i + 1);

// how many pieces each edge of an outline needs. the dish can only curve where
// there are points, and most outlines have none along their straight sides
function mesh_counts(points) =
  [for (i = [0 : len(points) - 1])
    let(length = norm(points[(i + 1) % len(points)] - points[i]))
    // some outlines repeat a point, and the zero area faces that makes upset CGAL
    length < 0.01 ? 0 : ceil(length / MESH_SPACING)];

function mesh_resample(points, counts) =
  [for (i = [0 : len(points) - 1]) if (counts[i] > 0) for (s = [0 : counts[i] - 1])
    points[i] + (points[(i + 1) % len(points)] - points[i]) * (s / counts[i])];

// shrinks an outline about centre so its sides move in by distance. stretching each
// axis keeps a convex outline convex, where stepping every point in square to the
// edge folds over wherever the edge bends tighter than the step
function mesh_inset(points, centre, distance) =
  distance == 0 ? points :
  let(
    xs = [for (p = points) p.x],
    ys = [for (p = points) p.y],
    sx = 1 - 2 * distance / (max(xs) - min(xs)),
    sy = 1 - 2 * distance / (max(ys) - min(ys))
  )
  [for (p = points) centre + [(p.x - centre.x) * sx, (p.y - centre.y) * sy]];

// how much of the dish depth is left at a point: 0 in the middle, 1 at the rim
// of the dish and beyond. u and v run -1 to 1 across the dish
function mesh_dish_curve(x, y, w, h) =
  let(
    f = $dish_flatness,
    u = x / (w / 2),
    v = y / (h / 2),
    diagonal = (w * w + h * h) / 4,
    blend = function (square, quart) (1 - f) * square + f * quart
  )
  min(1,
    $dish_type == "cylindrical" ? blend(u * u, pow(u, 4)) :
    $dish_type == "sideways cylindrical" ? blend(v * v, pow(v, 4)) :
    $dish_type == "spherical" || $dish_type == "old spherical" ?
      blend((x * x + y * y) / diagonal, (pow(x, 4) + pow(y, 4)) / pow(diagonal, 2)) :
    blend((u * u + v * v) / 2, (pow(u, 4) + pow(v, 4)) / 2));

// height of the dished, tilted top above point p, for a top depth mm up. the dish
// is sized and placed by the outside of the key, for the inside too
function mesh_top_z(p, depth) =
  let(
    centre = [$top_skew_x, $top_skew],
    dish_centre = centre + [$dish_skew_x + $dish_offset_x, $dish_skew_y],
    dished = $dish_type != "disable" && $dish_type != "flat",
    left = dished ? 1 - mesh_dish_curve(p.x - dish_centre.x, p.y - dish_centre.y,
      top_total_key_width() + $dish_overdraw_width,
      top_total_key_height() + $dish_overdraw_height) : 0,
    dish =
      dished ? ($inverted_dish ? 1 : -1) * $dish_depth * left :
      $dish_type == "flat" ? -$dish_depth : 0,
    tilt_y = tan(-$top_tilt / $key_height),
    tilt_x = $double_sculpted ? tan($top_tilt_y / $key_length) : 0
  )
  depth + (p.y - centre.y) * tilt_y + (p.x - centre.x) * tilt_x + dish;

// the middle of the front wall a fraction t of the way up, as [y, z]
function mesh_front_point(t) =
  let(
    e = pow(t, max($wall_curve, 0.3)),
    shrink = $height_difference - (
      $key_shape_type == "sculpted_square" ? side_sculpting(e) : 0),
    y = -(total_key_height(0) - shrink * e) / 2 + $top_skew * e,
    rim_y = -top_total_key_height() / 2 + $top_skew
  )
  [y, t * mesh_top_z([$top_skew_x, rim_y], $total_depth)];

module mesh_shape_hull(thickness_difference, depth_difference) {
  assert($dish_type != "3d surface", "the mesh hull cannot draw a 3d surface dish");

  // the inside of the key is the outside's outlines moved in, not smaller ones
  // drawn afresh: a bowed side may have no room for the same corner radius at a
  // smaller size. ISO enter sizes its own inside, as its L shape won't just shrink
  own_inside = $key_shape_type == "iso_enter";
  inset = own_inside ? 0 : thickness_difference / 2;
  size = [total_key_width(0), total_key_height(0)]
    - (own_inside ? [thickness_difference, thickness_difference] : [0, 0]);
  delta = [$width_difference, $height_difference];
  centre = [$top_skew_x, $top_skew];
  depth = $total_depth - depth_difference;
  // a corner radius of 0 would give some outlines fewer points than others
  radius = max($corner_radius, 0.01);
  fillet = max(0.02, min($rim_fillet, min(size.x - delta.x, size.y - delta.y) / 4 - inset));

  function top_z(p) = mesh_top_z(p, depth);

  function outline(progress, outline_size, corner) =
    let($corner_radius = corner)
    skin_key_shape(outline_size, delta, progress, thickness_difference);

  counts = mesh_counts(outline(0, size, radius));

  // the wall's outline once a fraction t of the way up
  function ring(t) =
    let(e = pow(t, max($wall_curve, 0.3)))
    mesh_inset(
      [for (p = mesh_resample(outline(e, size, radius), counts)) p + centre * e],
      centre * e, inset);

  rim = ring(1);
  n = len(rim);
  rim_z = [for (p = rim) top_z(p)];
  rings_t = [for (k = [0 : MESH_WALL - 1]) ring(k / (MESH_WALL - 1))];
  // walls[j] is the path up the wall at point j of the outline
  walls = [for (j = [0 : n - 1])
    [for (k = [0 : MESH_WALL - 1]) [rings_t[k][j].x, rings_t[k][j].y, k / (MESH_WALL - 1) * rim_z[j]]]];

  // distance along each wall from the corner down to each of its points
  function down(path) =
    [for (i = 0, d = 0; i < len(path); d = i + 1 < len(path) ? d + norm(path[len(path) - 1 - i] - path[len(path) - 2 - i]) : d, i = i + 1) d];

  function on_wall(path, z) =
    let(zs = [for (p = path) p.z])
    [mesh_interp(z, zs, [for (p = path) p.x]), mesh_interp(z, zs, [for (p = path) p.y]), z];

  // where each wall stops and its fillet starts
  start = [for (path = walls)
    let(d = down(path), back = [for (i = [0 : len(path) - 1]) path[len(path) - 1 - i]])
    [mesh_interp(fillet, d, [for (p = back) p.x]),
     mesh_interp(fillet, d, [for (p = back) p.y]),
     mesh_interp(fillet, d, [for (p = back) p.z])]];

  corner = [for (j = [0 : n - 1]) walls[j][MESH_WALL - 1]];
  // the fillet ends on the rim's outline, moved in by its radius
  inner = mesh_inset(rim, centre, fillet);
  end = [for (p = inner) [p.x, p.y, top_z(p)]];

  rings = concat(
    [for (k = [0 : MESH_WALL - 1]) let(t = k / (MESH_WALL - 1))
      [for (j = [0 : n - 1]) on_wall(walls[j], t * start[j].z)]],
    [for (k = [1 : MESH_FILLET - 1]) let(s = k / (MESH_FILLET - 1))
      [for (j = [0 : n - 1]) (1 - s) * (1 - s) * start[j] + 2 * s * (1 - s) * corner[j] + s * s * end[j]]],
    [for (k = [1 : MESH_TOP - 1]) let(s = 1 - k / MESH_TOP)
      [for (p = inner) let(xy = centre + (p - centre) * s) [xy.x, xy.y, top_z(xy)]]]
  );

  count = len(rings);
  points = concat([for (r = rings) each r], [[centre.x, centre.y, top_z(centre)]]);
  faces = concat(
    // bottom
    [[for (j = [0 : n - 1]) j]],
    [for (k = [0 : count - 2], j = [0 : n - 1])
      let(a = k * n + j, b = k * n + (j + 1) % n)
      each [[a, b + n, b], [a, a + n, b + n]]],
    [for (j = [0 : n - 1]) [(count - 1) * n + j, count * n, (count - 1) * n + (j + 1) % n]]
  );

  polyhedron(points, faces, convexity = 6);
}
