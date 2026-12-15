function skin_oblong_shape(size, delta, progress) =
  let(
    current = size - delta * progress,
    // the rectangle being rounded needs a nonzero width
    radius = min(current.x, current.y) / 2 - SMALLEST_POSSIBLE
  )
  rounded_rectangle(current, radius, corner_steps());

module oblong_shape(size, delta, progress) {
  current = size - delta * progress;
  // the square we offset needs a nonzero width: openSCAD draws nothing for a
  // zero-width one
  radius = min(current.x, current.y) / 2 - SMALLEST_POSSIBLE;

  offset(r=radius) {
    square(current - [radius, radius] * 2, center=true);
  }
}
