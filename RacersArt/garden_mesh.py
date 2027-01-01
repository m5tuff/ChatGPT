"""Small indexed GLB builder for the Checkmate garden. Coordinates are Godot XYZ."""

from math import cos, sin, pi, tau
import struct, json
from functools import lru_cache
import numpy as np

X, Y, Z = np.eye(3)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1.0e-10)


def yaw(a):
    return np.array([[cos(a), 0, sin(a)], [0, 1, 0], [-sin(a), 0, cos(a)]])


@lru_cache(None)
def rgb(code):
    return (np.frombuffer(bytes.fromhex(code), np.uint8) / 255.0) ** 2.2


def col(c):
    return rgb(c) if isinstance(c, str) else np.asarray(c)


def mix(a, b, x):
    return col(a) + (col(b) - col(a)) * np.clip(np.asarray(x), 0, 1)[..., None]


class Mesh:
    def __init__(self):
        self.parts = []
        self.p = np.zeros(3)
        self.r = np.eye(3)
        self.n = 0

    def frame(self, p=(0, 0, 0), r=np.eye(3)):
        self.p = np.asarray(p)
        self.r = r

    def put(self, pts, normals, colors, indices, uv=None):
        pts = np.asarray(pts).reshape(-1, 3)
        if uv is None:
            uv = np.zeros((len(pts), 2))
        self.parts.append(
            (
                pts @ self.r.T + self.p,
                np.asarray(normals).reshape(-1, 3) @ self.r.T,
                np.broadcast_to(col(colors).reshape(-1, 3), pts.shape),
                np.asarray(indices).ravel() + self.n,
                np.asarray(uv).reshape(-1, 2),
            )
        )
        self.n += len(pts)

    def face(self, points, c, uv=None):
        p = np.array(points)
        n = unit(np.cross(p[1] - p[0], p[2] - p[0]))
        self.put(p, [n] * len(p), c, [0, 1, 2, 0, 2, 3] if len(p) == 4 else [0, 1, 2], uv)

    def box(self, p, size, c, r=np.eye(3)):
        corners = np.array(
            [
                [-1, -1, -1],
                [1, -1, -1],
                [1, 1, -1],
                [-1, 1, -1],
                [-1, -1, 1],
                [1, -1, 1],
                [1, 1, 1],
                [-1, 1, 1],
            ]
        )
        ix = np.array([0, 3, 2, 1, 4, 5, 6, 7, 0, 4, 7, 3, 1, 2, 6, 5, 0, 1, 5, 4, 3, 7, 6, 2])
        points = (corners[ix] * size * 0.5) @ r.T + p
        normals = np.repeat(np.array([-Z, Z, -X, X, -Y, Y]) @ r.T, 4, axis=0)
        self.put(points, normals, c, np.arange(6)[:, None] * 4 + [0, 1, 2, 0, 2, 3])

    def grid(self, p, c, uv=None, n=None):
        p = np.asarray(p)
        h, w = p.shape[:2]
        if n is None:
            v, u = np.gradient(p, axis=(0, 1))
            n = unit(np.cross(u, v))
        i = np.arange(h * w).reshape(h, w)[:-1, :-1].ravel()
        self.put(p, n, c, i[:, None] + [0, 1, w + 1, 0, w + 1, w], uv)

    def turn(self, p, profile, c, count=24, a=0, arc=tau, warp=0):
        """Lathe profiles go from base to tip. Repeated radii define mouldings."""
        theta = np.linspace(a, a - arc, count + 1)
        radius, height = np.asarray(profile).T
        x = np.cos(theta)
        z = np.sin(theta)
        dr, dy = np.gradient(radius), np.gradient(height)
        n = unit(np.stack([np.outer(dy, x), np.outer(-dr, np.ones_like(x)), np.outer(dy, z)], 2))
        pts = np.stack([np.outer(radius, x), np.outer(height, np.ones_like(x)), np.outer(radius, z)], 2)
        if warp:
            pts *= 1 + warp * np.sin(theta * 5 + height[:, None] * 1.3)[..., None] * np.array([1, 0, 1])
        self.grid(pts + p, c, n=n)

    def drum(self, p, r, h, c, k=20, top=None):
        if top is None:
            top = r
        self.turn(
            p, [(0, 0), (0.97 * r, 0), (r, 0.02 * h), (top, 0.98 * h), (0.97 * top, h), (0, h)], c, k
        )

    def ball(self, p, rad, c, k=12, m=7):
        a, b = np.meshgrid(np.linspace(0, -tau, k + 1), np.linspace(-pi / 2, pi / 2, m + 1))
        n = np.stack([np.cos(a) * np.cos(b), np.sin(b), np.sin(a) * np.cos(b)], 2)
        self.grid(n * rad + p, c, n=unit(n / rad))


def write_glb(path, models):
    g = dict(
        asset={"version": "2.0"},
        scene=0,
        scenes=[{"nodes": []}],
        nodes=[],
        meshes=[],
        materials=[],
        accessors=[],
        bufferViews=[],
    )
    buf = bytearray()

    def data(arr, typ, shape, bounds=False):
        a = np.ascontiguousarray(arr, dtype={5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[typ])
        info = dict(bufferView=len(g["bufferViews"]), componentType=typ, type=shape, count=len(a))
        if bounds:
            info.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        if typ == 5121:
            info["normalized"] = True
        g["bufferViews"].append(dict(buffer=0, byteLength=a.nbytes, byteOffset=len(buf)))
        buf.extend(a.tobytes())
        buf.extend(bytes(-len(buf) % 4))
        g["accessors"].append(info)
        return len(g["accessors"]) - 1

    for name, obj in models.items():
        p, n, c, f, uv = [np.concatenate(s) for s in zip(*obj.parts)]
        colors = np.round(np.clip(c * 255, 0, 255)).astype("u1")
        v = dict(
            POSITION=data(p, 5126, "VEC3", True),
            NORMAL=data(n, 5126, "VEC3"),
            COLOR_0=data(np.c_[colors, np.full(len(p), 255)], 5121, "VEC4"),
        )
        if np.any(uv):
            v.update(TEXCOORD_0=data(uv, 5126, "VEC2"))
        mid = len(g["meshes"])
        polished = name.startswith(("Ivory", "Onyx", "Royal", "Marble", "Crown"))
        g["materials"].append(
            dict(
                name=name,
                pbrMetallicRoughness=dict(
                    metallicFactor=0.22 if polished else 0, roughnessFactor=0.28 if polished else 0.86
                ),
            )
        )
        g["meshes"].append(
            dict(
                name=name,
                primitives=[
                    dict(
                        attributes=v,
                        indices=data(f, 5123 if len(p) < 65536 else 5125, "SCALAR"),
                        material=mid,
                    )
                ],
            )
        )
        g["nodes"].append(dict(name=name, mesh=mid))
        g["scenes"][0]["nodes"].append(mid)
        print(name, len(p), len(f) // 3)
    g["buffers"] = [dict(byteLength=len(buf))]
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    path.write_bytes(
        struct.pack("<4sIII4s", b"glTF", 2, len(j) + len(buf) + 28, len(j), b"JSON")
        + j
        + struct.pack("<I4s", len(buf), b"BIN\0")
        + buf
    )
