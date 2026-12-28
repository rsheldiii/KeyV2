#!/usr/bin/env python3
"""Regression tests for KeyV2.

Renders a matrix of configurations and compares each mesh against
tests/baseline.json: volume, bounding box, part count, watertightness, and
whether OpenSCAD (or the library) warned. No STLs are stored.
To see what a change does to the keys, use tests/images.py.

    python3 tests/run.py                  # compare against the baseline
    python3 tests/run.py -k sa_row        # only cases whose name matches
    python3 tests/run.py --update         # accept the current output
    python3 tests/run.py --slow           # also layouts and rounded keys
    python3 tests/run.py --smoke          # a quicker subset
    OPENSCAD=/path/to/openscad python3 tests/run.py

The baseline records what the library does today, bugs included. When a change
is meant to alter geometry, run with --update and review the baseline diff.

The baseline was made with OpenSCAD 2026.11-RC1. Where 2021.01 differs from it,
that is a bug in how the library runs on 2021.01.
"""
import argparse
import collections
import concurrent.futures
import json
import os
import struct
import subprocess
import sys
import tempfile

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASELINE = os.path.join(REPO, "tests", "baseline.json")

CASES = {}  # name -> scad source appended to includes.scad
FILES = {}  # name -> .scad file in the repo, rendered as-is
SLOW = set()
# files that export only legend text: its extents vary between OpenSCAD builds
TEXT_ONLY = {"file_examples_multimaterial_legend",
             "file_examples_single_extruder_multimaterial_legends"}


def case(name, body, slow=False):
    CASES[name] = body
    if slow:
        SLOW.add(name)


def scad_file(path, slow=False):
    name = "file_" + path.replace("/", "_").replace(".scad", "")
    FILES[name] = path
    if slow:
        SLOW.add(name)


PROFILE_ROWS = {
    "dcs": range(0, 6), "oem": range(0, 6), "dsa": range(0, 6),
    "dss": range(1, 6), "sa": range(1, 6), "asa": range(0, 6),
    "g20": range(0, 6), "hipro": range(0, 6), "mt3": range(0, 6),
    "cherry": range(0, 6), "grid": [1, 3, 5], "typewriter": [1, 3],
    "hex": [1, 3], "hexagon": [1, 3], "octagon": [1, 3],
    "xda": [3],  # the same on every row
}
for profile, rows in PROFILE_ROWS.items():
    for row in rows:
        case(f"profile_{profile}_r{row}", f'key_profile("{profile}", {row}) key();')
case("profile_dsa_out_of_range", "dsa_row(6) key();")

for key_type in ("spacebar lshift rshift backspace enter numpad_enter numpad_plus "
                 "numpad_0 stepped_caps_lock iso_enter").split():
    case(f"type_{key_type}", f"{key_type}() key();")
    case(f"type_{key_type}_sa", f"sa_row(3) {key_type}() key();")

# pos() puts a stem on every 1u of the key; the tines must not fill any stem's hole
case("pos_1u", "pos() key();")
case("pos_2u", "2u() pos() key();")
case("pos_2uh", "2uh() pos() key();")
case("pos_3u", "u(3) pos() key();")
case("pos_2u_2uh", "2u() 2uh() pos() key();")
case("pos_2uh_brim", '2uh() pos() { $stem_support_type="brim"; key(); }')
case("pos_2uh_rounded", "2uh() rounded_cherry() pos() key();")
# named key types turn stabilizers on, which a pos key must not keep
case("pos_backspace", "backspace() pos() key();")
case("pos_numpad_enter", "numpad_enter() pos() key();")

for stem in "cherry alps rounded_cherry box_cherry filled disable choc".split():
    case(f"stem_{stem}", f'$stem_type="{stem}"; key();')
    for support in ("brim", "tines"):
        case(f"stem_{stem}_{support}",
             f'$stem_type="{stem}"; $stem_support_type="{support}"; key();')
