include <../layout.scad>

// the plus and enter are two units tall, so they are [width, height] entries,
// with a gap in the row below each one
numpad_default_layout = [
  [1,1,1,1],
  [1,1,1,[1,2]],
  [1,1,1,-1],
  [1,1,1,[1,2]],
  [2,1]
];

numpad_legends = [
  ["№", "/", "*", "-"],
  ["7", "8", "9", "+"],
  ["4", "5", "6"],
  ["1", "2", "3", "⏎"],
  ["0", "."]
];

module numpad_default(profile) {
  layout(numpad_default_layout, profile, numpad_legends, row_sculpting_offset=1) children();
}

module numpad_no_legends(profile) {
  layout(numpad_default_layout, profile, row_sculpting_offset=1) children();
}
