// entry point for customizer script. This probably isn't useful to most people,
// as it's just a wrapper that helps generate customizer.scad for thingiverse.

/* [Basic-Settings] */

// what preset profile do you wish to use? disable if you are going to set paramters below
key_profile = "dcs"; // [dcs, oem, dsa, sa, g20, disable]
// what key profile row is this keycap on?
row = 1; // [0:function, 1:number, 2:QWERTY, 3:home, 4:shift, 5:spacebar]

// What does the top of your key say?
legend = "";

$using_customizer = true;

include <src/settings.scad>

include <src/key_sizes.scad>
include <src/key_profiles.scad>
include <src/key_types.scad>
include <src/key_transformations.scad>
include <src/key_helpers.scad>
include <src/key.scad>

key_profile(key_profile, row) legend(legend) {
  key();
}