# alps() sets its own default slop, like choc(). The Customizer path
# ($stem_type="alps" above) doesn't go through it and uses $stem_slop
case("stem_alps_modifier", "alps() key();")
case("stem_alps_modifier_slop", "alps(0.35) key();")
# the "mesh" hull, one polyhedron per cap, fitted to scanned keycaps
for family, row in [("oem", 0), ("oem", 1), ("oem", 2), ("oem", 4), ("oem", 5),
                    ("sa", 1), ("sa", 3), ("sa", 4), ("mt3", 0), ("mt3", 1),
                    ("mt3", 2), ("mt3", 4), ("kat", 1), ("kat", 2), ("kat", 3),
                    ("kat", 4), ("dsa", 3), ("grid", 3)]:
    case(f"scanned_{family}_{row}", f'scanned_row("{family}", {row}) key();')
case("scanned_2u", 'scanned_row("sa", 3) 2u() key();')
case("scanned_legend", 'scanned_row("sa", 3) legend("A") key();')
# scanned profiles only set ordinary variables, so the usual modifiers apply
case("scanned_spacebar", 'scanned_row("sa", 3) spacebar() key();')
case("scanned_front_legend", 'scanned_row("sa", 3) front_legend("A") key();')
case("scanned_dishless", 'scanned_row("sa", 3) dishless() key();')
# and the other profiles can be drawn with the mesh hull. (2021.01 ignores a
# setting made directly in the block of the module that set it, hence union())
for name, chain in [("dcs_spherical", 'dcs_row(3) union() { $dish_type="spherical"; key(); }'),
                    ("sa", "sa_row(1) key();"), ("mt3", "mt3_row(1) key();"),
                    ("grid", "grid_row(3) key();"), ("iso_enter", "oem_row(3) iso_enter() key();"),
                    ("hexagon", '$key_shape_type="hexagon"; key();'),
                    ("flat_inner", '$inner_shape_type="flat"; sa_row(3) key();'),
                    ("double_sculpted", "$double_sculpted=true; sa_row(2, column=3) key();")]:
    case(f"mesh_{name}", '$hull_shape_type="mesh"; ' + chain)
case("stem_cherry_stabilizer_only", "cherry_stabilizer_stem(6, 0.35, 4);")
# the stem keeps its ring by default and can still be split. A split stem is
# still one part (the cross is only as deep as the throw), so volume tells them apart
case("stem_rounded_cherry_split",
     "$cherry_extra_vertical=100; rounded_cherry_stem(4, 0.35, 4);")
case("stem_rounded_cherry_whole", "rounded_cherry_stem(4, 0.35, 4);")

for support in "flared bars flat disable".split():
    case(f"support_{support}", f'$support_type="{support}"; key();')

for dish in ("cylindrical", "spherical", "sideways cylindrical", "old spherical",
             "3d surface", "flat", "disable", "squared spherical", "squared scoop"):
    case(f"dish_{dish.replace(' ', '_')}", f'$dish_type="{dish}"; key();')

for shape in ("iso_enter sculpted_square rounded_square flat_sided_square square "
              "oblong hexagon octagon circular").split():
    case(f"shape_{shape}", f'$key_shape_type="{shape}"; key();')
    case(f"shapeskin_{shape}",
         f'$key_shape_type="{shape}"; $hull_shape_type="skin"; key();')

# the old shape module names, which scripts outside the repo may still call
SLICE = "([18, 18], [4, 4], 0.5)"
for module in ("square_shape flat_sided_square_shape rounded_square_shape "
               "oblong_shape sculpted_square_shape regular_polygon_shape").split():
    case(f"compat_{module}", f"linear_extrude(1) {module}{SLICE};")
for module in "square_shape rounded_square_shape".split():
    case(f"compat_{module}_flat_sided",
         f'$key_shape_type="flat_sided_square"; linear_extrude(1) {module}{SLICE};')
case("compat_side_rounded_square",
     "linear_extrude(1) side_rounded_square([18, 18], 1);")

