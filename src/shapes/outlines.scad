// 2D keycap outlines as lists of points, counter-clockwise.
// every shape is defined here once: the skin hull feeds these straight to
// skin(), and key_shape() draws them with polygon()

// direction of the outward normal of the edge a->b of a counter-clockwise polygon
function edge_normal_angle(a, b) = atan2(a.x - b.x, b.y - a.y);

// grows a convex counter-clockwise polygon outwards by r, rounding the corners.
// always returns len(points) * (steps + 1) points, so slices line up in skin()
function rounded_convex(points, r, steps) =
  r <= 0 ? points :
  let(n = len(points))
  [
    for (i = [0:n - 1])
      let(
        point = points[i],
        from = edge_normal_angle(points[(i + n - 1) % n], point),
        sweep = (edge_normal_angle(point, points[(i + 1) % n]) - from + 360) % 360
      )
      for (j = [0:steps])
        let(angle = from + sweep * j / steps) point + r * [cos(angle), sin(angle)]
  ];

function rounded_rectangle(size, radius, steps) =
  rounded_convex(rectangle_profile(size - [radius, radius] * 2), radius, steps);

// outward normals of the two elliptical sides of a bowed rectangle.
// a, b are the half width and height between the corners, bow the bulge
function right_side_normal(t, b, bow) =
  let(v = [b * cos(t), bow * sin(t)]) v / norm(v);
function top_side_normal(u, a, bow) =
  let(v = [bow * cos(u), a * sin(u)]) v / norm(v);

// finds where the arc of a corner of radius r touches the right side (at angle
// t of its ellipse) and the top side (at angle u), and where its center is
function bowed_corner(a, b, bow, r, t, u, iterations = 10) =
  let(
    right = right_side_normal(t, b, bow),
    top = top_side_normal(u, a, bow),
    cx = a + bow * cos(t) - r * right.x,
    cy = b + bow * sin(u) - r * top.y
  )
  iterations == 0 ? [t, u, [cx, cy]] :
  bowed_corner(a, b, bow, r,
    asin(min(1, (cy + r * right.y) / b)),
    acos(min(1, (cx + r * top.x) / a)),
    iterations - 1);

// a rectangle whose sides bow out by `bow` and whose corners have radius
// `radius`: the SA / DSA top. size is measured at the middle of each side
function bowed_rectangle(size, bow, radius, steps) =
  let(
    r = max(radius, 0.001),
    a = size.x / 2 - bow,
    b = size.y / 2 - bow,
    corner = bowed_corner(a, b, bow, r, asin((b - r) / b), acos((a - r) / a)),
    t = corner[0],
    u = corner[1],
    from = right_side_normal(t, b, bow),
    to = top_side_normal(u, a, bow),
    from_angle = atan2(from.y, from.x),
    to_angle = atan2(to.y, to.x),
    // the top right quadrant, excluding the middles of the two sides
    quadrant = concat(
      [for (i = [1:steps - 1]) let(s = t * i / steps) [a + bow * cos(s), b * sin(s)]],
      [for (j = [0:steps])
        let(angle = from_angle + (to_angle - from_angle) * j / steps)
          corner[2] + r * [cos(angle), sin(angle)]],
      [for (i = [1:steps - 1]) let(s = u + (90 - u) * i / steps) [a * cos(s), b + bow * sin(s)]]
    ),
    count = len(quadrant)
  )
  concat(
    [[size.x / 2, 0]], quadrant,
    [[0, size.y / 2]], [for (i = [count - 1:-1:0]) [-quadrant[i].x, quadrant[i].y]],
    [[-size.x / 2, 0]], [for (p = quadrant) -p],
    [[0, -size.y / 2]], [for (i = [count - 1:-1:0]) [quadrant[i].x, -quadrant[i].y]]
  );

function regular_polygon_points(diameter, sides) =
  [for (i = [0:sides - 1]) let(angle = 360 / sides * (i + 0.5))
    diameter / 2 * [cos(angle), sin(angle)]];
