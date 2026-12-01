include <../includes.scad>


// Example keypad with POS space and POS enter.

// Point-of-sale keycaps have multiple stems located on a 1U grid,
// so you push two switches when you depress them.

// This lets you replace 

// When using POS keycaps, you may want to alter the switches
// underneath to use lighter springs to avoid requiring an
// uncomfortable amount of force to press the key. If you use
// tactile or clicky switches, you may want to replace one
// with a linear switch to avoid the feeling of two switches
// actuating as the key is pressed.

dcs_row(5) legend("F2", size=6) key();
translate_u(0,1) dcs_row(5) legend("F1", size=6) key();
translate_u(1,0.5) dcs_row(5) pos_enter() legend("DO", size=6) key();
translate_u(0.5,-1) dcs_row(5) pos_space() key();