# empty shells: wall thickness problems show up directly in the volume
BARE = '$stem_type="disable"; $support_type="disable"; $stabilizer_type="disable"; '
case("shell_hull", BARE + "key();")
case("shell_linear_extrude", BARE + '$hull_shape_type="linear extrude"; key();')
case("shell_hull_square", BARE + '$key_shape_type="square"; key();')
case("shell_skin_square",
     BARE + '$key_shape_type="square"; $hull_shape_type="skin"; key();')
case("shell_hull_sa", BARE + "sa_row(3) key();")
case("shell_skin_sa", BARE + 'sa_row(3) { $hull_shape_type="skin"; key(); }')

case("hull_skin_sa", '$hull_shape_type="skin"; sa_row(1) key();')
for modifier in ("inverted rotated sideways backside frontside upside_down low_profile "
                 "resin bump filled blank dishless flared_support bar_support "
                 "flat_support unsupported_stem brimmed_stem_support "
                 "tined_stem_support choc").split():
    case(f"mod_{modifier}", f"{modifier}() key();")
# rounded() is not covered: its minkowski takes more than 10 minutes to render
case("mod_cherry0", "cherry(0) key();")
case("mod_stabilized_cherry", '2u() stabilized(type="cherry_stabilizer") key();')
case("mod_stabilized_2u", "2u() stabilized() key();")

# modifiers on either side of a profile
for name, modifier in (("inset", "inset(2.5)"), ("low_profile", "low_profile()"),
                       ("spacebar", "spacebar()"), ("choc", "choc()")):
    case(f"order_{name}_outer", f"{modifier} oem_row(3) key();")
    case(f"order_{name}_inner", f"oem_row(3) {modifier} key();")

case("opt_stem_inset_pos", "$stem_inset=1.2; key();")
case("opt_stem_inset_neg", "$stem_inset=-2; key();")
# the protruding stem used to be added after the legend was cut, filling it in
case("opt_stem_inset_neg_legend", '$stem_inset=-3; legend("x", size=9) key();')
case("opt_no_stabilizer", "$stabilizer_type=false; 2u() key();")
case("opt_no_inner", '$inner_shape_type="disable"; key();')
case("opt_dished_inner", '$inner_shape_type="dished"; key();')
case("opt_clearance", "$clearance_check=true; key();")
case("opt_double_sculpt", "$double_sculpted=true; sa_row(2, 3) key();")
case("opt_double_sculpt_skin",
     '$double_sculpted=true; $hull_shape_type="skin"; sa_row(2, 3) key();')
case("opt_outset_legend", '$outset_legends=true; legend("A") key();')
case("legend_top", 'legend("A") key();')
case("legend_front", 'front_legend("A") key();')
case("legend_inset_children", "key(true) { translate([0,0,-1]) cube(2, center=true); }")
case("helper_arrows", 'arrows("dcs");')
# inverted dishes on sculpted shapes carry the sides on past the keytop
for profile in ("dsa", "asa", "hipro", "mt3"):
    case(f"inverted_spacebar_{profile}", f'key_profile("{profile}", 3) spacebar() key();')
case("inverted_sa", "sa_row(3) inverted() key();")
case("inverted_mt3_2u", "mt3_row(1) inverted() 2u() key();")
case("flat_sided_sideways", "dcs_row(1) sideways() key();")
case("len_1_5", "u(1.5) key();")
case("len_2_5", "2_50u() key();")
case("len_3", "u(3) key();")
case("len_6", "u(6) key();")
case("height_2", "2uh() key();")

