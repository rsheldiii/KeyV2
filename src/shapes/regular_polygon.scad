function skin_regular_polygon_shape(size, delta, progress, sides=6) =
  // https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/undersized_circular_objects
  let(diameter = (size.x - delta.x * progress - $corner_radius * 2) / cos(180 / sides))
  rounded_convex(
    regular_polygon_points(diameter, sides),
    $corner_radius,
    ceil(30 / sides)
  );

module regular_polygon_shape(size, delta, progress, sides=6){
  // https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/undersized_circular_objects
  fudge = 1/cos(180/sides);
  diameter = (size.x - delta.x * progress - $corner_radius*2) * fudge;
  offset(r=$corner_radius) rotate([0,0,360/sides/2]) circle(d = diameter, $fn=sides);
}
