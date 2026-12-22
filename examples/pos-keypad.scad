include <../includes.scad>

// Example keypad with a POS space and a POS enter.

// Point-of-sale keycaps have a stem on every 1u of their length, so you push
// one switch per unit when you press them.

// When using POS keycaps, you may want to use lighter springs in the switches
// underneath to avoid needing an uncomfortable amount of force to press the key.
// If you use tactile or clicky switches, you may want to replace one with a
// linear switch to avoid the feeling of two switches actuating as the key is
// pressed.

dcs_row(0) legend("F2", size=6) key();
translate_u(0,1) dcs_row(0) legend("F1", size=6) key();
translate_u(1,0.5) 2uh() pos() dcs_row(0) legend("DO", size=6) key();
translate_u(0.5,-1) 2u() pos() dcs_row(0) key();
