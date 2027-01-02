"""Rebuild Sunberry scenery. python3 bay.py [review stage, 1-5]"""

import sys, json
from pathlib import Path
import numpy as np
from garden_mesh import X, Y, Z, Mesh, unit, yaw, pi, tau, sin, cos, rgb, mix, write_glb

root = Path(__file__).resolve().parents[1] / "GodotRacers"
stage = int(sys.argv[1]) if len(sys.argv) > 1 else 5
rng = np.random.default_rng(744)
rand = rng.uniform
p = np.array(json.loads((root / "road/path.json").read_text()))
w = np.array(json.loads((root / "road/widths.json").read_text()))
f = unit(np.roll(p, -1, 0) - np.roll(p, 1, 0))
r = unit(np.cross(f, Y))
models = {}


def group(name):
    global m
    m = models.setdefault(name, Mesh())
    m.frame()


def at(i, x=0, h=0):
    return p[i] + r[i] * x + Y * h


def local(i, x=0, h=0):
    m.frame(at(i, x, h), np.stack([r[i], Y, -f[i]], 1))


def beam(a, b, d, c):
    a, b = np.array(a), np.array(b)
    z = unit(b - a)
    x = unit(np.cross(Y if abs(z[1]) < 0.97 else Z, z))
    m.box((a + b) * 0.5, [d, d, np.linalg.norm(b - a)], c, np.stack([x, np.cross(z, x), z], 1))


def line(points, d, c):
    for a, b in zip(points, points[1:]):
        beam(a, b, d, c)


from scipy.spatial import ConvexHull

ico = unit(
    np.array([np.roll([a, b * 1.618034, 0], j) for a in [-1, 1] for b in [-1, 1] for j in range(3)])
)
triangles = ConvexHull(ico).simplices.copy()
for tri in triangles:
    a, b, c = ico[tri]
    if np.dot(a, np.cross(b - a, c - a)) < 0:
        tri[:] = tri[::-1]


def ball(q, s, c, n=8):
    if n > 7 and np.max(s) < 1 and n != 8:
        m.ball(q, np.broadcast_to(s, 3), c, n, 5)
        return
    # Smooth icosahedra for the small petals and distant hedges.
    axes = np.broadcast_to(s, 3)
    m.put(ico * axes + q, unit(ico / axes), c, triangles)


def hoop(q, radius, d, c, flat=False, n=32):
    a = np.linspace(0, tau, n + 1)
    line(q + np.outer(np.cos(a) * radius, X) + np.outer(np.sin(a) * radius, Z if flat else Y), d, c)


white, gold, navy, red, trim, wood = "fff1d9", "ffab38", "222b51", "da3746", "c8cfe1", "915237"
shelves = []


def crag(x, z, base, top, s, c="8b8791", grass=True):
    a = np.linspace(0, tau, 10)
    rad = rand(0.77, 1.24, len(a))
    rad[-1] = rad[0]
    profile = np.stack([np.cos(a) * rad, 0 * a, -0.86 * np.sin(a) * rad], 1)
    offset = rand(-0.31, 0.31) * X + rand(-0.26, 0.26) * Z
    rings = []
    for v, b in [(0, 1.25), (0.44, 1), (0.89, 0.82), (0.97, 0.69), (1, 0.51), (1, 0.001)]:
        q = [x, base + (top - base) * v, z] + s * (profile * b + offset * v)
        q[:, 1] += s * 0.08 * np.sin(3 * a + v * 5) * b
        rings.append(q)
    if grass:
        shelves.append((x, z, base, top, s, offset))
    for j, (a, b) in enumerate(zip(rings, rings[1:])):
        shade = (
            rgb(c) * (0.54 + j * 0.16) if j < 3 or not grass else rgb("719542") * (0.85 + 0.22 * (j - 3))
        )
        for l in range(9):
            m.face([a[l], a[l + 1], b[l + 1], b[l]], shade * rand(0.79, 1.16))


def cape(name, x, z, s, h):
    group(name)
    for u, v, t, d in [
        (0, 0, 1, 0.46),
        (-0.52, 0.04, 0.65, 0.36),
        (0.44, 0, 0.53, 0.45),
        (0.85, 0.04, 0.3, 0.28),
        (-0.8, 0, 0.32, 0.27),
    ]:
        for j in range(6):
            crag(
                x + s * (u + rand(-0.19, 0.19)),
                z + s * (v + rand(-0.17, 0.17)),
                -8,
                h * t * rand(0.62, 1.13),
                s * d * rand(0.45, 1.07),
                "637595",
            )


