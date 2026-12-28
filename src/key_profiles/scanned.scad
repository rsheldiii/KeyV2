// Profiles fitted to a 3D scan of real keycaps, drawn with the "mesh" hull (see
// hulls/mesh.scad). They only set ordinary variables, so dishes, legends, stems
// and the key modifiers work on them as usual: scanned_row("sa", 3) spacebar() key();
//
// The rows are identified by their height and tilt, not by any marking, so
// treat the row numbers as provisional. kat rows are numbered in no particular
// order.

use <../functions.scad>
include <../settings.scad>

// name, dish type,
// [bottom width, bottom height, width difference, height difference,
//  corner radius, side bow, dish flatness],
// [dish depth, corner radius growth, rim fillet, wall curve], or undef where
// these change from row to row
SCANNED_PROFILES = [
  ["oem", "cylindrical", [18.15, 17.96, 5.94, 3.59, 1.79, 0.08, 0.23], [0.86, 0.15, 0.54, 1.16]],
  ["sa", "spherical", [18.3, 18.32, 5.52, 5.43, 0.98, 0.76, -0.1], undef],
  ["mt3", "spherical", [17.99, 18.36, 4.77, 5.08, 0.75, 1.34, -0.49], undef],
  ["kat", "spherical", [18.18, 18.18, 5.12, 5.48, 0.52, 0.56, -0.18], [1.08, 0.68, 1.42, 2.05]],
  ["dsa", "spherical", [18.22, 18.2, 6.11, 6.09, 0.33, 0.17, 0.34], [1.31, 2.15, 0.8, 1.51]],
  ["grid", "spherical", [18.18, 18.26, 1.12, 1.22, 2.29, 0.48, -0.5], [0.7, -0.09, 1.61, 1.24]],
];

// name, row, [total depth, top tilt, top skew], followed by the four values
// above for profiles that change them by row
SCANNED_ROWS = [
  ["oem", 0, [11.3, -2.55, 1.21]], // scan cap 2
  ["oem", 1, [9.32, 2.05, 1.32]], // scan cap 4
  ["oem", 2, [8.66, 5.99, 1.45]], // scan cap 5
  ["oem", 4, [9.2, 11.42, 1.56]], // scan cap 6
  ["oem", 5, [9.75, 14.95, 1.82]], // scan cap 7
  ["sa", 1, [15.19, -14.43, -0.09, 0.54, -0.13, 0.71, 1.77]], // scan cap 9
  ["sa", 3, [13.18, -0.54, -0.17, 1.37, 0.56, 0.99, 1.96]], // scan cap 11
  ["sa", 4, [13.44, 6.43, -0.39, 0.88, 0.77, 0.74, 1.75]], // scan cap 10
  ["mt3", 0, [14.92, -13.88, -0.02, 0.97, 2.04, 0.38, 2.06]], // scan cap 15
  ["mt3", 1, [13.54, -8.29, 0.08, 1.22, 1.83, 0.73, 1.7]], // scan cap 16
  ["mt3", 2, [10.95, -5.48, 0.07, 1.58, 1.9, 0.51, 1.46]], // scan cap 17
  ["mt3", 4, [11.68, 14.22, 0.15, 1.42, 1.96, 0.8, 1.58]], // scan cap 19
  ["kat", 1, [10.42, -5.33, 0.64]], // scan cap 22
  ["kat", 2, [9.37, 0.43, 0.61]], // scan cap 23
  ["kat", 3, [10.39, -4.36, -0.7]], // scan cap 24
  ["kat", 4, [11.84, -2.45, 0.45]], // scan cap 21
  ["dsa", 3, [8.85, -0.04, -0.06]], // scan cap 8
  ["grid", 3, [7.68, 1.52, 0.36]], // scan cap 14
];

module scanned_row(profile, row=3, column=0) {
  found = [for (entry = SCANNED_PROFILES) if (entry[0] == profile) entry];
  rows = [for (entry = SCANNED_ROWS) if (entry[0] == profile && entry[1] == row) entry[2]];
  assert(len(rows) == 1, str("no scanned cap for ", profile, " row ", row));

  shape = found[0][2];
  here = rows[0];
  rounding = is_undef(found[0][3]) ? [for (i = [3 : 6]) here[i]] : found[0][3];
  growth = rounding[1];

  $hull_shape_type = "mesh";
  $key_shape_type = "sculpted_square";

  $bottom_key_width = shape[0];
  $bottom_key_height = shape[1];
  $width_difference = shape[2];
  $height_difference = shape[3];
  $corner_radius = shape[4];
  $more_side_sculpting_factor = shape[5];
  $corner_sculpting = function(progress) growth * progress;
  $side_sculpting = function(progress) 0;

  $dish_type = found[0][1];
  $dish_flatness = shape[6];
  $dish_depth = rounding[0];
  $dish_skew_x = 0;
  $dish_skew_y = 0;

  $rim_fillet = rounding[2];
  $wall_curve = rounding[3];

  $top_tilt = here[1];
  $top_skew = here[2];
  $top_tilt_y = side_tilt(column);
  extra_height = $double_sculpted ? extra_side_tilt_height(column) : 0;
  $total_depth = here[0] + extra_height;

  children();
}
