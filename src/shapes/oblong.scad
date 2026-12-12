module oblong_shape(size, delta, progress) {
  current = size - delta * progress;
  // .025 keeps the square we offset from having zero width: openSCAD draws
  // nothing for it
  radius = min(current.x, current.y) / 2 - .025;

  offset(r=radius) {
    square(current - [radius, radius] * 2, center=true);
  }
}
