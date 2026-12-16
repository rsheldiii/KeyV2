// corollary is hull_shape_hull
// extra_slices unused, only to match argument signatures
module linear_extrude_shape_hull(thickness_difference, depth_difference, extra_slices = 0){
  height = $total_depth - depth_difference;
  // the inner shape of a hollow key is this same shape with thickness_difference
  // taken off the footprint, and keeps the same width and height differences
  bottom_width = total_key_width(thickness_difference);
  bottom_height = total_key_height(thickness_difference);
  width_scale = (bottom_width - $width_difference) / bottom_width;
  height_scale = (bottom_height - $height_difference) / bottom_height;

  translate([0,$linear_extrude_height_adjustment,0]){
    linear_extrude(height = height, scale = [width_scale, height_scale]) {
        translate([0,-$linear_extrude_height_adjustment,0]){
        key_shape([bottom_width, bottom_height], [0, 0]);
      }
    }
  }
}
