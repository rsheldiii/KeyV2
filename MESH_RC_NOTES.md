# Mesh hull: picking this up on the RC branch

This branch is for the RC line and should not merge into `master`. There is no RC
branch yet; retarget the PR when there is one.

The goal: mesh is how keycaps are rendered, and `src/key_profiles/scanned.scad`
is gone, with its numbers moved into the profiles they belong to.

## 1. Break down `src/hulls/mesh.scad`

- [ ] Replace `mesh_interp` with the built-in `lookup()`, which also does clamped
      linear interpolation. Check how it treats repeated keys first.
- [ ] `wall_progress(t)`: `pow(t, max($wall_curve, 0.3))` is written twice.
- [ ] `top_centre()`: `[$top_skew_x, $top_skew]` is built in three places.
- [ ] `has_dish()`: `mesh_top_z` and `top_of_key` each test the dish type their own way.
- [ ] Generic helpers, to live outside the mesh file: resample a closed outline
      (`mesh_counts` + `mesh_resample`), scale an outline in about a point
      (`mesh_inset`), distance along a path (`down`), quadratic Bezier (inline in the
      fillet rings), stitch rings into polyhedron faces. See whether
      `libraries/skin.scad` can do the stitching.
- [ ] Split the body of `mesh_shape_hull` into wall, fillet and top ring functions.
- [ ] `mesh_front_point` works the wall out again from the key's dimensions, and only
      knows `sculpted_square` side sculpting. Get it from the same outline the hull
      uses.
- [ ] Make each dish a height function in its own file under `src/dishes/`, instead
      of the chain in `mesh_dish_curve`.
- [ ] Turn `MESH_SPACING`, `MESH_WALL`, `MESH_FILLET` and `MESH_TOP` into settings, or
      drive them from `$height_slices` and `$shape_facets`.

## 2. Dissolve `scanned.scad`

- [ ] OEM, SA, MT3, DSA and grid numbers into their profile files; KAT is a new one.
- [ ] Every profile needs rows 0 to 5. Scanned so far: OEM 0 1 2 4 5, SA 1 3 4,
      MT3 0 1 2 4, KAT 1 to 4, DSA and grid one each. `scanned_row("oem")` fails
      today because row 3 is missing.
- [ ] Which physical cap is which row is a guess from height and tilt. Check against
      the caps. The KAT order is arbitrary.
- [ ] Decide between the scanned and existing values where they differ (bottom size,
      dish depth, tilt, height).
- [ ] Add KAT to `key_profile()` and the customizer list.
- [ ] Profiles with no scan (DCS, DSS, ASA, cherry, G20, hipro, XDA, hex,
      typewriter, polygons) need a `$rim_fillet` and `$wall_curve`. Right now they all
      get the global default.
- [ ] SA and MT3 change dish depth, corner growth, fillet and wall curve from row to
      row, not smoothly. Refitting is separate work.

## 3. Make mesh the default

- [ ] Default `$hull_shape_type` to mesh, then delete the hull, skin and linear
      extrude paths along with the branch in `shape()`.
- [ ] `key_types.scad` (ISO enter) and `grid.scad` set other hull types.
- [ ] `$rounded_key` and minkowski: `$rim_fillet` should replace them. G20 and the
      `rounded()` transformation turn them on.
- [ ] `dished()` and `envelope()` still trim stems when `$stem_inset < 0`.
- [ ] `top_placement` and `top_of_key` treat the top as a flat plane lowered by the
      dish depth. Check legends, outset legends and the key bump against the real
      surface.
- [ ] `inner_shape` turns the dish off by setting `$dish_type` for flat insides.
      Pass that to the hull as an argument.
- [ ] Every `$key_shape_type` on mesh. Tested: sculpted square, ISO enter, hexagon.
- [ ] Dish types: `3d surface` asserts, `squared scoop` and `old spherical` are
      only approximated.

## 4. Easy to forget

- [ ] `bowed_corner` in `shapes/outlines.scad` can fold a corner inside out when the
      side bow is large next to the size and corner radius. Mesh works around it; the
      library function is unfixed, and `skin` uses it too.
- [ ] Front legends now use the mesh wall on every hull type. On mesh, DCS and OEM
      cut the intended depth, and DSA, SA and MT3 cut somewhat shallow. On the old
      hulls, DCS and OEM cut about 0.1 mm too deep.
- [ ] The tests did not notice front legends moving: volume within tolerance, same
      size. Add a check on how much a legend cuts.
- [ ] Flipping the default changes nearly every baseline. Look at renders before
      accepting them.
- [ ] MT3 and some SA corners look more creased than the real caps.
- [ ] A 2u cap held out of the fit misses by 0.8 mm using the OEM settings.
- [ ] Nothing has been printed. Check fit, walls and stems.
- [ ] The fitting scripts are not in the repo, and they carry a Python copy of the
      mesh geometry that has to change along with it.
- [ ] README, CHANGELOG and customizer descriptions.
- [ ] Other RC plans that touch this: `object()` profile tables, unified shape
      definitions, `$stem_slop = undef`, slop renamed to tolerance.
