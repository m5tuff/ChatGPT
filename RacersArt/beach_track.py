"""Rebuild Beach Track from m5tuff/GodotKart b3785038 (Godot 3).
Run with python beach_track.py /path/to/GodotKart. Requires NumPy, SciPy and Pillow.
The gap ranges, route correction at the bridge and box rows are for this exact course.
"""

import argparse
from pathlib import Path
from PIL import Image
import io
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter1d as smooth, median_filter
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation
import re, json, struct, numpy as np

cli = argparse.ArgumentParser(description=__doc__)
cli.add_argument("source", type=Path)
cli.add_argument(
    "--output", type=Path, default=Path(__file__).resolve().parents[1] / "GodotRacers"
)
args = cli.parse_args()
root = args.output
assets = args.source / "content/Track/Beach Track"
s = (assets / "beach_track.tscn").read_text()
nodes = re.findall(r'^\[node name="([^"]*)"([^\n]*)\]\n([^\[]*)', s, re.M)


def glb(f):
    b = open(f, "rb").read()
    n = struct.unpack_from("<I", b, 12)[0]
    return json.loads(b[20 : 20 + n]), b[28 + n :]


g, buf = glb(assets / "beach_track.glb")


def acc(i):
    a = g["accessors"][i]
    v = g["bufferViews"][a["bufferView"]]
    return np.frombuffer(
        buf,
        dtype={5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[a["componentType"]],
        offset=v.get("byteOffset", 0) + a.get("byteOffset", 0),
        count=a["count"] * {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]],
    ).reshape(a["count"], -1)


def mesh(n):
    p = g["meshes"][n["mesh"]]["primitives"]
    vs = []
    ts = []
    off = 0
    for a in p:
        v = acc(a["attributes"]["POSITION"])
        vs.append(
            Rotation.from_quat(n.get("rotation", [0, 0, 0, 1])).apply(
                v * n.get("scale", [1] * 3)
            )
            + n.get("translation", [0] * 3)
        )
        ts.append(acc(a["indices"]).reshape(-1, 3).astype(int) + off)
        off += len(v)
    return np.vstack(vs), np.vstack(ts)


scene = (args.source / "Scenes/Tracks/Beach_track.tscn").read_text()
path = np.fromstring(
    re.search(r'"points": PoolVector3Array\( (.*?) \)', scene)[1], sep=","
).reshape(-1, 9)[:, 6:]


def samples(line, resolution=0.6):
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]
    return CubicSpline(d, line, bc_type="periodic")(np.arange(0, d[-1], resolution))


line = samples(samples(path, 0.2).tolist() + [path[0].tolist()])


def normals(line):
    t = np.roll(line, -1, axis=0) - np.roll(line, 1, axis=0)
    right = np.cross(t, [0, 1, 0])
    return right / np.linalg.norm(right, axis=1)[:, None]


assert (
    len(line) == 1385
), "The original racing line changed. Review the gap and pickup indices."