# Reserve the retired island dressing's random draws so other scenery stays fixed.
rng.bit_generator.advance(31 * 59 + 13 * 61)
cape("CapriRidge", 320, 174, 59, 46)
cape("ChannelIsle", 388, 545 if stage >= 5 else 471, 86, 35)
# Reserve draws for the former four clusters to keep the other districts fixed.
rng.bit_generator.advance(32 * 61)
former_bluff_offset = len(shelves)


def pinecrest_bluffs():
    # Keep all vertices (and therefore every triangle) outside the portal.
    # The vault extends 10.45 m from its centre, plus a 1.75 m stone rim.
    east_limit = p[420:506, 0].max() + 13.4
    noise = np.random.default_rng(3583).uniform

    def block(x, z, base, top, rx, rz, angle, limit):
        # Split granite with pitched bedding planes, a recessed toe and chipped bevels.
        group("PinecrestOutcrops")
        a = np.arange(24) * tau / 24
        c, s = np.cos(a), -np.sin(a)
        radius = 1 / (c**4 + s**4) ** 0.25
        radius *= (
            1
            + 0.071 * np.sin(3 * a + noise(0, tau))
            + 0.052 * np.cos(5 * a)
            + noise(-0.043, 0.043, len(a))
        )
        profile = np.stack([rx * c * radius, c * 0, rz * s * radius], 1) @ yaw(angle).T
        drift = noise(-0.22, 0.13) * rx * X + noise(-0.2, 0.2) * rz * Z
        dip = 0.11 * profile[:, 0] - 0.08 * profile[:, 2] + noise(-0.048, 0.048, len(a)) * rx
        rings = []
        for t, b in [
            (0, 0.93),
            (0.12, 1.04),
            (0.41, 1),
            (0.72, 0.97),
            (0.88, 0.96),
            (0.965, 0.85),
            (1, 0.68),
            (1.01, 0.36),
        ]:
            q = [x, base + (top - base) * t, z] + drift * t + profile * (b + noise(-0.04, 0.04, (24, 1)))
            q[:, 1] += dip * b
            q[:, 0] = np.maximum(q[:, 0], limit)
            rings.append(q)
        pts = np.array(rings)
        # Blend normals around the chipped edges while retaining the broad planes.
        normals = unit(np.cross(np.roll(pts, -1, 1) - np.roll(pts, 1, 1), np.gradient(pts, axis=0)))
        v = np.arange(7 * 24)
        w = v - v % 24 + (v + 1) % 24
        faces = np.stack([v, w, w + 24, v, w + 24, v + 24], 1)
        m.put(pts, normals, white, faces)
        center = np.mean(pts[-1], axis=0)
        for j in range(24):
            m.face([pts[-1, j - 1], pts[-1, j], center], white)
        return center

    for x, z, h, radius, limit in [
        (71, -152, 42, 8, 56),
        (122, -174, 41, 4.1, 114),
        (180, -154, 54, 8.4, east_limit),
    ]:
        for i in range(7):
            a = tau * i / 7
            scale = radius * noise(0.51, 0.89)
            px = x + radius * cos(a) * 0.94
            pz = z + radius * sin(a)
            high = h + noise(-8, 3)
            block(px, pz, 10, high - 6, scale * 1.17, scale * 1.36, 0.3, limit)
            block(px + 0.7, pz - 0.6, high - 8, high, scale, scale * 1.28, 0.22, limit)
    # Smaller broken spurs step down toward the trees beside the entry.
    for j in range(13):
        x = 171.8 + noise(-0.8, 1.3)
        z = -161 + j * 2.35
        height = 48 - 1.42 * j + noise(-3, 4)
        toe = block(x, z, 13, height - 5, 3.55, 3.8, 0.26, east_limit)
        cap = block(x + 0.58, z - 0.58, height - 7, height, 2.88, 3.25, 0.25, east_limit)
        for point in (toe, cap):
            group("PinesWood")
            for k in range(6):
                q = point + np.array([noise(-2.2, -0.54), noise(-0.39, 0.14), noise(-1.6, 1.6)])
                ball(
                    q,
                    [noise(0.63, 1.24), noise(0.38, 0.97), noise(0.58, 1.02)],
                    ["517e36", "86a543", "6a9637"][k % 3],
                )
        for k in range(3):
            block(
                x - 1.69, z + noise(-2, 2), 15, noise(21, 27), noise(0.84, 1.62), 1.37, 0.48, east_limit
            )
    # Fracture the exposed southwest face into narrower, staggered outcrops.
    for j in range(19):
        x = 170.8 + max(0, j - 11) * 1.32
        z = -159 + min(j, 11) * 1.63 + noise(-0.8, 0.8)
        height = 42 + 6 * sin(0.82 * j) + noise(-3, 4)
        width = noise(1.09, 2.18)
        cap = block(x, z, height - 13, height, width, width * 1.26, noise(-0.6, 0.6), east_limit)
        group("PinesWood")
        for l in range(8):
            a = l * tau / 8
            radius = width * 0.65
            root = cap + np.array([radius * cos(a), -0.13, radius * sin(a)])
            ball(root, [0.98, noise(0.54, 1.08), 0.94], ["578832", "809c34", "96af43", "41833d"][l % 4])
            if l in (2, 3, 4):
                for n in range(1, 5):
                    ball(
                        root + np.array([-0.31, 0.22 - 0.61 * n, 0.62]),
                        np.array([0.44, 0.83, 0.49]) * (1.0 - 0.095 * n),
                        ["688c2d", "487a2b"][l % 2],
                    )


