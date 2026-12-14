module oblong_shape(size, delta, progress) {
  current = size - delta * progress;
  // the square we offset needs a nonzero width: openSCAD draws nothing for a
  // zero-width one
  radius = min(current.x, current.y) / 2 - SMALLEST_POSSIBLE;

  offset(r=radius) {
    square(current - [radius, radius] * 2, center=true);
  }
}
