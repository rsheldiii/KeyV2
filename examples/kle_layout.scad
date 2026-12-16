include <../includes.scad>
include <../src/layouts/kle.scad>

// paste the "raw data" tab of keyboard-layout-editor.com into this box in the
// Customizer. Leave it empty to see the sample below. The default has to stay
// empty: the Customizer stops reading parameters at the first curly brace, even
// one inside a string
kle_data = "";

module kle_key() {
  if ($kle_h >= 2) {
    stabilized(vertical=true) key();
  } else if ($kle_w >= 2) {
    stabilized(mm=$kle_w >= 6 ? 50 : 12) key();
  } else {
    key();
  }
}

// written in a file rather than pasted, every quote needs a backslash
sample = "[\"Esc\",\"1\",\"2\",{w:2},\"Bksp\"],[{w:1.5},\"Tab\",\"Q\",\"W\",{w:1.5},\"E\"]";

kle_layout(kle_data == "" ? sample : kle_data)
  u($kle_w) uh($kle_h) dcs_row(min($kle_row + 1, 4)) legend($kle_legend) kle_key();