pinecrest_bluffs()


# Narrow towers with a stepped crown leave a window onto the harbour cranes.
def shaft(x, z, h, s, ang, c, steps):
    m.frame([x, 0, z], yaw(ang))
    for j in range(steps):
        a = s * (1 - j * 0.19)
        m.box([0, h * 0.5 + j * 3, 0], [a, h + j * 6, a], c)
        m.box([0, h + j * 6, 0], [a + 0.47, 0.62, a + 0.47], white)
    m.frame()


towers = [
    (-190, -40, 37, 12, 0.68, "476e9a", 3),
    (-202, -66, 31, 13, 0.68, "5488ae", 2),
    (-178, -27, 39, 11, 0.68, "4887ac", 1),
]
group("CampusCrown")
for info in towers:
    shaft(*info)
cape("EasternCape", 95, 352, 78, 43)
cape("OuterSound", -76, 443, 55, 27)
cape("WesternCape", -611, 257, 115, 74)
group("MarinaCrown")
hotels = [
    (-43, 143, 23, 18, 0, "467fb1", 2),
    (-111, 139, 32, 14, 0.1, "5489aa", 2),
    (-285, 127, 23, 14, -0.27, "437195", 1),
]
for info in hotels:
    shaft(*info)
for j in range(16):
    crag(rand(-29, 0), rand(184, 188), -4, rand(-1.9, 0.45), rand(0.81, 2.4), "676073", False)

# Shore rocks and a stepped profile frame the grid from offshore.
cape("GridReef", -177, 300, 28, 8)
for j in range(10):
    crag(rand(-14, 6), rand(182, 185), -4, rand(-0.4, 0.74), rand(0.64, 1.52), "998e80", False)


def facades(spec):
    x, z, h, s, ang, c, steps = spec
    for level in range(steps):
        a = s * (1 - 0.19 * level)
        low = 0 if level == 0 else h + 6 * (level - 1)
        top = h + 6 * level
        for side in range(4):
            m.frame([x, 0, z], yaw(ang + side * pi * 0.5))
            floors = round((top - low) / 3.83)
            for j in range(floors):
                bottom = low + (top - low) * j / floors
                dy = (top - low) / floors
                m.box(
                    [0, bottom + dy * 0.5, a * 0.5 + 0.055],
                    [a - 0.13, dy - 0.22, 0.117],
                    mix("194778", "67b9d1", 0.14 + 0.66 * (bottom / top)),
                )
                m.box([0, bottom, a * 0.5 + 0.18], [a + 0.35, 0.25, 0.45], trim if j % 3 else white)
                for k in range(6):
                    px = (k - 2.5) * a / 6
                    if rand(0, 1) < 0.27:
                        m.box(
                            [px, bottom + dy * 0.39, a * 0.5 + 0.123],
                            [a / 6 - 0.18, dy * 0.66, 0.04],
                            ["598797", "95bfd7", "ffbf6a"][k % 3],
                        )
                    m.box(
                        [px, bottom + dy * 0.89, a * 0.5 + 0.124], [a / 6 - 0.21, 0.09, 0.04], "c4deed"
                    )
            for k in range(7):
                m.box(
                    [(k - 3) * a / 6, (low + top) * 0.5, a * 0.5 + 0.19],
                    [0.32 if k % 3 == 0 else 0.094, top - low, 0.43],
                    white if not k % 3 else navy,
                )
            if level == 0:
                for j in range(6):
                    m.box([-a * 0.49 + j * 0.269, top / 2, a * 0.5 + 0.53], [0.166, top, 0.64], "ae693d")
            m.box([0, top + 0.57, a * 0.5], [a + 0.34, 0.74, 0.58], white)
    m.frame()


