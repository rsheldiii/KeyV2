function skin_regular_polygon_shape(size, delta, progress, sides=6) =
  // https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/undersized_circular_objects
  let(diameter = (size.x - delta.x * progress - $corner_radius * 2) / cos(180 / sides))
  rounded_convex(
    regular_polygon_points(diameter, sides),
    $corner_radius,
    ceil(30 / sides)
  );

// old module name, kept for scripts that call it directly
module regular_polygon_shape(size, delta, progress, sides=6) {
  polygon(skin_regular_polygon_shape(size, delta, progress, sides));
}
