#!/usr/bin/env python3
"""Pictures of what a change does to the keys.

Renders the cases in run.py from this checkout and from a base commit, and
writes a page showing each one that came out differently: before, after, and an
overlay with removed material in red and added material in green, seen from
above and below. This is for looking at, not a test: it always exits 0.

    python3 tests/images.py                       # against origin/master
    python3 tests/images.py --base HEAD~1 -k sa
    OPENSCAD=/path/to/openscad python3 tests/images.py --slow

OpenSCAD 2021.01 needs a display to draw images; 2026.11 does not.
"""
import argparse
import concurrent.futures
import filecmp
import html
import io
import json
import math
import os
import struct
import subprocess
import sys
import tarfile
import tempfile

sys.dont_write_bytecode = True
import run

# the underside view turns the key over rather than moving the camera below
# it, where the light does not reach
VIEWS = (("top", 0), ("underside", 180))
CAMERA_ANGLE = "55,0,25"
KEY = "[0.95, 0.75, 0.2]"
SAME, REMOVED, ADDED = "[0.8, 0.8, 0.8]", "[0.9, 0.1, 0.1]", "[0.1, 0.7, 0.2]"
NEGLIGIBLE = 0.01  # mm3


def triangles(path):
    """the mesh of a binary STL, in an order that does not depend on the file"""
    with open(path, "rb") as handle:
        data = handle.read()
    found = []
    for index in range(struct.unpack("<I", data[80:84])[0]):
        values = struct.unpack_from("<9f", data, 96 + index * 50)
        points = [tuple(round(c, 3) for c in values[i:i + 3]) for i in (0, 3, 6)]
        start = points.index(min(points))
        found.append(tuple(points[start:] + points[:start]))
    return sorted(found)


def openscad_run(args, source, output, extra=()):
    path = output + ".scad"
    with open(path, "w") as handle:
        handle.write(source)
    try:
        subprocess.run([args.openscad, "-o", output, *extra, path],
                       capture_output=True, timeout=args.timeout)
    except subprocess.TimeoutExpired:
        pass
    return os.path.exists(output)


def combine(args, operation, first, second, output):
    """boolean of two STLs. returns the volume, or None if nothing came out"""
    source = f'{operation}() {{ import("{first}"); import("{second}"); }}\n'
    if not openscad_run(args, source, output, ("--export-format", "binstl")):
        return None
    return run.read_stl(output)["volume"]


def draw(args, parts, camera, output):
    pictures = []
    for view, turn in VIEWS:
        (x, y, z), distance = camera
        if turn:
            y, z = -y, -z
        source = "".join(f'rotate([{turn}, 0, 0]) color({color}) import("{stl}");\n'
                         for stl, color in parts)
        picture = f"{output}_{view}.png"
        openscad_run(args, source, picture,
                     ("--imgsize=480,360",
                      f"--camera={x:.3f},{y:.3f},{z:.3f},{CAMERA_ANGLE},{distance:.1f}"))
        pictures.append(os.path.basename(picture))
    return pictures


def framing(meshes):
    """one camera for every picture of a case, so they can be compared"""
    points = [p for mesh in meshes for triangle in mesh for p in triangle]
    low = [min(p[i] for p in points) for i in range(3)]
    high = [max(p[i] for p in points) for i in range(3)]
    centre = [(a + b) / 2 for a, b in zip(low, high)]
    return centre, max(math.dist(low, high), 1) * 2.8


def compare(name, args, base_repo, work):
    """None if unchanged, otherwise what to show for this case"""
    results, stls = {}, {}
    for side, repo in (("before", base_repo), ("after", run.REPO)):
        out_dir = os.path.join(work, side)
        results[side] = run.render(name, args.openscad, out_dir, args.timeout, repo)[1]
        stl = os.path.join(out_dir, name + ".stl")
        if os.path.exists(stl):
            stls[side] = stl
    before, after = results["before"], results["after"]
    same_outcome = all(before.get(f) == after.get(f) for f in ("status", "warns"))
    # most cases give the very same file, which saves reading the meshes
    if same_outcome and len(stls) == 2 and filecmp.cmp(*stls.values(), shallow=False):
        return None
    meshes = {side: triangles(stl) for side, stl in stls.items()}
    if same_outcome and meshes.get("before") == meshes.get("after"):
        return None

    notes = [f"{field}: {before.get(field)} &rarr; {after.get(field)}"
             for field in ("status", "warns", "volume", "size", "parts", "watertight")
             if before.get(field) != after.get(field)]
    overlay = []
    if len(stls) == 2:
        parts = []
        for key, operation, first, second, color in (
                ("same", "intersection", "before", "after", SAME),
                ("removed", "difference", "before", "after", REMOVED),
                ("added", "difference", "after", "before", ADDED)):
            output = os.path.join(args.out, f"{name}_{key}.stl")
            volume = combine(args, operation, stls[first], stls[second], output)
            parts.append((key, output, color, volume))
        removed, added = parts[1][3], parts[2][3]
        if same_outcome and max(removed or 0, added or 0) < NEGLIGIBLE \
                and before.get("volume") == after.get("volume"):
            return {"name": name, "triangles_only": True}
        notes.append(f"removes {removed or 0:.2f} mm&sup3;, "
                     f"adds {added or 0:.2f} mm&sup3;")
        overlay = [(stl, color) for _, stl, color, volume in parts
                   if volume is not None]

    pictures = {}
    if meshes:
        camera = framing(meshes.values())
        for side, stl in stls.items():
            pictures[side] = draw(args, [(stl, KEY)], camera,
                                  os.path.join(args.out, f"{name}_{side}"))
        if overlay:
            pictures["overlay"] = draw(args, overlay, camera,
                                       os.path.join(args.out, f"{name}_overlay"))
    return {"name": name, "notes": notes, "pictures": pictures}


