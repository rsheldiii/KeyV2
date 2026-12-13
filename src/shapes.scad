include <constants.scad>
include <shapes/outlines.scad>
include <shapes/ISO_enter.scad>
include <shapes/sculpted_square.scad>
include <shapes/rounded_square.scad>
include <shapes/square.scad>
include <shapes/oblong.scad>
include <shapes/regular_polygon.scad>

// size: at progress 0, the shape is supposed to be this size
// delta: at progress 1, the keycap is supposed to be size - delta
// progress: how far along the transition you are.
// it's not always linear - specifically sculpted_square
module key_shape(size, delta, progress = 0) {
  if ($key_shape_type == "iso_enter") {
    // drawn its own way: the function version has its origin elsewhere
    ISO_enter_shape(size, delta, progress);
  } else if (shape_fits(size, delta, progress)) {
    polygon(skin_key_shape(size, delta, progress));
  }
}

// false once a slice has shrunk to nothing, which happens to the extra slices
// an inverted dish asks for above the keytop. without this the outline would
// turn inside out
function shape_fits(size, delta, progress) =
  let(
    sculpted = $key_shape_type == "sculpted_square",
    extra = sculpted ? side_sculpting(progress) : 0,
    current = size - (delta - [extra, extra]) * progress,
    rounding =
      sculpted ? $corner_radius + corner_sculpting(progress) + $more_side_sculpting_factor * progress :
      $key_shape_type == "square" ? 0 : $corner_radius
  )
  $key_shape_type == "iso_enter" || min(current.x, current.y) > 2 * rounding + .05;

// the outline of the current $key_shape_type as a list of points
function skin_key_shape(size, delta, progress = 0, thickness_difference = 0) =
  $key_shape_type == "rounded_square" ?
    skin_rounded_square(size, delta, progress) :
  $key_shape_type == "sculpted_square" ?
    skin_sculpted_square_shape(size, delta, progress) :
  $key_shape_type == "square" ?
    skin_square_shape(size, delta, progress) :
  $key_shape_type == "flat_sided_square" ?
    skin_flat_sided_square_shape(size, delta, progress) :
  $key_shape_type == "oblong" ?
    skin_oblong_shape(size, delta, progress) :
  $key_shape_type == "hexagon" ?
    skin_regular_polygon_shape(size, delta, progress) :
  $key_shape_type == "octagon" ?
    skin_regular_polygon_shape(size, delta, progress, sides=8) :
  $key_shape_type == "circular" ?
    skin_regular_polygon_shape(size, delta, progress, sides=36) :
  $key_shape_type == "iso_enter" ?
    skin_iso_enter_shape(size, delta, progress, thickness_difference) :
    echo("Warning: unsupported $key_shape_type");
