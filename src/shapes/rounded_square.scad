include <square.scad>

function skin_rounded_square(size, delta, progress) =
  rounded_rectangle(size - delta * progress, $corner_radius, corner_steps());
