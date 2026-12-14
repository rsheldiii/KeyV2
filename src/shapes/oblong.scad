function skin_oblong_shape(size, delta, progress) =
  let(
    current = size - delta * progress,
    // the rectangle being rounded needs a nonzero width
    radius = min(current.x, current.y) / 2 - SMALLEST_POSSIBLE
  )
  rounded_rectangle(current, radius, corner_steps());
