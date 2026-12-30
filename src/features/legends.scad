module keytext(text, position, font_size, font_face, depth, file) {
  woffset = (top_total_key_width()/3.5) * position[0];
  hoffset = (top_total_key_height()/3.5) * -position[1];
  translate([woffset, hoffset, -depth]){
    color($tertiary_color) linear_extrude(height=$dish_depth + depth){
      if (file == undef) {
        text(text=text, font=font_face, size=font_size, halign="center", valign="center");
      } else {
        resize([font_size, 0, 0], auto=[false, true, false]) import(file, center=true);
      }
    }
  }
}

module legends(depth=0) {
  if (len($front_legends) > 0) {
    front_of_key() {
      for (i=[0:len($front_legends)-1]) {
        rotate([90,0,0]) keytext($front_legends[i][0], $front_legends[i][1], $front_legends[i][2], $front_legends[i][3], depth, $front_legends[i][4]);
  	  }
    }
  }
  if (len($legends) > 0) {
    top_of_key() {
      for (i=[0:len($legends)-1]) {
        keytext($legends[i][0], $legends[i][1], $legends[i][2], $legends[i][3], depth, $legends[i][4]);
      }
    }
  }
}
