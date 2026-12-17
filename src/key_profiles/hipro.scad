use <../functions.scad>
include <../settings.scad>

module hipro_row(row=3, column=0) {
  $key_shape_type = "sculpted_square";

  $bottom_key_width = 18.35;
  $bottom_key_height = 18.17;

  $width_difference = ($bottom_key_width - 12.3);
  $height_difference = ($bottom_key_height - 12.65);
  $dish_type = "squared scoop";
  $dish_depth = 0.75;
  $dish_skew_x = 0;
  $dish_skew_y = 0;
  $top_skew = 0;
  $height_slices = 10;

  $corner_radius = 1;
  $more_side_sculpting_factor = 0.4;

  $side_sculpting = function(progress) (1 - progress) * 4.5;
  $corner_sculpting = function(progress) pow(progress, 2);

  $top_tilt_y = side_tilt(column);
  extra_height =  $double_sculpted ? extra_side_tilt_height(column) : 0;

  if (row <= 0){
    $total_depth = 11 + extra_height;
    $top_tilt = 0;
    children();
  } else if (row == 1) {
    $total_depth = 13.7 + extra_height;
    $top_tilt = -13;
    children();
  } else if (row == 2) {
    $total_depth = 11.1 + extra_height;
    $top_tilt = -7;
    children();
  } else if (row == 3) {
    $total_depth = 11.1 + extra_height;
    $top_tilt = -1;
    children();
  } else if (row == 4) {
    $total_depth = 12.25 + extra_height;
    $top_tilt = 7;
    children();
  } else if (row == 5) {
    $total_depth = 9.1 + extra_height;
    $top_tilt = 0;
    children();
  } else {
    children();
  }
}
