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

// stem positions along one axis of a key `length` units long: one every 1u,
// centered, and just the one in the middle for anything under 2u
function pos_stem_positions(length) =
  [for (i = [0 : max(1, floor(length)) - 1]) $unit * (i - (max(1, floor(length)) - 1) / 2)];

// A point-of-sale (POS) key has a stem on every 1u of its length, each one on
// its own switch, so a 2u key sits on two switches and pushes both.
// Useful for replacing two ortho keys with one, such as a taller Enter on a
// Planck or a wider backspace on a split-backspace board.
// Reads the key's size, so it goes inside the sizing modifier: 2u() pos() key()
// With a switch under every 1u there is nothing for a stabilizer to do, and the
// ones backspace() and friends add would run into the stems
module pos() {
  $stabilizer_type = "disable";
  $stem_positions = [for (x = pos_stem_positions($key_length), y = pos_stem_positions($key_height)) [x, y]];
  children();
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
