TODO:
  * use `skin_key_shape()`, which gives the 2d outline at a given height, to simplify things like the envelope
  * make skin the default, once OpenSCAD releases a version with Manifold
  * dishes add / remove height from keycaps, particularly spherical dishes
    * a bandaid solution would be to allow you to modify where the keytop is along the progression of the keycap
      * you can't just set a new total_depth because of how width_difference and height_difference work
    * the true solution would be to rewrite how the dishes work to make them very graduated at the edges
  * kailh choc has a non-square key unit; should I get that working for layouts etc? 
  * move everything over to layouts requiring a child key
  * add an "errors" or "warnings" or "suggestions" echo section in key.scad, right when the key is being made, so the errors don't get lost / repeated