# Intersect vertical rays with road triangles and lateral slices with the collision walls.
def cross_sections(line, offsets):
    tri = []
    labels = []
    for node in g["nodes"]:
        if not re.match(
            "road|bridge$|cliff_jump|sand_dune|collision_wall|.*collider", node["name"]
        ):
            continue
        v, t = mesh(node)
        tri.append(v[t])
        labels += [node["name"]] * len(t)
    tr = np.vstack(tri)
    labels = np.array(labels)
    vec = np.cross(tr[:, 1] - tr[:, 0], tr[:, 2] - tr[:, 0])
    wall = labels == "collision_wall01"
    A, B, C = tr.transpose(1, 0, 2).copy()
    B -= A
    C -= A
    inv = 1 / np.where(abs(vec[:, 1]) > 1e-8, -vec[:, 1], 1e-8)
    center = A + (B + C) / 3
    out = []
    walls = []
    tree = cKDTree(center[:, [0, 2]])
    for p, d in zip(line, normals(line)):
        cand = np.array(tree.query_ball_point(p[[0, 2]], 20))
        j = cand[(vec[cand, 1] > 0.00001) & ~wall[cand]]
        x = p[0] + d[0] * offsets[:, None] - A[j, 0]
        z = p[2] + d[2] * offsets[:, None] - A[j, 2]
        u = (x * C[j, 2] - z * C[j, 0]) * inv[j]
        v = (z * B[j, 0] - x * B[j, 2]) * inv[j]
        a, b = np.where((u >= -1e-5) & (v >= -1e-5) & (u + v <= 1.00001))
        h = A[j[b], 1] + B[j[b], 1] * u[a, b] + C[j[b], 1] * v[a, b]
        o = np.full(len(offsets), np.nan)
        order = np.argsort(np.abs(h - p[1]) - 0.7 * (h - p[1]))[::-1]
        o[a[order]] = h[order]
        out.append(o)
        j = cand[wall[cand]]
        q = A[j] - p
        tangent = np.cross([0, 1, 0], d)
        a = np.vstack([q, q + B[j], q + C[j]])
        b = np.vstack([q + B[j], q + C[j], q])
        s = a @ tangent
        t = b @ tangent
        mask = (s * t <= 0) & (s != t)
        pts = a[mask] + (b[mask] - a[mask]) * (s[mask] / (s[mask] - t[mask]))[:, None]
        lat = pts[(pts[:, 1] > -3.5) & (pts[:, 1] < 4)] @ d
        walls.append(
            [np.min(np.r_[lat[lat > 0], 20]), np.min(np.r_[-lat[lat < 0], 20])]
        )
    return np.array(out), np.array(walls)


S = 2.2
h, w = cross_sections(line, np.arange(-10, 10.01, 0.25))
w = w[:, ::-1]
h[np.abs(h - line[:, 1, None]) > 3] = np.nan
# Track jumps over the lower road between the springs and the palm hill.
for i, j, peak in [(424, 468, 3.8), (923, 935, 0.28)]:
    h[i : j + 1] = (
        np.linspace(h[i, 40], h[j, 40], j - i + 1)[:, None]
        + peak * np.sin(np.linspace(0, np.pi, j - i + 1))[:, None]
    )

# Keep the racing surface on the bridge rather than the debris above it.
h[785:813, :] = np.linspace(-16.94, -17.32, 28)[:, None] + np.clip(
    np.arange(-40, 41) * 0.018, -0.22, 0.22
)
w[781:816] = np.minimum(w[781:816], 2.65)
w[424:468] = 2.55
w[922:940] = 2.4
w[499:568] = np.maximum(w[499:568], 4.15)
axis = np.arange(len(h))
clean = h[:, 40].copy()
clean = np.interp(axis, axis[np.isfinite(clean)], clean[np.isfinite(clean)])
for side in [-1, 1]:
    width = w[:, int(side > 0)]
    last = clean
    for j in range(1, 41):
        row = h[:, 40 + j * side]
        bad = (~np.isfinite(row)) | (abs(row - last) > 0.29)
        width[bad] = np.minimum(width[bad], j * 0.25 - 0.16)
        row[bad] = last[bad]
        last = row
h[:, 40] = clean
h = smooth(smooth(h, 0.67, axis=0, mode="wrap"), 0.56, axis=1)
w = np.clip(w, 2.1, 5.75)
w = smooth(median_filter(w, size=(7, 1), mode="wrap"), 2.1, axis=0, mode="wrap")
line[:, 1] = h[:, 40]
profile = h[:, 16:65:2]
path = np.column_stack([line, w, profile]) * S
pickups = []
for i in [68, 359, 725, 1143]:
    for d in np.arange(-2, 3) * 1.03:
        p = line[i] + normals(line)[i] * d
        p[1] = np.interp(d, np.arange(-10, 10.01, 0.25), h[i])
        pickups.append((p * S).round(3).tolist())