def wheel():
    z = unit(-f[1574] * 0.965926 - r[1574] * 0.258819)
    m.frame(at(1574, 38), np.stack([unit(np.cross(Y, z)), Y, z], 1) * np.array([[1], [1.125], [1]]))


def lodge(q, s, a):
    # Stepped white concrete terraces with recessed glazing.
    m.frame(q, yaw(a) * s)
    for j in range(2):
        y = 3.12 * j
        m.box([0, y - 1.6, 0], [12, 3.8, 8], "ab9989" if not j else "30729d")
        m.box([0, y, 1], [14, 0.41, 10], white)
        for k in [-1, 1]:
            m.box([5.67 * k, y + 1.6, 0], [0.54, 3.2, 8], white)
        for k in range(-4, 5):
            m.box([k * 1.25, y + 1.6, 4.22], [0.125, 3.12, 0.18], navy)
        m.box([0, y + 1.57, 4.1], [11.3, 3.13, 0.14], "508aa4")
        m.box([0, y + 0.51, 5.89], [14, 0.69, 0.14], "739dac")
        m.box([0, y + 0.91, 5.89], [14, 0.085, 0.18], white)
    m.box([0, 6.35, 0.23], [14.5, 0.51, 10.4], white)
    m.frame()


if stage >= 2:
    group("CliffVillas")
    lodge([261, 27, 163], 1.28, -1.34)
    lodge([288, 30, 174], 1.75, -1.05)
    lodge([300, 16, 202], 1.42, -0.95)
    group("MillJoinery")
    m.frame([96, 19.5, -119], yaw(-0.18))
    for k in [-1, 1]:
        beam([0, 12.35, 6.35], [k * 8.14, 6.6, 6.35], 0.48, "763327")
        for j in range(1, 5):
            x = k * j * 1.42
            beam([x, 6.38, 6.29], [x, 12.1 - abs(x) * 0.827, 6.29], 0.17, "af4832")
    m.box([0, 6.42, 6.37], [15, 0.43, 0.45], "60251c")
    m.box([0, 8.48, 6.4], [2.25, 2.59, 0.23], wood)
    m.box([0, 8.48, 6.56], [1.83, 2.14, 0.16], "425874")
    for i in [-1, 1]:
        m.box([0.38 * i, 8.48, 6.67], [0.09, 2.23, 0.1], white)
        m.box([1.66 * i, 8.48, 6.54], [0.84, 2.53, 0.1], "9c3425")
    m.frame()
    for x, z, a in [(80, -86, 0.84), (144, -81, -1.85)]:
        m.frame([x, 14, z], yaw(a))
        for h, rad in [(6.52, 6.82), (7.81, 6.84), (17.65, 4.42), (18.42, 4.62)]:
            hoop(Y * h, rad, 0.21, "683930", True)
        for j in range(16):
            v = yaw(j * tau / 16) @ Z
            beam(v * 4.89 + Y * 6.4, v * 3.35 + Y * 17.6, 0.195, wood)
            beam(v * 5.42 + Y * 3.71, v * 6.7 + Y * 6.32, 0.24, "653421")
            beam(v * 6.83 + Y * 6.44, v * 6.83 + Y * 7.83, 0.12, wood)
        m.frame()
    group("BayGlazing")
    for spec in towers + hotels:
        facades(spec)
    # Stronger edge profiles on the glazed skywalk, with a bronze inner truss.
    local(790)
    for side in (-1, 1):
        for y in [8.14, 12.37]:
            m.box([0, y, 2.59 * side], [28, 0.25, 0.35], white)
        for x in range(-13, 14, 2):
            m.box([x, 10.48, side * 2.52], [0.082, 3.54, 0.12], navy)
            m.box([x, 8.84, side * 2.62], [1.68, 0.17, 0.19], gold)
        m.box([side * 16, 13.7, 0], [4.67, 0.43, 5.6], wood)
    m.frame()
    group("WheelTrim")
    wheel()
    for radius, c, d in [(14.15, "dd4927", 0.23), (13.8, gold, 0.17), (2.81, gold, 0.29)]:
        hoop([0, 18, 1.67], radius, d, c, False, 80)
    for j in range(16):
        a = (j + 0.5) * tau / 16
        v = X * cos(a) + Y * sin(a)
        q = Y * 18 + v * 14
        c = ["1863cf", "079d8f", "d72b49", "852398", "fb9421"][j % 5]
        beam(Y * 18 + v * 2.59 + Z * 1.53, Y * 18 + v * 12.69 + Z * 1.53, 0.195, "ff9633")
        for h, width, dy, col in [
            (-1.36, 3.36, 1.09, c),
            (-0.78, 3.46, 0.16, white),
            (0.6, 3.53, 0.42, c),
            (0.36, 3.58, 0.116, white),
        ]:
            m.box(q + [0, h, 1.68], [width, dy, 0.31], col)
        for k in [-1, 1]:
            m.box(q + [k * 1.47, -0.16, 1.65], [0.12, 1.21, 0.17], navy)
    m.frame()
    group("Grandstand")
    local(0)
    for k in (-1, 1):
        # An enamel valance below the checker panels and angled steel outriggers.
        for z in [-1.22, 1.22]:
            line(
                [[k * 11.05, 1, z], [k * 10.47, 4.68, z], [k * 8.24, 6.81, z], [k * 6.42, 6.81, z]],
                0.26,
                navy,
            )
            line(
                [[k * 11.15, 1, z], [k * 10.61, 4.68, z], [k * 8.24, 6.98, z], [k * 6.42, 6.98, z]],
                0.113,
                gold,
            )
            for j in range(4 if stage < 5 else 0):
                x = 5.39 + j * 0.68
                beam([k * x, 5.71, z], [k * (x + 0.48), 6.5, z], 0.086, trim)
                beam([k * x, 6.5, z], [k * (x + 0.48), 5.71, z], 0.086, trim)
            m.box([k * 9.67, 1.44, z], [2.24, 0.23, 0.25], gold)
            for j in range(7):
                ball([k * (8.98 + 0.23 * j), 1.46, z * 1.15], 0.053, white)
        for z in [-1.1, 1.1]:
            line([[k * 6.36, 7.49, z], [k * 2.39, 7.49, z], [0, 8.78, z]], 0.142, gold)
    m.frame()


