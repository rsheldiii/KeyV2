include <square.scad>

function skin_rounded_square(size, delta, progress) =
  rounded_rectangle(size - delta * progress, $corner_radius, corner_steps());

module rounded_square_shape(size, delta, progress, center = true) {
  offset(r=$corner_radius, $fa=360/$shape_facets){
    square_shape([size.x - $corner_radius*2, size.y - $corner_radius*2], delta, progress);
  }
}
