include <../includes.scad>

/* vector_legend() drops a vector file (svg or dxf) onto a key the same way
   legend() drops text. The first argument is the file, the second is the [x, y]
   position relative to center (same magic scale as text legends). `size` is the
   width of the artwork in mm; the height keeps the file's aspect ratio.

   The file goes straight to import(), which runs from src/features/legends.scad.
   An absolute path is the reliable choice. The bare "heart.svg" below works
   because OpenSCAD falls back to looking next to this file, but it prints a
   "found in document root" deprecation notice when it does.

   As with text legends, everything is inset by $inset_legend_depth unless
   $outset_legends is set, and all legends on a key must be inset or outset
   together. import() only reads vector *fills*, so expand strokes and outline
   any text before exporting the file.
*/

// one centered logo, inset
translate_u(0, 0) dcs_row(1) vector_legend("heart.svg", size=9) key();

// raised instead of cut in
translate_u(1, 0) {
  $outset_legends = true;
  dcs_row(1) vector_legend("heart.svg", size=9) key();
}

// stacks with text legends, and takes a position offset
translate_u(2, 0) dcs_row(1)
  legend("fn", [0.6, -0.9], size=4)
  vector_legend("heart.svg", [-0.4, 0.3], size=6)
  key();

// dxf works too (heart.dxf ships next to this file), and there's a
// front_vector_legend() for the front face.
translate_u(3, 0) dcs_row(1)
  front_vector_legend("heart.dxf", size=5)
  vector_legend("heart.dxf", size=9)
  key();