def thicket(q, s, c):
    for j in range(5):
        a = 2.4 * j
        ball(
            q + s * np.array([0.56 * sin(a), rand(-0.08, 0.32), 0.58 * cos(a)]),
            np.array([0.74, 0.61, 0.71]) * s,
            rgb(c) * rand(0.67, 1.27),
            7,
        )


def spray(q, s, hues):
    # Folded leaves with raised midribs and small flowering umbels.
    ball(q, [0.87 * s, 0.4 * s, 0.81 * s], "51852e")
    for j in range(13):
        a = j * 2.4
        u = np.array([cos(a), 0, sin(a)])
        v = np.cross(Y, u)
        mid = q + s * (u * 0.48 + Y * rand(0.43, 0.88))
        end = mid + s * (0.63 * u - Y * 0.17)
        for k in (-1, 1):
            out = mid + s * (k * v * 0.205 - 0.13 * Y)
            c = ["9bb62a", "5b922d", "467826", "85ad19"][j % 4]
            for tri in [[q, out, mid], [mid, out, end]]:
                m.face(tri, c)
                m.face(tri[::-1], c)
        if j % 3 == 0:
            o = mid + Y * s * 0.083
            for l in range(5):
                ang = tau * l / 5
                ball(
                    o + s * 0.136 * (v * cos(ang) + (0.74 * Y - 0.64 * u) * sin(ang)),
                    s * 0.125,
                    hues[j % len(hues)],
                    5,
                )
            ball(o + 0.08 * s * u, 0.087 * s, "ffbf19", 5)


