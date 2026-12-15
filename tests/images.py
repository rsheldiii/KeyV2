#!/usr/bin/env python3
"""Pictures of what a change does to the keys.

Renders the cases in run.py from this checkout and from a base commit, and
writes a page listing each one that came out differently and how far its surface
moved, with pictures: before, after, and an overlay with removed material in red
and added material in green, seen from above and below. This is for looking at,
not a test: it always exits 0.

--smoke still compares and lists every case, but only draws the ones in run.py's
smoke set and the few that moved furthest.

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
import random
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
ROUNDING = 0.001  # mm, what triangles() rounds to
SAMPLES = 20000  # points per mesh to measure from, enough for one key
FURTHEST = 10  # how many of the furthest movers --smoke draws regardless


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


def to_triangle(p, a, b, c):
    """distance from a point to a triangle (Ericson, Real-Time Collision
    Detection 5.1.5)"""
    def sub(u, v):
        return (u[0] - v[0], u[1] - v[1], u[2] - v[2])

    def dot(u, v):
        return u[0] * v[0] + u[1] * v[1] + u[2] * v[2]

    def along(u, v, t):
        return (u[0] + t * v[0], u[1] + t * v[1], u[2] + t * v[2])

    ab, ac, ap = sub(b, a), sub(c, a), sub(p, a)
    d1, d2 = dot(ab, ap), dot(ac, ap)
    if d1 <= 0 and d2 <= 0:
        return math.dist(p, a)
    bp = sub(p, b)
    d3, d4 = dot(ab, bp), dot(ac, bp)
    if d3 >= 0 and d4 <= d3:
        return math.dist(p, b)
    vc = d1 * d4 - d3 * d2
    if vc <= 0 and d1 >= 0 and d3 <= 0:
        return math.dist(p, along(a, ab, d1 / ((d1 - d3) or 1)))
    cp = sub(p, c)
    d5, d6 = dot(ab, cp), dot(ac, cp)
    if d6 >= 0 and d5 <= d6:
        return math.dist(p, c)
    vb = d5 * d2 - d1 * d6
    if vb <= 0 and d2 >= 0 and d6 <= 0:
        return math.dist(p, along(a, ac, d2 / ((d2 - d6) or 1)))
    va = d3 * d6 - d5 * d4
    if va <= 0 and d4 - d3 >= 0 and d5 - d6 >= 0:
        t = (d4 - d3) / (((d4 - d3) + (d5 - d6)) or 1)
        return math.dist(p, along(b, sub(c, b), t))
    total = (va + vb + vc) or 1
    return math.dist(p, along(along(a, ab, vb / total), ac, vc / total))


def samples(mesh, other):
    """corners and face centres of mesh that are not also in the other one"""
    corners = {p for t in mesh for p in t} - {p for t in other for p in t}
    faces = set(mesh) - set(other)
    centres = [tuple(sum(c) / 3 for c in zip(*t)) for t in faces]
    found = sorted(corners) + sorted(centres)
    # also puts them in an order that finds the large distances early
    return random.Random(0).sample(found, min(len(found), SAMPLES))


def furthest(mesh, other, worst=0):
    """how far the point of mesh that is furthest from the other surface is, or
    worst if none is further than that"""
    points = samples(mesh, other)
    if not points:
        return worst
    extent = max(max(p[i] for t in other for p in t) -
                 min(p[i] for t in other for p in t) for i in range(3))
    size = max(0.5, extent / 100)
    grid = {}
    for triangle in other:
        spans = [range(math.floor(min(axis) / size), math.floor(max(axis) / size) + 1)
                 for axis in zip(*triangle)]
        for x in spans[0]:
            for y in spans[1]:
                for z in spans[2]:
                    grid.setdefault((x, y, z), []).append(triangle)

    def nearest(point, triangles_):
        best = math.inf
        for triangle in triangles_:
            best = min(best, to_triangle(point, *triangle))
            if best <= worst:  # can not raise the maximum
                break
        return best

    for point in points:
        cell = [math.floor(c / size) for c in point]
        best = math.inf
        # look in ever wider shells of cells until nothing closer can be left
        for ring in range(6):
            shell = (triangle
                     for x in range(-ring, ring + 1)
                     for y in range(-ring, ring + 1)
                     for z in range(-ring, ring + 1)
                     if max(abs(x), abs(y), abs(z)) == ring
                     for triangle in grid.get((cell[0] + x, cell[1] + y, cell[2] + z), ()))
            best = min(best, nearest(point, shell))
            if best <= max(worst, ring * size):
                break
        else:  # a long way off: ask every triangle
            best = nearest(point, other)
        worst = max(worst, best)
    return worst


def openscad_run(args, work, source, output, extra=()):
    path = os.path.join(work, os.path.basename(output) + ".scad")
    with open(path, "w") as handle:
        handle.write(source)
    try:
        subprocess.run([args.openscad, "-o", output, *extra, path],
                       capture_output=True, timeout=args.timeout)
    except subprocess.TimeoutExpired:
        pass
    return os.path.exists(output)


def combine(args, work, operation, first, second, output):
    """boolean of two STLs. returns the volume, or None if nothing came out"""
    source = f'{operation}() {{ import("{first}"); import("{second}"); }}\n'
    if not openscad_run(args, work, source, output, ("--export-format", "binstl")):
        return None
    return run.read_stl(output)["volume"]


def draw(args, work, parts, camera, output):
    pictures = []
    for view, turn in VIEWS:
        (x, y, z), distance = camera
        if turn:
            y, z = -y, -z
        source = "".join(f'rotate([{turn}, 0, 0]) color({color}) import("{stl}");\n'
                         for stl, color in parts)
        picture = f"{output}_{view}.png"
        openscad_run(args, work, source, picture,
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
    """None if unchanged, otherwise what changed about this case"""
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

    moved = None
    if len(meshes) == 2 and all(meshes.values()):
        moved = furthest(meshes["after"], meshes["before"],
                         furthest(meshes["before"], meshes["after"]))
    notes = [f"{field}: {before.get(field)} &rarr; {after.get(field)}"
             for field in ("status", "warns", "volume", "size", "parts", "watertight")
             if before.get(field) != after.get(field)]
    retriangulated = (same_outcome and moved is not None and moved <= ROUNDING
                      and before.get("volume") == after.get("volume"))
    return {"name": name, "moved": moved, "notes": notes, "stls": stls,
            "triangles_only": retriangulated, "pictures": None}


def illustrate(change, args, work):
    """draws the pictures of one changed case, and adds what was removed and added"""
    name, stls = change["name"], change["stls"]
    overlay = []
    if len(stls) == 2:
        parts = []
        for key, operation, first, second, color in (
                ("same", "intersection", "before", "after", SAME),
                ("removed", "difference", "before", "after", REMOVED),
                ("added", "difference", "after", "before", ADDED)):
            output = os.path.join(work, f"{name}_{key}.stl")
            volume = combine(args, work, operation, stls[first], stls[second], output)
            parts.append((output, color, volume))
        change["notes"].append(f"removes {parts[1][2] or 0:.2f} mm&sup3;, "
                               f"adds {parts[2][2] or 0:.2f} mm&sup3;")
        overlay = [(stl, color) for stl, color, volume in parts if volume is not None]

    pictures = {}
    meshes = [triangles(stl) for stl in stls.values()]
    if any(meshes):
        camera = framing([mesh for mesh in meshes if mesh])
        for side, stl in stls.items():
            pictures[side] = draw(args, work, [(stl, KEY)], camera,
                                  os.path.join(args.out, f"{name}_{side}"))
        if overlay:
            pictures["overlay"] = draw(args, work, overlay, camera,
                                       os.path.join(args.out, f"{name}_overlay"))
    change["pictures"] = pictures


def distance_moved(change):
    if change["moved"] is None:
        return "nothing to measure against"
    return f"{change['moved']:.3f} mm"


def ordered(changes):
    """the ones that could not be measured first, then by how far they moved"""
    return sorted((c for c in changes if not c["triangles_only"]),
                  key=lambda c: (c["moved"] is not None, -(c["moved"] or 0), c["name"]))


def page(args, total, changes):
    shown = ordered(changes)
    retriangulated = [c["name"] for c in changes if c["triangles_only"]]
    lines = [
        "<!doctype html><meta charset=utf-8><title>What changed</title>",
        "<style>body{font-family:sans-serif;margin:2em}img{width:100%}"
        "table.pictures{width:100%;max-width:1500px;table-layout:fixed}"
        "td,th{padding:0 1em 0 0;text-align:left}</style>",
        f"<h1>{len(shown)} of {total} cases changed against "
        f"{html.escape(args.base)}</h1>",
        "<p>\"Moved\" is the furthest any corner or face centre is from the other "
        "surface. In the overlays red was removed and green was added; stripes all "
        "over mean the surface moved by a hair.</p>",
        "<table><tr><th>case<th>moved",
    ]
    for change in shown:
        name = html.escape(change["name"])
        link = f"<a href='#{name}'>{name}</a>" if change["pictures"] else name
        lines.append(f"<tr><td>{link}<td>{distance_moved(change)}")
    lines.append("</table>")
    for change in shown:
        if not change["pictures"]:
            continue
        name = html.escape(change["name"])
        lines.append(f"<h2 id='{name}'>{name}</h2>")
        lines.append("<p>" + "<br>".join(
            [f"moved: {distance_moved(change)}"] + change["notes"]) + "</p>")
        lines.append("<table class=pictures><tr><th>before<th>after<th>overlay")
        for row, _ in enumerate(VIEWS):
            cells = []
            for side in ("before", "after", "overlay"):
                picture = change["pictures"].get(side)
                cells.append(f"<td><img src='{picture[row]}' alt='{side}' loading=lazy>"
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
    parser.add_argument("--smoke", action="store_true",
                        help="only draw the smoke set and the furthest movers")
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
            drawn = ordered(changes)
            if args.smoke:
                drawn = [c for i, c in enumerate(drawn)
                         if i < FURTHEST or run.in_smoke(c["name"])]
            list(pool.map(lambda c: illustrate(c, args, work), drawn))
        count = page(args, len(names), changes)

    print(f"{count} of {len(names)} cases changed: {args.out}/index.html")
    return 0


if __name__ == "__main__":
    sys.exit(main())
