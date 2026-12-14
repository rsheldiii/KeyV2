include <square.scad>

function skin_rounded_square(size, delta, progress) =
  rounded_rectangle(size - delta * progress, $corner_radius, corner_steps());

// old module name, kept for scripts that call it directly
module rounded_square_shape(size, delta, progress, center = true) {
  if ($key_shape_type == "flat_sided_square") {
    polygon(skin_flat_sided_square_shape(size, delta, progress));
  } else {
    polygon(skin_rounded_square(size, delta, progress));
  }
}