def page(args, total, changes):
    shown = [c for c in changes if not c.get("triangles_only")]
    retriangulated = [c["name"] for c in changes if c.get("triangles_only")]
    lines = [
        "<!doctype html><meta charset=utf-8><title>What changed</title>",
        "<style>body{font-family:sans-serif;margin:2em}img{width:100%}"
        "table{width:100%;max-width:1500px;table-layout:fixed}</style>",
        f"<h1>{len(shown)} of {total} cases changed against "
        f"{html.escape(args.base)}</h1>",
        "<p>Overlay: red was removed, green was added. Stripes all over mean the "
        "surface moved by a hair; the mm&sup3; figures say how much.</p>",
    ]
    for change in shown:
        lines.append(f"<h2>{html.escape(change['name'])}</h2>")
        lines.append(f"<p>{'<br>'.join(change['notes'])}</p>")
        lines.append("<table><tr><th>before<th>after<th>overlay")
        for row, _ in enumerate(VIEWS):
            cells = []
            for side in ("before", "after", "overlay"):
                picture = change["pictures"].get(side)
                cells.append(f"<td><img src='{picture[row]}' alt='{side}'>"
                             if picture else "<td>nothing to show")
            lines.append("<tr>" + "".join(cells))
        lines.append("</table>")
    if retriangulated:
        lines.append("<h2>Same shape, different triangles</h2><p>"
                     + ", ".join(retriangulated))
    with open(os.path.join(args.out, "index.html"), "w") as handle:
        handle.write("\n".join(lines) + "\n")
    return len(shown)


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--openscad", default=os.environ.get("OPENSCAD", "openscad"))
    parser.add_argument("--base", default="origin/master", help="commit to compare with")
    parser.add_argument("--out", default="test-images", help="where to write the page")
    parser.add_argument("--slow", action="store_true", help="include slow cases")
    parser.add_argument("-k", metavar="TEXT", help="only cases containing TEXT")
    parser.add_argument("-j", type=int, default=max(1, (os.cpu_count() or 2) // 2))
    parser.add_argument("--timeout", type=int, default=1800)
    args = parser.parse_args()
    args.out = os.path.abspath(args.out)
    os.makedirs(args.out, exist_ok=True)

    names = [n for n in list(run.CASES) + list(run.FILES)
             if (args.slow or n not in run.SLOW) and (not args.k or args.k in n)]
    # rendering everything twice is only worth it if a key could have changed
    if subprocess.run(["git", "-C", run.REPO, "diff", "--quiet", args.base,
                       "--", "*.scad"]).returncode == 0:
        page(args, len(names), [])
        print(f"no .scad files differ from {args.base}")
        return 0
    with tempfile.TemporaryDirectory() as work:
        base_repo = os.path.join(work, "base")
        for directory in (base_repo, os.path.join(work, "before"),
                          os.path.join(work, "after")):
            os.makedirs(directory)
        archive = subprocess.run(["git", "-C", run.REPO, "archive", args.base],
                                 check=True, capture_output=True).stdout
        with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
            tar.extractall(base_repo, filter="data")
        with concurrent.futures.ThreadPoolExecutor(args.j) as pool:
            changes = [c for c in pool.map(
                lambda n: compare(n, args, base_repo, work), names) if c]
        count = page(args, len(names), changes)

    print(f"{count} of {len(names)} cases changed: {args.out}/index.html")
    return 0


if __name__ == "__main__":
    sys.exit(main())
