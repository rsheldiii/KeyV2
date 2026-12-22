use <../key_transformations.scad>
use <../key_profiles.scad>
use <../key_sizes.scad>
use <../key_types.scad>

// sums all values, unless a value is negative, in which case it makes it positive
// dirty hack to allow for large gaps in keysets
function abs_sum(list, x=0) =
  len(list) <= 1 ?
    x + abs(list[0]) :
    abs_sum([for (x = [1: len(list) - 1]) list[x]], x+abs(list[0]));

function 2hands(index, total) = ((index+0.5) % (total/2)) - (total/4);
function cresting_wave(index, total, mod=4) = (index < total/2) ? (((index + 0.5) / total)*mod) : -(mod - ((index + 0.5) / total * mod));
function 1hand(index, total) = (index % (total)) - (total/2);


// chooses between all the sculpting options
// checks if column is smack in middle of row - if so, no sculpting
// since we are zero indexed, the 7th row has an index of 6 and is the center of 13. 6*2+1 = 13
function double_sculpted_column(column, row_length, column_sculpt_profile) =
  (column*2 + 1 == row_length) ?
    0 : (column_sculpt_profile == "2hands") ?
      2hands(column, row_length) : (column_sculpt_profile == "1hand") ?
        1hand(column, row_length) : (column_sculpt_profile == "cresting_wave") ?
          cresting_wave(column, row_length) : 0;

// an entry in a layout list is a width in units, or [width, height] for keys
// taller than one row. Negative numbers are gaps. A tall key sits in the row it
// starts in and hangs down, so the rows below it need a gap where it is
function layout_width(entry) = is_list(entry) ? entry[0] : entry;
function layout_height(entry) = is_list(entry) && len(entry) > 1 ? entry[1] : 1;

// chooses the keycap type from the whole envelope, [width, height] in units
module layout_key_type(width, height) {
  if (height == 1) {
    if (width == 6.25) {
      spacebar() children();
    } else if (width == 2.25) {
      lshift() children();
    } else if (width == 2) {
      backspace() children();
    } else if (width == 2.75) {
      rshift() children();
    } else {
      children();
    }
  } else if (width == 1 && height == 2) {
    numpad_enter() children();
  } else if (width == 1) {
    uh(height) stabilized(vertical = true) children();
  } else {
    uh(height) children();
  }
}

module layout(list, profile="dcs", legends=undef, front_legends=undef, row_sculpting_offset=0, row_override=undef, column_sculpt_profile="2hands", column_override=undef) {
  for (row = [0:len(list)-1]){
    /* echo("**ROW**:", row); */
    row_length = len(list[row]);

    for(column = column_override ? column_override : [0:len(list[row])-1]) {
      row_sculpting = (row_override != undef ? row_override : row) + row_sculpting_offset;
      key_length = layout_width(list[row][column]);
      key_height = layout_height(list[row][column]);
      column_value = double_sculpted_column(column, row_length, column_sculpt_profile);
      column_distance = abs_sum([for (x = [0 : column]) layout_width(list[row][x])]);

      /* echo("\t**COLUMN**", "column_value", column_value, "column_distance", column_distance); */

      // supports negative values for nonexistent keys
      if (key_length >= 1) {
        translate_u(column_distance - (key_length/2), -(row + (key_height - 1) / 2)) {

          key_profile(profile, row_sculpting, column_value) u(key_length) legend(legends ? legends[row][column] : "") front_legend(front_legends ? front_legends[row][column] : "") cherry() { // (row+4) % 5 + 1
          $row = row;
          $column = column;

            layout_key_type(key_length, key_height) {
              if ($children) {
                children();
              } else {
                key();
              }
            }
          }
        }
      }
    }
  }
}

// much simpler, decoupled layout function
// requires more setup - it only does what is in the layout array, which is translate
// and key length. you have to do row / column profile yourself and always pass
// children()
// this is probably the way we'll go forward
module simple_layout(list) {
  for (row = [0:len(list)-1]){
    /* echo("**ROW**:", row); */
    for(column = [0:len(list[row])-1]) {
      key_length = layout_width(list[row][column]);
      key_height = layout_height(list[row][column]);
      column_distance = abs_sum([for (x = [0 : column]) layout_width(list[row][x])]);

      /* echo("\t**COLUMN**", "column_distance", column_distance); */

      // supports negative values for nonexistent keys
      if (key_length >= 1) {
        translate_u(column_distance - (key_length/2), -(row + (key_height - 1) / 2)) {
          u(key_length) { // (row+4) % 5 + 1
            $row = row;
            $column = column;

            layout_key_type(key_length, key_height) children();
          }
        }
      }
    }
  }
}
