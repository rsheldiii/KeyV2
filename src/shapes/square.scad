use <../functions.scad>

function rectangle_profile(size) = [
  [-size.x/2, -size.y/2],
  [size.x/2, -size.y/2],
  [size.x/2, size.y/2],
  [-size.x/2, size.y/2],
];

// how many segments a quarter circle of corner gets
function corner_steps() = ceil($shape_facets / 4);

function skin_square_shape(size, delta, progress) =
  rectangle_profile(size - delta * progress);

// for side-printed keycaps. Any amount of top tilt (on a keycap with a smaller
// top than bottom) makes the left and right side of the keycap convex. This
// shape makes the sides flat by making the top a trapezoid.
function flat_sided_trapezoid(size, delta, progress) = [
  [(-size.x + (delta.x + extra_keytop_length_for_flat_sides()) * progress)/2, (-size.y + delta.y * progress)/2],
  [(size.x - (delta.x + extra_keytop_length_for_flat_sides()) * progress)/2,(-size.y + delta.y * progress)/2],
  [(size.x - (delta.x - extra_keytop_length_for_flat_sides()) * progress)/2, (size.y - delta.y * progress)/2],
  [(-size.x + (delta.x - extra_keytop_length_for_flat_sides()) * progress)/2, (size.y - delta.y * progress)/2]
];

function skin_flat_sided_square_shape(size, delta, progress) =
  rounded_convex(
    flat_sided_trapezoid(size - [$corner_radius, $corner_radius] * 2, delta, progress),
    $corner_radius,
    corner_steps()
  );

// old module names, kept for scripts that call them directly
module square_shape(size, delta, progress) {
  if ($key_shape_type == "flat_sided_square") {
    flat_sided_square_shape(size, delta, progress);
  } else {
    polygon(skin_square_shape(size, delta, progress));
  }
}

module flat_sided_square_shape(size, delta, progress) {
  polygon(flat_sided_trapezoid(size, delta, progress));
}