anchors = []
pads = []
vents = []
for node in g["nodes"]:
    name = node["name"]
    if name.startswith("palm"):
        v = mesh(node)[0]
        p = v[v[:, 1] < v[:, 1].min() + 0.6].mean(0)
        p[1] += 1
        anchors.append((p * S).round(3).tolist())
    if name.startswith("boostpad"):
        p = mesh(node)[0].mean(0)
        i = np.argmin(np.linalg.norm(line - p, axis=1))
        pads.append([int(i), round((normals(line)[i] @ (p - line[i])) * S, 3)])
    if name.startswith("hot_spring_collider"):
        vents.append((mesh(node)[0].mean(0) * S).round(3).tolist())
print(
    len(h),
    np.isnan(path).sum(),
    pads,
    np.max(abs(np.diff(h[:, 40]))),
    np.percentile(w, [0, 20, 50, 100]),
)
with open(root / "road/beach.json", "w") as f:
    json.dump(
        dict(
            scale=S,
            path=path.round(3).tolist(),
            pickups=pickups,
            anchors=anchors,
            pads=pads,
            vents=vents,
        ),
        f,
        separators=(",", ":"),
        allow_nan=False,
    )

# Use the scene transforms, omit hidden helpers and keep the original embedded PBR maps.
visible = {
    name: props
    for name, attrs, props in nodes
    if 'parent="."' in attrs and "visible = false" not in props
}
keep = []
for n in g["nodes"]:
    name = n["name"].replace(".", "")
    if "mesh" not in n or name not in visible or name == "start_positions":
        continue
    t = re.search("transform = Transform\\( (.*?) \\)", visible[name])
    if t:
        values = np.fromstring(t[1], sep=",")
        mat = np.eye(4)
        mat[:3, :3] = values[:9].reshape(3, 3)
        mat[:3, 3] = values[9:]
        n = dict(name=name, matrix=mat.T.flatten().tolist(), mesh=n["mesh"])
    keep.append(n)
g["nodes"] = keep
g["scenes"][0]["nodes"] = list(range(len(keep)))
del g["extensions"]
g["extensionsUsed"] = g["extensionsRequired"] = ["KHR_texture_transform"]
for m in g["materials"]:
    m.pop("extensions", None)
    p = m["pbrMetallicRoughness"]
    p["roughnessFactor"] = max(0.58, p.get("roughnessFactor", 1))
for m in g["meshes"]:
    for p in m["primitives"]:
        if "material" not in p:
            continue
        mat = g["materials"][p["material"]]
        if mat["name"] == "Material.043":
            mat.pop("alphaMode", None)
# Pack the Blender texture atlas into the WebGL budget.
images = {img["bufferView"]: img for img in g["images"]}
out = bytearray()
for i, b in enumerate(g["bufferViews"]):
    start = b.get("byteOffset", 0)
    bits = buf[start : start + b["byteLength"]]
    if i in images:
        img = images[i]
        tex = Image.open(io.BytesIO(bits))
        if max(tex.size) > 1024:
            tex.thumbnail((1024, 1024), Image.Resampling.LANCZOS)
            dst = io.BytesIO()
            if "A" in tex.mode and tex.getextrema()[-1][0] < 255:
                tex.save(dst, format="PNG")
                img["mimeType"] = "image/png"
            else:
                tex.convert("RGB").save(dst, format="JPEG", quality=92, subsampling=0)
                img["mimeType"] = "image/jpeg"
            bits = dst.getvalue()
    b.update(byteOffset=len(out), byteLength=len(bits))
    out.extend(bits)
    out.extend(b"\0" * (-len(out) % 4))
g["buffers"][0]["byteLength"] = len(out)
meta = json.dumps(g, separators=(",", ":")).encode()
meta += b" " * (-len(meta) % 4)
open(root / "tracks/beach.glb", "wb").write(
    struct.pack("<4sIII4s", b"glTF", 2, 28 + len(out) + len(meta), len(meta), b"JSON")
    + meta
    + struct.pack("<I4s", len(out), b"BIN\0")
    + out
)
print(len(out), len(keep))
