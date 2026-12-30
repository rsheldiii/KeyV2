// TODO throw not used
module choc_stem(depth, slop, throw){ 
  for (side=[-1, 1]) {
    translate([side * $choc_stem_separation/2, 0, depth/2]) single_choc_stem(depth, slop);
  }
}

module single_choc_stem(depth, slop) {
  cube([$choc_stem.x - slop, $choc_stem.y - slop, depth], center=true);
}