case("layout_row", 'row_profile("sa") key();')
case("layout_gherkin", 'gherkin_default("dcs") key();', slow=True)
case("layout_60_percent", '60_percent_default("dcs") key();', slow=True)
case("layout_plate", "plate(60_percent_default_layout);")
# the Keebio Quefrency: the macro columns sit 0.25u from the main block, which is
# 19.25u wide in every row, and the halves are a 1u gap apart
case("layout_quefrency", """assert([for (r=quefrency_default_layout) abs_sum(r)] == [19.25, 19.25, 19.25, 19.25, 19.25]);
assert([for (r=quefrency_default_layout) len([for (k=r) if (k >= 1) k])] == [17, 17, 16, 16, 14]);
assert([for (r=quefrency_legends) len(r)] == [for (r=quefrency_default_layout) len(r)]);
quefrency_default("dcs") key();""", slow=True)
# the UHK layouts: every row is 14.5u wide, 63 keys for ANSI and 64 for ISO
for name, count in (("ansi", 63), ("iso", 64)):
    case(f"layout_uhk60v2_{name}", f"""assert(len([for (r=uhk60v2_{name}_layout) each r]) == {count});
assert([for (r=uhk60v2_{name}_layout) r * [for (k=r) 1]] == [14.5, 14.5, 14.5, 14.5, 14.5]);
uhk60v2_{name}("dcs") key();""", slow=True)

scad_file("keys.scad")
scad_file("customizer.scad")
scad_file("src/key.scad")
# keyboard-layout-editor input, as the raw data tab gives it and as a downloaded
# file does. The assert checks each key's position; the cubes check placement
KLE_KEYS = r'''[["Esc", 0, 0, 1, 1, 0, 0, 0, 0, 0], ["Back\\space", 1, 0, 2, 1, 0, 0, 0, 0, 0], ["Enter", 3.25, 0, 1.25, 2, 0, 0, 0, 1.5, 0], ["Tab", 0, 1, 1.5, 1, 0, 0, 0, 0, 1], ["\"\n'", 1.5, 1, 1, 1, 0, 0, 0, 0, 1], ["A", 0, 2, 1, 1, 0, 0, 0, 0, 2], ["N", 7, 3, 1, 1, 15, 6.5, 4, 0, 3], ["space", 8, 3, 2.25, 1, 15, 6.5, 4, 0, 3], ["", 6.5, 4.25, 6.25, 1, 15, 6.5, 4, 0, 4]]'''
for name, data in (("raw", r'''"[{a:4},\"Esc\",{w:2},\"Back\\\\space\",{x:0.25,w:1.25,h:2,w2:1.5,h2:1,x2:-0.25},\"Enter\"],\n[{w:1.5},\"Tab\",\"\\\"\\n'\"],\n[{d:true},\"decal\",{x:-1},\"A\"],\n[{r:15,rx:6.5,ry:4,y:-1,x:0.5},\"N\",{w:2.25},\"space\"],\n[{y:0.25,w:6.25},\"\"]"'''),
                   ("json", r'''"[\n  {\n    \"name\": \"Test\",\n    \"author\": \"nobody\"\n  },\n  [\n    {\n      \"a\": 4\n    },\n    \"Esc\",\n    {\n      \"w\": 2\n    },\n    \"Back\\\\space\",\n    {\n      \"x\": 0.25,\n      \"w\": 1.25,\n      \"h\": 2,\n      \"w2\": 1.5,\n      \"h2\": 1,\n      \"x2\": -0.25\n    },\n    \"Enter\"\n  ],\n  [\n    {\n      \"w\": 1.5\n    },\n    \"Tab\",\n    \"\\\"\\n'\"\n  ],\n  [\n    {\n      \"d\": true\n    },\n    \"decal\",\n    {\n      \"x\": -1\n    },\n    \"A\"\n  ],\n  [\n    {\n      \"r\": 15,\n      \"rx\": 6.5,\n      \"ry\": 4,\n      \"y\": -1,\n      \"x\": 0.5\n    },\n    \"N\",\n    {\n      \"w\": 2.25\n    },\n    \"space\"\n  ],\n  [\n    {\n      \"y\": 0.25,\n      \"w\": 6.25\n    },\n    \"\"\n  ]\n]"''')):
    case(f"kle_{name}", f"""include <{REPO}/src/layouts/kle.scad>
data = {data};
assert(kle_keys(kle_rows(data)) == {KLE_KEYS});
kle_layout(data) cube([$kle_w * 18, $kle_h * 18, 2 + $kle_row], center=true);""")
case("kle_empty", f"""include <{REPO}/src/layouts/kle.scad>
assert(kle_keys(kle_rows("")) == []);
cube(1);""")