def palm(q, s, lean):
    tip = q + Y * s + lean

    def trunk(t):
        return q + Y * s * t + lean * (1.9 * t - 0.9 * t * t)

    for j in range(19):
        a, b = trunk(j / 19), trunk((j + 1) / 19)
        u = unit(b - a)
        x = unit(np.cross(u, Z))
        m.frame(a, np.stack([x, u, np.cross(x, u)], 1))
        d = s * (0.038 - 0.016 * j / 19)
        m.drum(
            [0, 0, 0],
            d,
            np.linalg.norm(b - a) * 1.13,
            ["90512a", "ab693c", "97593b"][j % 3],
            10,
            d * 0.86,
        )
        m.frame()
    for j in range(19):
        t = j * 2.4
        u = X * cos(t) + Z * sin(t)
        v = np.cross(u, Y)
        rise = rand(0.206, 0.359)
        stretch = rand(0.31, 0.52) * (1 - 0.019 * j)

        def spine(x):
            return tip + s * (
                x * u * stretch + Y * (rise * x * (1.0 - x) * 2.1 + x * x * (-0.29 + 0.026 * j))
            )

        c = mix("32652c", "c6d335", j / 19)
        line([spine(x) for x in np.linspace(0, 1, 7)], s * 0.007, "94a522")
        for l in range(26):
            a = l / 26
            b = (l + 0.91) / 26
            for k in (-1, 1):

                def leaflet(x):
                    return spine(x) + s * (sin(0.21 + x * 2.74) ** 0.68) * (
                        k * v * 0.047 + u * 0.041 - Y * rand(0.027, 0.047)
                    )

                pts = [spine(a), spine(b), leaflet(b - 0.008), leaflet(a)]
                shade = c * rand(0.66, 1.23)
                m.face(pts, shade)
                m.face(pts[::-1], shade)
    for l in range(6):
        ball(tip + s * np.array([0.052 * cos(l), -0.033, 0.052 * sin(l)]), s * 0.036, "754121")


