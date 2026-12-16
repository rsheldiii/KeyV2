// use skin() instead of successive hulls. much more correct, and looks faster
// too, in most cases. successive hull relies on overlapping faces which are
// not good. But, skin works on vertex sets instead of shapes, which makes it
// a lot more difficult to use
module skin_extrude_shape_hull(thickness_difference, depth_difference, extra_slices = 0 ) {
  skin([
    for (progress = slice_progresses(thickness_difference, extra_slices))
      let(
        skew_this_slice = $top_skew * progress,
        x_skew_this_slice = $top_skew_x * progress,
        depth_this_slice = ($total_depth - depth_difference) * progress,
        tilt_this_slice = -$top_tilt / $key_height * progress,
        y_tilt_this_slice = $double_sculpted ? (-$top_tilt_y / $key_length * progress) : 0
      )
      skin_shape_slice(progress, thickness_difference, skew_this_slice, x_skew_this_slice, depth_this_slice, tilt_this_slice, y_tilt_this_slice)
  ]);
}

// where the slices sit along the key. inverted dishes stick out above the
// keytop, so they need the sides carried on a little past progress 1. skin()
// makes a single solid, so unlike hull it can't run far past: the tilt keeps
// growing until the sides cross each other
function slice_progresses(thickness_difference, extra_slices) =
  concat(
    [for (index = [0:$height_slices]) index / $height_slices],
    extra_slices == 0 ? [] :
    let(
      past = (2 * $dish_depth + 3) / $total_depth,
      size = [total_key_width(0), total_key_height(0)] - [thickness_difference, thickness_difference]
    )
    [
      for (index = [1:$height_slices])
        let(progress = 1 + past * index / $height_slices)
        if (shape_fits(size, [$width_difference, $height_difference], progress)) progress
    ]
  );

function skin_shape_slice(progress, thickness_difference, skew_this_slice, x_skew_this_slice, depth_this_slice, tilt_this_slice, y_tilt_this_slice) =
  transform(
    translation([x_skew_this_slice,skew_this_slice,depth_this_slice]),
    transform(
      rotation([tilt_this_slice,y_tilt_this_slice,0]),
        skin_key_shape([
          total_key_width(0) - thickness_difference,
          total_key_height(0) - thickness_difference,
          ],
          [$width_difference, $height_difference],
          progress,
          thickness_difference
        )
    )
  );
