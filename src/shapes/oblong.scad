function skin_oblong_shape(size, delta, progress) =
  let(
    current = size - delta * progress,
    // .025 keeps the rectangle being rounded from having zero width
    radius = min(current.x, current.y) / 2 - .025
  )
  rounded_rectangle(current, radius, corner_steps());