scad_file("examples/legends.scad")
scad_file("examples/kle_layout.scad")
scad_file("examples/multimaterial_key_top.scad")
scad_file("examples/multimaterial_legend.scad")
scad_file("examples/print_keycaps_on_their_side.scad")
scad_file("examples/single_extruder_multimaterial_legends.scad")
scad_file("examples/plate_generation.scad")
scad_file("examples/pos-keypad.scad")
scad_file("examples/quefrency.scad", slow=True)

# layout entries can be [width, height]; the key type comes from the whole envelope
case("layout_tall_1x2", 'layout([[[1, 2]]], "dcs") key();')
case("layout_tall_1x2_by_hand", 'key_profile("dcs", 0, 0) numpad_enter() key();')
case("layout_tall_1x3", 'layout([[[1, 3]]], "dcs") key();')
case("layout_tall_2x2", 'layout([[[2, 2]]], "dcs") key();')
case("layout_tall_gap", 'layout([[1, [1, 2]], [1, -1]], "dcs") key();')
case("layout_tall_simple", "simple_layout([[1, [1, 2]], [1, -1]]) key();")
case("layout_entry_helpers", """assert(layout_width(2.25) == 2.25 && layout_height(2.25) == 1);
assert(layout_width([1, 2]) == 1 && layout_height([1, 2]) == 2);
assert(layout_width(-1) == -1 && layout_height(-1) == 1);
key();""")
case("layout_numpad", """assert([for (r=numpad_default_layout) abs_sum([for (k=r) layout_width(k)])] == [4, 4, 4, 4, 3]);
assert(len([for (r=numpad_default_layout) for (k=r) if (layout_width(k) >= 1) k]) == 17);
assert(len([for (r=numpad_default_layout) for (k=r) if (layout_height(k) == 2) k]) == 2);
numpad_default("dcs") key();""", slow=True)
case("layout_numpad_no_legends", 'numpad_no_legends("dcs") key();', slow=True)
scad_file("examples/sa_ergo.scad", slow=True)


def in_smoke(name):
    """A quick subset: one row of each profile, and most other things. Leaves
    out the slowest renders."""
    if name.startswith("profile_"):
        return name.endswith("_r3") and "typewriter" not in name
    if name.startswith(("inverted_", "type_")):
        return name in ("type_iso_enter", "type_spacebar")
    return name not in ("layout_row", "layout_plate", "file_examples_plate_generation")


def read_stl(path):
    """volume, bounding box, connected parts and open edges of a binary STL"""
    with open(path, "rb") as handle:
        data = handle.read()
    count = struct.unpack("<I", data[80:84])[0]
    ids, parent, edges, volume = {}, [], collections.Counter(), 0.0
    low, high = [float("inf")] * 3, [float("-inf")] * 3

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for index in range(count):
        values = struct.unpack_from("<9f", data, 84 + index * 50 + 12)
        points = [values[0:3], values[3:6], values[6:9]]
        corners = []
        for point in points:
            if point not in ids:
                ids[point] = len(parent)
                parent.append(len(parent))
            corners.append(ids[point])
            for axis in range(3):
                low[axis] = min(low[axis], point[axis])
                high[axis] = max(high[axis], point[axis])
        for start, end in ((0, 1), (1, 2), (2, 0)):
            edges[(corners[start], corners[end])] += 1
            parent[find(corners[start])] = find(corners[end])
        a, b, c = points
        volume += (a[0] * (b[1] * c[2] - b[2] * c[1])
                   - a[1] * (b[0] * c[2] - b[2] * c[0])
                   + a[2] * (b[0] * c[1] - b[1] * c[0])) / 6
    return {
        "volume": round(volume, 2),
        "size": [round(high[i] - low[i], 2) for i in range(3)],
        "zmin": round(low[2], 2),
        "parts": len({find(i) for i in range(len(parent))}),
        "watertight": all(edges.get((b, a), 0) == n for (a, b), n in edges.items()),
    }


