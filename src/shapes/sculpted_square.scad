// rounded square shape with additional sculpting functions to better approximate
// SA, DSA and friends: $side_sculpting bows the sides out, $corner_sculpting
// grows the corner radius as you move up the key, and
// $more_side_sculpting_factor curves the sides of the top
function skin_sculpted_square_shape(size, delta, progress) =
  let(extra_side_size = side_sculpting(progress))
  bowed_rectangle(
    size - (delta - [extra_side_size, extra_side_size]) * progress,
    $more_side_sculpting_factor * progress,
    $corner_radius + corner_sculpting(progress),
    corner_steps()
  );
