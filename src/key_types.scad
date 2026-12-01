include <functions.scad>
use <key_sizes.scad>
use <key_transformations.scad>

module spacebar() {
  $inverted_dish = $dish_type != "disable";
  $dish_type = $dish_type != "disable" ? "sideways cylindrical" : "disable";
  6_25u() stabilized(mm=50) children();
}

module lshift() {
  2_25u() stabilized() children();
}

module rshift() {
  2_75u() stabilized() children();
}

module backspace() {
  2u() stabilized() children();
}

module enter() {
  2_25u() stabilized() children();
}

module numpad_enter() {
  2uh() stabilized(vertical=true) children();
}

module numpad_plus() {
  numpad_enter() children();
}

module numpad_0() {
  backspace() children();
}

module stepped_caps_lock() {
  u(1.75) {
    $stem_positions = [[-5, 0]];
    children();
  }
}

// A point-of-sale (POS) enter key has two stems, one on each
// of two switches beneath it, positioned on a 1U grid.
// Useful for replacing two ortho keys in a column with a
// single, 2U-high key, such as adding a taller Enter key to
// a Planck.
module pos_enter() {
  2uh() {
    $stem_positions = [[0, 9.5], [0, -9.5]];
    children();
  }
}

// A point-of-sale (POS) space bar has two stems, one on each
// of two switches beneath it, positioned on a 1U grid.
// Useful for replacing two keys with a single, 2U-wide key,
// such as adding a wider "backspace" key to a keyboard with
// a split backspace layout.
module pos_space() {
  2u() {
    $stem_positions = [[9.5, 0], [-9.5, 0]];
    children();
  }
}

module iso_enter() {
  $key_length = 1.5;
  $key_height = 2;

  $dish_offset_x = -(unit_length(1.5) - unit_length(1.25))/2;

  /* $top_tilt = 0; */
  $stem_support_type = "disable";
  $key_shape_type = "iso_enter";
  $hull_shape_type = "skin";
  $linear_extrude_height_adjustment = 19.05 * 0.5;
  // this equals (unit_length(1.5) - unit_length(1.25)) / 2
  /* $dish_overdraw_width = 2.38125; */

  render() {
    stabilized(vertical=true) {
      children();
    }
  }
}