def warned(log):
    for line in log.splitlines():
        if line.startswith(("WARNING", "ERROR", 'ECHO: "Warning')):
            # customizer.scad is a concatenation, so it reassigns by design
            if "overwritten" not in line:
                return True
    return False


def render(name, openscad, out_dir, timeout, repo=REPO):
    if name in FILES:
        source = os.path.join(repo, FILES[name])
    else:
        source = os.path.join(out_dir, name + ".scad")
        with open(source, "w") as handle:
            handle.write(f"include <{repo}/includes.scad>\n{CASES[name]}\n")
    stl = os.path.join(out_dir, name + ".stl")
    if os.path.exists(stl):
        os.remove(stl)
    try:
        process = subprocess.run(
            [openscad, "--export-format", "binstl", "-o", stl, source],
            capture_output=True, text=True, errors="replace", timeout=timeout)
    except subprocess.TimeoutExpired:
        return name, {"status": "timeout"}
    result = {"status": "ok" if os.path.exists(stl) else "no output",
              "warns": warned(process.stderr)}
    if os.path.exists(stl):
        result.update(read_stl(stl))
    return name, result


def differences(expected, actual, tolerance, size_slack=0.025):
    found = []
    for field in sorted(set(expected) | set(actual)):
        old, new = expected.get(field), actual.get(field)
        if field == "volume" and None not in (old, new):
            same = abs(old - new) <= max(0.5, abs(old) * tolerance)
        elif field in ("size", "zmin") and None not in (old, new):
            pairs = zip(old, new) if field == "size" else [(old, new)]
            same = all(abs(a - b) <= size_slack for a, b in pairs)
        else:
            same = old == new
        if not same:
            found.append(f"{field} {old} -> {new}")
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--openscad", default=os.environ.get("OPENSCAD", "openscad"))
    parser.add_argument("--update", action="store_true", help="write the baseline")
    parser.add_argument("--slow", action="store_true", help="include slow cases")
    parser.add_argument("--smoke", action="store_true", help="a quicker subset")
    parser.add_argument("-k", metavar="TEXT", help="only cases containing TEXT")
    parser.add_argument("-j", type=int, default=max(1, (os.cpu_count() or 2) // 2))
    parser.add_argument("--keep", metavar="DIR", help="keep .scad and .stl files here")
    parser.add_argument("--tolerance", type=float, default=0.001,
                        help="relative volume tolerance")
    parser.add_argument("--timeout", type=int, default=1800)
    args = parser.parse_args()

    names = [n for n in list(CASES) + list(FILES)
             if (args.slow or n not in SLOW) and (not args.smoke or in_smoke(n))
             and (not args.k or args.k in n)]
    baseline = {}
    if os.path.exists(BASELINE):
        with open(BASELINE) as handle:
            baseline = json.load(handle)

    with tempfile.TemporaryDirectory() as temporary:
        out_dir = os.path.abspath(args.keep) if args.keep else temporary
        os.makedirs(out_dir, exist_ok=True)
        with concurrent.futures.ThreadPoolExecutor(args.j) as pool:
            results = dict(pool.map(
                lambda n: render(n, args.openscad, out_dir, args.timeout), names))

    if args.update:
        baseline.update(results)
        known = set(CASES) | set(FILES)
        baseline = {n: r for n, r in baseline.items() if n in known}
        with open(BASELINE, "w") as handle:
            # one case per line keeps baseline diffs readable
            body = ",\n".join(f"  {json.dumps(n)}: {json.dumps(baseline[n])}"
                              for n in sorted(baseline))
            handle.write("{\n" + body + "\n}\n")
        print(f"baseline updated with {len(results)} cases")
        return 0

    failed = 0
    for name in names:
        if name not in baseline:
            found = ["not in the baseline (run with --update)"]
        else:
            found = differences(baseline[name], results[name], args.tolerance,
                                0.2 if name in TEXT_ONLY else 0.025)
        if found:
            failed += 1
            print(f"FAIL {name}: {'; '.join(found)}")
    print(f"{len(names) - failed} passed, {failed} failed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