if stage >= 3:
    # Split exposed shoulders with subordinate buttresses and vegetated benches.
    for index, (x, z, b, h, s, o) in enumerate(shelves.copy()):
        if index == former_bluff_offset:  # Skip the former pine ledges without reseeding later clusters.
            rng.bit_generator.advance(7 * 360)
        if h < 6 or s < 5:
            continue
        if z < 0 and np.min(np.linalg.norm(p[:, [0, 2]] - [x, z], axis=1) - w) < 1.9 * s:
            continue
        label = "Pines" if z < 0 else "Maritime" if x > 150 else "Distant"
        group(label + "Stone")
        for j in range(5):
            a = j * tau / 5 + rand(0, 0.35)
            t = rand(0.3, 0.88)
            dx, dz = s * (np.array([cos(a), sin(a) * 0.81]) * (1.12 - 0.32 * t) + o[[0, 2]] * t)
            y = b + (h - b) * t
            crag(x + dx, z + dz, b, y, s * rand(0.18, 0.37), "807f89", False)
            group(label + "Wood")
            if y > 1:
                thicket(np.array([x + dx, y, z + dz]), s * 0.17, "517f38")
            group(label + "Stone")
        group(label + "Wood")
        thicket(np.array([x, h, z]) + o * s, 0.34 * s, "5e8733")
        for j in range(8):
            a = j * tau / 8
            q = [x, h, z] + s * (o + np.array([0.51 * cos(a), -0.02, 0.43 * sin(a)]))
            ball(q, [s * 0.24, s * 0.16, s * 0.24], ["698a32", "486e36", "729936"][j % 3])
    group("LighthouseBluff")
    rng.bit_generator.advance(22 * 11)  # former island shrubs
    for i in [92, 96, 101, 107, 114, 118, 123, 128]:
        for side in (-1, 1):
            q = at(i, (w[i] + 1.52) * side, 0.34)
            spray(q, rand(0.87, 1.48), ["f32e46", "ff9940", "fff2e4", "f475b7"])
            crag(q[0], q[2], q[1] - 2, q[1] + 0.28, 0.97, "a9a09a", False)
    rng.bit_generator.advance(19 * (2 + 26 * 2 * 3))  # retired center palm
    for x, y, z, s in [
        (147, 0.75, 171, 10),
        (95, 0, 144, 14) if stage < 5 else (93, 0, 143, 11),
    ]:
        palm(np.array([x, y - 1, z]), s, X * 1.52)
    group("Glen")
    for k in [-1, 1]:
        for j in range(14):
            x = 101 + k * rand(5.1, 7.77)
            z = -93 - rand(0, 21)
            crag(x, z, 12, rand(15.7, 18.42), rand(0.83, 2.1), "787574")
    for j in range(22):
        q = np.array([rand(89, 96), rand(17.7, 19.5), rand(-80, -75)])
        crag(q[0], q[2], 11, q[1], 1.61, "858080")
        spray(q, 1.21, ["a38ee4", "626bca", "c788cf", "fff0b9"])
    for j in range(11):
        i = 358 + j * 5
        spray(at(i, w[i] + 1, 0.44), 0.92, ["fffaf0", "ffdb57", "d18ef4", "fd91ad"])
    # Keep the existing random sequence for the other districts.
    rng.bit_generator.advance(6 * 13 * 11 * 3)
    group("MillPines")
    from random import Random
    from sunberry_palm import bark
    from sunberry_pine import pine, spray_geometry
    from branch_wind import card_colors

    def mill_pine(x, y, z, height, spread=0.73):
        scale = height / 10
        seed = Random(int(100 * x + 7900 * z))
        cells = {}
        key = (int(x // 48), int(z // 48))
        crown = (x, y + 5.4 * scale, z, scale)

        def branch(*args):
            spray_geometry(*cells[key], False, crown, *args)

        pine(x, y, z, scale, seed, seed.uniform(0, tau), lambda *args: bark(cells, False, *args), branch)
        points, faces, uv, normals = cells[key]

        # Convert Blender's Z-up coordinates and bottom-origin UVs to glTF.
        def coords(values):
            return np.array(values)[:, [0, 2, 1]] * [1, 1, -1]

        # Keep the new boughs inside the old crowns along the road and mill.
        center = np.array([x, y, z])
        stretch = np.array([spread, 1, spread])
        phases = card_colors(points, uv, faces)
        colors = np.frombuffer(b"".join(phases), dtype=np.uint8).reshape(-1, 4)[:, :3] / 255
        m.put(
            center + (coords(points) - center) * stretch,
            unit(coords(normals) / stretch),
            colors,
            np.array(faces)[:, [0, 1, 2, 0, 2, 3]],
            np.array(uv) * [1, -1] + [0, 1],
        )

    for x, y, z, s in [
        (89, 18, -116, 19),
        (154, 18, -104, 19),
        (82, 22, -131, 28),
    ]:
        mill_pine(x, y, z, s)
    mill_pine(138, 17, -92, 23, spread=0.46)
    group("FacultyPlanting")
    for i in range(763, 784, 2):
        spray(at(i, 0, 0.36), 0.94, ["fa538a", "ffca25", "fff0cc", "ec6557"])
    rng.bit_generator.advance(
        12 * 3 * 13
    )  # Keep rooftop and pier planting stable after removing planters.
    for x, z, h, s, ang, c, steps in towers + hotels:
        for j in range(12):
            t = j * tau / 12
            thicket(
                np.array([x, h + 6 * (steps - 1) + 0.72, z])
                + yaw(ang)
                @ np.array([0.39 * s * cos(t), 0, 0.39 * s * sin(t)])
                * (1 - 0.19 * (steps - 1)),
                1.12,
                "75a035",
            )
    group("PierTropics")
    for j in range(40):
        t = j * tau / 40
        spray(
            at(1574, 38, 1.3) + 11 * (Z * cos(t) + X * sin(t)),
            0.91,
            ["fd2669", "fff8e4", "ffc02f", "8e5ce6", "ec4d25"],
        )
    for i in [1532, 1541, 1550, 1559, 1568, 1577, 1586]:
        spray(at(i, -w[i] - 1.53, 0.81), 1.2, ["ff844c", "b289fa", "fff9e2", "ff5372"])
    group("GridOasis")
    for i in [-49, -37, -20, -9, 4, 10]:
        for k in [-1, 1]:
            local(i, k * (w[i] + 1.87))
            m.box(Y * 0.39, [1.71, 0.89, 2.1], trim)
            m.box(Y * 0.59, [1.76, 0.09, 2.16], gold)
            m.frame()
            spray(at(i, k * (w[i] + 1.87), 0.81), 1.03, ["fb483e", "ffca37", "ff8023", "f23d83"])
    for q, s, l in [([1, -0.38, 156], 13, -2), ([10, -0.31, 184], 11, -2), ([-31, -1, 155], 15, 1)]:
        palm(np.array(q), s, Z * l)

if stage >= 5:
    # Rise above the flat sea cliffs in an asymmetric, broken ridgeline.
    for x, z, s, h in [(388, 545, 86, 35), (95, 352, 78, 43), (-76, 443, 55, 27), (-611, 257, 115, 74)]:
        group("DistantStone")
        for u, v in [
            (-0.48, 0.85),
            (-0.32, 1.2),
            (-0.14, 1.38),
            (0.03, 1.46),
            (0.18, 1.22),
            (0.35, 0.8),
            (0.61, 0.55),
        ]:
            base = np.array([x + u * s, 0, z + rand(-0.08, 0.08) * s])
            for j in range(4):
                q = base + rand(-0.1, 0.1) * s * X + rand(-0.15, 0.15) * s * Z
                height = h * v * rand(0.79, 1.04)
                rings = []
                for t, b in [(0, 0.3), (0.52, 0.265), (0.87, 0.112), (1, 0.015), (1, 0)]:
                    a = np.arange(9) * tau / 9
                    rad = rand(0.76, 1.23, 9) * b * s
                    rad[-1] = rad[0]
                    rings.append(
                        q
                        + Y * height * t
                        + X * (t * 0.075 * s)
                        + np.stack([rad * np.cos(a), 0.24 * rad * np.sin(3 * a), -rad * np.sin(a)], 1)
                    )
                for l, (bot, top) in enumerate(zip(rings, rings[1:])):
                    for k in range(8):
                        m.face(
                            [bot[k], bot[k + 1], top[k + 1], top[k]],
                            rgb(["506078", "687789", "748598", "99a2a3"][l]) * rand(0.83, 1.12),
                        )
    rng.bit_generator.advance(17 * 13)  # former island flowers
    # Low river stones and banks of blue iris between the two weirs.
    from mill_channel import channel_x

    group("Glen")
    for z in [-107, -104, -101, -99, -96, -94, -92]:
        for side in (-1, 1):
            q = np.array(
                [
                    channel_x(z) + side * rand(3.43, 4.24),
                    np.interp(z, [-101, -100, -96, -95], [17.9, 16.56, 16.49, 15.0]),
                    z,
                ]
            )
            ball(q, [1.09, 0.67, 0.85], "78788a")
            spray(q + X * side * 0.62 + Y * 0.42, 0.68, ["827ae7", "f6b8eb", "ffdfa7", "99b4fd"])
    # Skywalk lights only. Keep both sidewalks clear.
    group("Illumination")
    local(790)
    for side in (-1, 1):
        for x in range(-13, 14, 2):
            ball([x, 8.94, side * 2.83], [0.192, 0.18, 0.13], "ffb651")
    # Fairground incandescent bulbs follow the rim and the spokes.
    wheel()
    for j in range(16):
        a = (j + 0.5) * tau / 16
        for d in np.arange(3.2, 12.4, 0.74):
            ball(Y * 18 + (X * cos(a) + Y * sin(a)) * d + Z * 1.71, 0.133, "ffbc52")
        for l in range(8):
            t = a + l * tau / 128
            ball(Y * 18 + (X * cos(t) + Y * sin(t)) * 14.07 + Z * 1.88, 0.17, "ffda7c")
    group("PierTropics")
    wheel()
    for side in (-1, 1):
        for i in range(7):
            spray(
                np.array([side * (5 + i * 0.68), 1.19, 7.6 - i * 0.55]),
                0.85,
                ["ff7b32", "ffc848", "ff3c75", "ffecd6"],
            )
    group("Illumination")
    local(0)
    for k in (-1, 1):
        for z in (-1.38, 1.38):
            line(
                [
                    [k * 11.15, 1.46, z],
                    [k * 10.61, 4.68, z],
                    [k * 8.24, 6.98, z],
                    [k * 7.33, 6.98, z],
                    [k * 6.14, 7.61, z],
                    [k * 4.5, 7.61, z],
                ],
                0.08,
                "ff7929",
            )
            line([[k * 2.08, 7.66, z], [0, 8.75, z]], 0.066, "ffb442")
            m.box([k * 9.67, 1.44, z], [2.12, 0.071, 0.04], "ff9343")
    group("GridOasis")
    for i in [-44, -31, -16, -6, 3]:
        for k in (-1, 1):
            local(i, k * (w[i] + 1.68))
            m.box([0, 0.44, 0], [1.28, 0.72, 2.95], "ae7957")
            for h in [0.14, 0.76]:
                m.box([0, h, 0], [1.35, 0.105, 3.04], gold)
            for z in [-0.91, 0, 0.91]:
                spray(Y * 0.83 + Z * z, 0.76, ["ff5930", "ffcb57", "f12747", "fffacf"])
    m.frame()

# Compensate for Compatibility's sRGB vertex colour path.
for name, obj in models.items():
    if name == "MillPines":
        continue
    obj.parts = [(q, n, np.clip(c, 0, 1) ** 0.68, i, uv) for q, n, c, i, uv in obj.parts]
if __name__ == "__main__":
    write_glb(root / "bay.glb", models)
