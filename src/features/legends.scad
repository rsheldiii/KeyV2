module keytext(text, position, font_size, font_face, depth) {
  woffset = (top_total_key_width()/3.5) * position[0];
  hoffset = (top_total_key_height()/3.5) * -position[1];
  translate([woffset, hoffset, -depth]){
    color($tertiary_color) linear_extrude(height=$dish_depth + depth){
      text(text=text, font=font_face, size=font_size, halign="center", valign="center");
    }
  }
}

// like keytext(), but imports a vector file (svg/dxf) instead of rendering text.
// size is the width of the artwork in mm; the height preserves the file's aspect ratio.
module keyimage(file, position, size, depth) {
  woffset = (top_total_key_width()/3.5) * position[0];
  hoffset = (top_total_key_height()/3.5) * -position[1];
  translate([woffset, hoffset, -depth]){
    color($tertiary_color) linear_extrude(height=$dish_depth + depth){
      resize([size, 0, 0], auto=[false, true, false]){
        import(file, center=true, $fn=$vector_legend_fn);
      }
    }
  }
}

module legends(depth=0) {
  if (len($front_legends) > 0) {
    front_of_key() {
      for (i=[0:len($front_legends)-1]) {
        rotate([90,0,0]) keytext($front_legends[i][0], $front_legends[i][1], $front_legends[i][2], $front_legends[i][3], depth);
  	  }
    }
  }
  if (len($legends) > 0) {
    top_of_key() {
      for (i=[0:len($legends)-1]) {
        keytext($legends[i][0], $legends[i][1], $legends[i][2], $legends[i][3], depth);
      }
    }
  }
  if (len($front_vector_legends) > 0) {
    front_of_key() {
      for (i=[0:len($front_vector_legends)-1]) {
        rotate([90,0,0]) keyimage($front_vector_legends[i][0], $front_vector_legends[i][1], $front_vector_legends[i][2], depth);
      }
    }
  }
  if (len($vector_legends) > 0) {
    top_of_key() {
      for (i=[0:len($vector_legends)-1]) {
        keyimage($vector_legends[i][0], $vector_legends[i][1], $vector_legends[i][2], depth);
      }
    }
  }
}
