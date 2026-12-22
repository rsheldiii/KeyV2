include <../functions.scad>

// How far the vertical tine of the cross is extended past its normal length.
// $cherry_extra_vertical wins when it is set. Otherwise 100, which splits the
// stem into halves for easier fitment, except for the rounded stem: its ring
// is the only bulk it has, so it stays whole (0.6, as it was before v2.3.0).
function cherry_extra_vertical(stem_type) =
  $cherry_extra_vertical != undef ? $cherry_extra_vertical :
  stem_type == "rounded_cherry" ? 0.6 : 100;

module inside_cherry_cross(slop, stem_type = $stem_type) {
  // inside cross
  // translation purely for aesthetic purposes, to get rid of that awful lattice
  translate([0,0,-SMALLEST_POSSIBLE]) {
    linear_extrude(height = $stem_throw) {
      square(cherry_cross(slop, cherry_extra_vertical(stem_type))[0], center=true);
      square(cherry_cross(slop, cherry_extra_vertical(stem_type))[1], center=true);
    }
  }

  // Guides to assist insertion and mitigate first layer squishing
  if ($cherry_bevel){
    for (i = cherry_cross(slop, cherry_extra_vertical(stem_type))) hull() {
      linear_extrude(height = 0.01, center = false) offset(delta = 0.4) square(i, center=true);
      translate([0, 0, 0.5]) linear_extrude(height = 0.01, center = false)  square(i, center=true);
    }
  }
}

module cherry_stem(depth, slop, throw) {
  difference(){
    // outside shape
    linear_extrude(height = depth) {
      offset(r=1){
        square(outer_cherry_stem(slop) - [2,2], center=true);
      }
    }

    inside_cherry_cross($stem_inner_slop);
  }
}
