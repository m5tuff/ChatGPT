"""Bake Copper Canyon and its matching arc-length race surface. Requires NumPy and SciPy."""

from pathlib import Path
import json
import numpy as np
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree
from garden_mesh import Mesh, write_glb, unit, yaw, rgb, mix, X, Y, Z, pi, tau, sin, cos

out = Path(__file__).resolve().parents[1] / "GodotRacers"
rng = np.random.default_rng(746)
rand = rng.uniform


def cumulative(p):
    return np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]


def smooth(a, b, t):
    v = np.clip((t - a) / (b - a), 0, 1)
    return v * v * (3 - 2 * v)


# Depot, railway, fork, climbing esses, summit, mine, river crossing and final hook
knots = np.array(
    [
        [0, 0, 0],
        [0, 0, -52],
        [9, 1, -92],
        [42, 4, -117],
        [93, 9, -126],
        [123, 15, -149],
        [128, 21, -194],
        [155, 25, -233],
        [206, 26, -234],
        [245, 22, -204],
        [251, 16, -155],
        [225, 9, -127],
        [193, 4, -91],
        [212, 1, -48],
        # Short east climb and descending horseshoe around the reservoir.
        [254, -1, -14],
        [304, 3, -17],
        [357, 11, 6],
        [418, 16, -12],
        [463, 14, 2],
        [479, 9, 49],
        [456, 5, 95],
        [406, 4, 107],
        [349, 7, 126],
        [308, 5, 112],
        [271, 1, 72],
        [231, -1, 56],
        [179, 3, 56],
        [139, 6, 79],
        [101, 7, 111],
        [47, 6, 115],
        [9, 2, 85],
        [0, 0, 43],
        [0, 0, 0],
    ]
)
curve = CubicSpline(cumulative(knots), knots, bc_type="periodic")
samples = np.linspace(0, curve.x[-1], 12000)
arc = cumulative(curve(samples))
N = round(arc[-1] / 1.25)
s = np.arange(N) * arc[-1] / N
u = np.interp(s, arc, samples)
p = curve(u)
f = unit(curve(u, 1))
r = unit(np.cross(f, Y))
bend = np.sum((np.roll(f, -1, axis=0) - np.roll(f, 1, axis=0)) * r, axis=1) / 2.5
up = unit(np.cross(r, f) - np.clip(bend * 3, -0.08, 0.08)[:, None] * r)
r = unit(np.cross(f, up))
rot = np.stack([r, up, -f], 2)


def span(a, b, fade):
    return smooth(a - fade, a, s) * smooth(b + fade, b, s)


# The last bridge remains anchored to the depot end of the lap.
bridge_start = arc[-1] - 262
left = (
    9
    - 1.6 * span(495, 565, 25)
    - 1.4 * span(bridge_start + 9, bridge_start + 85, 24)
    + span(284, 393, 40)
    + 0.9 * span(810, 913, 32)
    - 0.65 * span(1020, 1105, 25)
)
right = left + 4 * span(72, 142, 32)
# One definition for the outcrop, the lane limits and the AI.
island = 1.65 * span(84, 127, 12)
fork = 3.6
bridge = (s > bridge_start) & (s < bridge_start + 103)
layout = {}
models = {}


def mesh(name):
    m = Mesh()
    models[name] = m
    return m


def instance(name, pos, axis=np.eye(3)):
    layout.setdefault(name, []).append(np.round(np.r_[pos, axis.T.ravel()], 4).tolist())


stone = mesh("Buttes")
earth = mesh("Sand")
timber = mesh("Timber")
metal = mesh("Iron")
lit = mesh("Lights")
asphalt = mesh("Pavement")
water = mesh("River")
train = mesh("Express")
dark = "402838"
wood = "79412d"
oak = "d98949"
gold = "ffb62b"
cream = "fff1c4"
red = "dc3130"
blue = "0a4966"
iron = "28223a"


def beam(m, a, b, w, c, d=None):
    v = np.subtract(b, a)
    along = unit(v)
    side = unit(np.cross(along, Z if abs(along[2]) < 0.95 else X))
    m.box(
        (np.add(a, b)) * 0.5,
        [w, np.linalg.norm(v), w if d is None else d],
        c,
        np.stack([side, along, np.cross(side, along)], 1),
    )


def road(i, x, h=0):
    return p[i] + r[i] * x + up[i] * h


def strip(m, indices, a, b, c, h=0, h2=None):
    pts = np.stack(
        [
            p + r * np.asarray(x).reshape(-1, 1) + up * y
            for x, y in [(a, h), (b, h if h2 is None else h2)]
        ],
        1,
    )
    m.grid(pts[indices], c)


tree = cKDTree(p[:, [0, 2]])

full = np.arange(N + 1) % N
uv = np.stack([np.stack([-left, right], 1)[full], np.repeat(np.r_[s, arc[-1]][:, None], 2, axis=1)], 2)
asphalt.grid(
    np.stack([p - left[:, None] * r, p + right[:, None] * r], 1)[full],
    "5e5052",
    uv,
    np.repeat(up[full, None], 2, 1),
)
for side, width in [(-1, left), (1, right)]:
    edge = side * width
    for land in [full[: np.where(bridge)[0][0] + 1], full[np.where(bridge)[0][-1] :]]:
        strip(earth, land, edge, edge + side * 2.6, "fbc87f", -0.03, -0.21)
        strip(stone, land, edge + side * 2.6, edge + side * 2.6, "bc623e", -0.21, -4)
    strip(timber, full, edge - side * 0.75, edge - side * 0.57, cream, 0.022)
    strip(timber, full, edge - side * 0.57, edge, "b93927", 0.018, 0.085)
    for i in range(0, N - 2, 4):
        strip(timber, slice(i, i + 2), edge - side * 0.57, edge, cream, 0.024, 0.091)
    # Continuous guard and intermittent double rails
    x = edge + side * 0.48
    strip(timber, full, x, x, dark, 0.31, 0.59)
    strip(timber, full, x, x + side * 0.19, oak, 0.59)
    strip(timber, full, x + side * 0.19, x + side * 0.19, wood, 0.59, 0.31)
    for i in range(0, N, 4):
        timber.frame(road(i, x[i]), rot[i])
        timber.box([0, 0.44, 0], [0.37, 1.39, 0.38], wood)
        timber.box([0, 1.09, 0], [0.4, 0.15, 0.41], gold if i % 12 else cream)
        if i % 8 == 0:
            lit.frame(road(i, x[i]), rot[i])
            lit.box([0, 0.88, 0], [0.39, 0.15, 0.19], "ff9d24")
    timber.frame()
    for a, b in [(141, 210), (276, 400), (592, 800), (850, 904), (N - 215, N - 108)]:
        strip(timber, slice(a, b), x, x, wood, 0.93, 1.08)
        strip(timber, slice(a, b), x, x + side * 0.17, oak, 1.08)
for m in [timber, lit]:
    m.frame()
# Split around a line of weathered rock. Gold trim on the inner cut.
idx = np.where(island > 0)[0]
for side in [-1, 1]:
    x = fork + island * side
    strip(timber, idx, x, x + side * 0.2, gold, 0.04)
    strip(timber, idx, x, x, dark, 0, 0.68)
    strip(timber, idx, x, fork, oak, 0.68)
# Canyon folds down to the river. Use the same sampled crossfall as the driving surface.


def floor(x, z):
    q = np.stack([x, z], -1)
    dist, i = tree.query(q)
    dx, dz = x - p[i, 0], z - p[i, 2]
    off = dx * r[i, 0] + dz * r[i, 2]
    gap = dist - np.where(off < 0, left[i], right[i])
    lip = p[i, 1] + r[i, 1] * off - 0.35
    hills = 1.8 * np.sin(x * 0.15) + 1.2 * np.sin(z * 0.27) + 3 * np.sin(0.07 * x + 0.13 * z)
    valley = abs(x - 104 - 9 * np.sin(z * 0.041))
    ridge = 22 * smooth(-80, -190, z) - 1 + hills
    base = ridge - (ridge + 29) * smooth(36, 15, valley) * smooth(-179, -108, z)
    basin = np.hypot((x - 412) * 0.77, z - 54)
    base -= (base + 25) * smooth(54, 29, basin)
    height = np.minimum(lip - 0.4, ridge)
    t = smooth(2, 20, gap)
    y = lip + np.minimum(0, height - lip) * smooth(1, 10, gap)
    y = y + (base - y) * t
    y = np.where(bridge[i], y + (base - y) * smooth(40, 26, valley), y)
    return y, gap


gx, gz = np.meshgrid(np.arange(-200.0, 695.0, 3.2), np.arange(316.0, -435.0, -3.2))
gy, gap = floor(gx, gz)
gy -= np.where(gap < 2, 0.55, 0.0)
earth.grid(np.stack([gx, gy, gz], 2), mix("ca8052", "ffca80", smooth(-15, 4, gy - gz * 0.09)))
water.face([[-320, -17, 320], [920, -17, 320], [920, -17, -440], [-320, -17, -440]], "19cacc")


# Hoodoos with stepped cap rock, striations and tapered scree fans
def mesa(m, base, rad, h, k=13):
    theta = np.linspace(0, -tau, k + 1)
    wav = rand(0.91, 1.09, k)
    wav = np.r_[wav, wav[0]]
    j = rand(-0.15, 0.15)
    profile = [
        (1, 0),
        (0.89, 0.29),
        (0.68, 0.44),
        (0.67, 0.5),
        (0.57, 0.53),
        (0.49, 0.84),
        (0.55, 0.865),
        (0.51, 0.96),
        (0.42, 1),
        (0, 1),
    ]
    layers = [
        "883b32",
        "a74935",
        "cb5a30",
        "eb8a46",
        "b85a38",
        "b34d32",
        "ffb961",
        "e67b43",
        "ffb660",
        "ef9951",
    ]
    # Break the vertical silhouette into eroded shelves without changing
    # the footprint. Keep distant ridges cheap and preserve the RNG stream.
    colors = np.array([rgb(c) * rand(0.89, 1.04) for c in layers])
    detail = k >= 17 or (k == 13 and 9 < h < 35)
    levels = 3 if detail else 1
    t = np.linspace(0, len(profile) - 1, (len(profile) - 1) * levels + 1)
    w, y = CubicSpline(np.arange(len(profile)), profile, bc_type="natural")(t).T
    if detail:
        theta = np.linspace(0, -tau, 2 * k + 1)
        wav = CubicSpline(np.linspace(0, tau, k + 1), wav, bc_type="periodic")(-theta)
    theta = theta[None, :]
    w, y = w[:, None], y[:, None]
    waviness = np.sin(theta * 3) * 0.016 + 0.011 * np.cos(theta * 5 + y * 4)
    scallop = 0.026 * np.sin(theta * 8 + y * 3) + 0.014 * np.cos(theta * 13 - y * 7)
    flutes = 0.055 * np.maximum(0, np.cos(theta * 11 + 1.4 * y)) ** 6
    lip = 0.018 * np.sin(y * 73 + waviness * 65)
    rho = w * (wav + scallop - flutes + lip)
    pts = np.stack(
        [(rho * np.cos(theta) + y * j) * rad, (y + waviness) * h, rho * np.sin(theta) * rad], 2
    )
    palette = np.stack([np.interp(t, np.arange(len(colors)), channel) for channel in colors.T], 1)
    shade = (1.0 - flutes * 6 + 0.08 * np.sin(y * 51 + theta * 3)) * (0.74 + 0.26 * smooth(0.0, 0.42, y))
    m.grid(pts + base, palette[:, None, :] * shade[:, :, None])


for i in range(92):
    a = tau * i / 92
    x = 240 + rand(441, 499) * cos(a)
    z = -54 + rand(325, 390) * sin(a)
    mesa(stone, [x, -28, z], rand(34, 83), rand(38, 90))
for x, z, rad, h in [
    (-47, -86, 32, 63),
    (130, -313, 49, 86),
    (228, -309, 46, 87),
    (55, -174, 47, 85),
    (48, -187, 33, 102),
    (185, -175, 42, 78),
    (178, -158, 29, 59),
    (296, -108, 27, 73),
    (369, -155, 27, 61),
    (375, -283, 44, 80),
    (474, -277, 47, 98),
    (495, -158, 42, 87),
    (589, -88, 46, 69),
    (598, 47, 41, 98),
    (530, 161, 41, 61),
    (409, 199, 31, 54),
    (311, 221, 52, 94),
    (305, 43, 26, 53),
    (267, 24, 16, 44),
    (55, 207, 42, 78),
    (-65, 75, 44, 82),
    (47, 5, 32, 49),
    (67, -14, 21, 59),
    (157, -19, 27, 56),
    (156, 15, 24, 44),
    (49, 54, 22, 32),
    (224, 14, 24, 38),
]:
    h *= 0.73 if z < -90 else 0.56
    if (x, z) in [(185, -175), (178, -158), (55, 207), (156, 15), (224, 14)]:
        h *= 0.68
    # Lower the old filler behind the sculpted groups, retaining the
    # original random sampling sequence for all other track assets.
    relief = (
        0.36
        if (x, z)
        in [
            (55, -174),
            (48, -187),
            (185, -175),
            (178, -158),
            (47, 5),
            (67, -14),
            (49, 54),
            (-65, 75),
            (157, -19),
        ]
        else 1.0
    )
    mesa(stone, [x, -14, z], rad, h * relief + 14, 18)
    for j in range(7):
        a = rand(0, tau)
        xx = x + cos(a) * rad
        zz = z + sin(a) * rad
        y, d = floor(xx, zz)
        if d > 9 and abs(zz + 56) > 14 and y > -12:
            mesa(stone, [xx, y - 8, zz], min(d - 1, rand(10, 18)), rand(0.24, 0.69) * h * relief + 8)
for i in idx[3:-3:2]:
    mesa(stone, road(i, fork, 0.12), island[i] * 0.95, rand(1.7, 5.5), 9)
# Two symbolic wayfinding boards: loot boxes on the left, fast line on the right.
for m in [timber, metal, lit]:
    m.frame(road(62, fork), rot[62])
timber.box([0, 2.9, 0], [0.36, 6.1, 0.38], dark)
for side, c in [(-1, "036adb"), (1, red)]:
    x = side * 1.44
    metal.box([x, 5.2, 0], [2.88, 1.95, 0.36], cream)
    metal.box([x, 5.2, 0.19], [2.66, 1.73, 0.14], c)
    for j in [0, 0.48]:
        for dy in [-1, 1]:
            beam(
                lit,
                [(1.73 + j) * side, 5.2 + dy * 0.57, 0.28],
                [(2.15 + j) * side, 5.2, 0.28],
                0.17,
                cream,
            )
for m in [timber, metal, lit]:
    m.frame()
# Timber road trestle
for i in np.where(bridge)[0]:
    timber.frame()
    strip(timber, slice(i, i + 2), -9.2, 9.2, rng.choice([wood, "b65f3b", "bf7042", "ad5e3d"]), 0.025)
    timber.frame(p[i], rot[i])
    for side in (-1, 1):
        timber.box([side * 8.95, -0.66, 0], [0.54, 1.35, 1.64], wood)
        timber.box([side * 9.1, -0.28, 0], [0.44, 0.15, 1.65], oak)
        if i % 4 == 0:
            metal.frame(p[i], rot[i])
            metal.box([side * 9.23, -0.68, 0], [0.17, 1.42, 0.51], iron)
            metal.box([side * 9.34, -0.53, 0], [0.13, 0.21, 0.21], gold)
            metal.frame()
        if i % 8 == 0:
            for a, b in [(0, 1), (1, 0)]:
                beam(timber, [side * 7.7, -1 - a * 9, 0], [side * 7.7, -1 - b * 9, -10.25], 0.55, oak)
            timber.box([side * 7.7, -10, -5], [0.69, 0.67, 10.96], wood)
    if i % 8 == 0:
        timber.box([0, -1, 0], [19, 1, 1], dark)
        for side in (-1, 1):
            beam(timber, [side * 7, -1, 0], [side * 10, -31, 0], 1, wood)
            for y in (-2, -13):
                beam(timber, [side * 8, y, 0], [-side * 8, y - 11, 0], 0.53, oak)
timber.frame()
# Natural arch on the climb. Its outside shoulders rise out of the canyon walls.
a = 185
stone.frame(p[a], rot[a])
for side in [-1, 1]:
    mesa(stone, [side * 22, -16, -3], 14, 45 if side < 0 else 31, 17)
    mesa(stone, [side * 28, -16, -8], 12, 46 if side < 0 else 36, 13)
theta = np.linspace(0, pi * 2, 48)
rings = []
for x in np.linspace(-19, 19, 81):
    v = abs(x) / 19
    size = (
        3.95
        + 5.3 * v**3
        + 0.28 * sin(0.64 * x)
        + 0.13 * np.cos(7 * theta + x * 0.17)
        + 0.085 * np.sin(15 * theta + x)
    )
    rings.append(
        np.stack(
            [
                np.full_like(theta, x),
                21.2 - 10.1 * v * v + size * np.cos(theta),
                size * np.sin(theta) + 0.42 * sin(x * 0.6) - 5.0 * (1 - v * v),
            ],
            1,
        )
    )
stone.grid(rings, mix("863528", "d87843", smooth(11, 21, np.array(rings)[:, :, 1])))
stone.frame()


# Switchback mine, curved roof, braced portals and alternating pools of amber light
def vault(a, b, radius, h, c):
    angles = np.linspace(0, pi, 15)
    pts = [
        road(i, 0) + np.outer(radius * np.cos(angles), r[i]) + np.outer(4 + h * np.sin(angles), up[i])
        for i in range(a, b + 1)
    ]
    stone.grid(pts, c)
    for sign in [-1, 1]:
        strip(stone, slice(a, b + 1), radius * sign, radius * sign, c, -1, 4)


vault(397, 448, 10, 7, "6f3b39")
vault(397, 448, 14, 12, "b95c32")
# Copper-lettered portal and a pair of crossed picks.
for m in [metal, timber, lit]:
    m.frame(p[397], rot[397])
timber.box([0, 10.7, 4.41], [13.2, 3.8, 0.85], dark)
metal.box([0, 10.7, 4.86], [12.72, 3.37, 0.11], gold)
timber.box([0, 10.7, 4.95], [12.38, 3.06, 0.1], blue)
for side in [-1, 1]:
    for k in range(3):
        lit.box([side * 5.77, 9.74 + 0.94 * k, 5.08], [0.23, 0.23, 0.21], cream)
    x = side * 8.15
    timber.box([x, 10.7, 3.73], [3.3, 3.3, 1.9], wood)
    for d in [-1, 1]:
        beam(timber, [x - d, 9.45, 4.86], [x + d, 11.93, 4.86], 0.22, gold)
        beam(metal, [x + d * 0.16, 12.43, 4.86], [x + d * 1.71, 11.23, 4.86], 0.41, cream)
for m in [metal, timber, lit]:
    m.frame()
for i in [397, 448]:
    angles = np.linspace(0, pi, 15)
    stone.grid(
        [
            road(i, 0) + np.outer(w * np.cos(angles), r[i]) + np.outer(4 + h * np.sin(angles), up[i])
            for w, h in [(10, 7), (14, 12)]
        ],
        "c2633f",
    )
    for j in range(10):
        x = j * 2 - 9
        mesa(stone, road(i, x, 11.4 - x * x * 0.035), 3.7, rand(3.2, 7.8) * (0.57 if i == 397 else 1))
    for sign in [-1, 1]:
        mesa(stone, road(i, sign * 16, -6), 8, 19 if i == 397 else 24)
for i in range(397, 449, 5):
    for m in (timber, lit, metal):
        m.frame(p[i], rot[i])
    for sign in [-1, 1]:
        timber.box([sign * 9, 3.8, 0], [0.85, 9, 0.85], wood)
        beam(timber, [sign * 9, 4, 0], [sign * 4, 9, 0], 0.83, oak)
        metal.box([sign * 9, 2, 0], [0.94, 0.55, 0.95], iron)
        lit.box([sign * 8.52, 3.9, 0], [0.24, 1.3, 0.51], "ffac34")
    timber.box([0, 8.2, 0], [18, 0.88, 1], wood)
    lit.box([0, 7.67, 0], [3, 0.23, 0.51], "ffc951")
for m in (timber, lit, metal):
    m.frame()
# Elevated railway with a clear span over each crossing
rail_y = 17
for x in range(-189, 395, 12):
    timber.box([x, rail_y - 1, -56], [12.04, 1.35, 6.6], wood)
    for side in (-1, 1):
        z = -56 + side * 2.9
        metal.box([x, rail_y - 0.08, -56 + side * 1.35], [12, 0.31, 0.25], iron)
        timber.box([x, rail_y + 0.1, z], [12, 0.25, 0.3], gold)
        if floor(x, z)[1] < 11:
            continue
        for sign in (-1, 1):
            beam(timber, [x, -26, z + sign * 3], [x, 16, z], 0.82, dark)
        if floor(x + 6, z)[1] < 9 or floor(x + 12, z)[1] < 9:
            continue
        for y in [16, 3, -10]:
            beam(timber, [x, y, z], [x + 12, y - 13, z], 0.5, wood)
            beam(timber, [x + 12, y, z], [x, y - 13, z], 0.5, oak)
            timber.box([x + 6, y - 13, z], [12, 0.52, 0.56], dark)
for x in [-157, 388]:
    for dz in [-17, 17]:
        mesa(stone, [x, -25, -56 + dz], 22, 92)
    mesa(stone, [x, 25, -56], 20, 41)


# The train is a single animated mesh with a tracked chimney plume.
def axle(pos, rad, depth, c, axis=Z):
    train.frame(pos, np.stack([Y, axis, np.cross(Y, axis)], 1))
    train.drum([0, -depth / 2, 0], rad, depth, c, 16)
    train.frame()


for car in range(7):
    x = -10 * car
    train.box([x, 1.7, 0], [9.9, 0.65, 4.1], red)
    for z in [-1.56, 1.56]:
        for dx in [-3, -1, 1, 3]:
            axle([x + dx, 0.88, z], 0.86, 0.55, iron)
            axle([x + dx, 0.88, z * 1.19], 0.57, 0.14, gold)
            axle([x + dx, 0.88, z * 1.25], 0.28, 0.12, red)
        train.box([x, 0.88, z * 1.36], [6.3, 0.18, 0.14], cream)
    if car > 0:
        train.box([x, 3.61, 0], [9.3, 3.32, 3.9], blue if car % 2 else red)
        train.box([x, 5.46, 0], [9.7, 0.42, 4.44], iron)
        for side in [-1, 1]:
            for dx in range(-3, 4, 2):
                train.box([x + dx, 4.04, side * 1.96], [1.56, 1.67, 0.1], gold)
            train.box([x, 2.77, side * 1.96], [9.33, 0.16, 0.13], cream)
axle([1, 3.34, 0], 1.61, 7, iron, X)
for x in [-1, 1, 4.4]:
    axle([x, 3.34, 0], 1.69, 0.23, gold, X)
train.box([-3.15, 3.96, 0], [3.1, 4, 4], red)
train.box([-3.15, 6.1, 0], [3.8, 0.4, 4.7], iron)
for side in [-1, 1]:
    train.box([-3.15, 4.72, side * 2], [2, 1.8, 0.1], cream)
train.turn([2.74, 4.7, 0], [(0.66, 0), (0.66, 1.25), (1.2, 2.5), (1.2, 2.9), (0, 2.9)], iron, 18)
train.drum([2.74, 7.1, 0], 1.24, 0.22, gold)
train.drum([0, 4.63, 0], 0.66, 1.2, gold)
axle([4.65, 3.34, 0], 0.93, 0.36, red, X)
axle([4.89, 3.34, 0], 0.59, 0.23, cream, X)


# Depot and trading post. Painted gables, false fronts, porch shades and lit windows.
def depot(x, z, w, h, color, face):
    frame = yaw(face * pi / 2)
    for m in (timber, metal, lit):
        m.frame([x, -0.15, z], frame)
    timber.box([0, h * 0.5 - 2, -4], [w, h + 4, 8], color)
    timber.box([0, h + 0.5, 0], [w + 1, 1.7, 0.55], color)
    for y in [0.5, 4, h, h + 1.3]:
        timber.box([0, y, 0.27], [w + 0.85, 0.29, 0.43], cream)
    timber.box([0, 0, 1.4], [w + 0.4, 0.51, 3.3], wood)
    timber.box([0, 3.84, 1.5], [w + 0.6, 0.33, 3.5], dark)
    for j in range(17):
        xx = (j - 8) * 0.74
        c = cream if j % 2 else red
        beam(timber, [xx, 4.87, 0], [xx, 3.98, 3.4], 0.17, c, 0.74)
        timber.box([xx, 3.81, 3.35], [0.74, 0.44, 0.17], c)
    for side in [-1, 1]:
        timber.box([side * w * 0.47, 2, 2.8], [0.27, 4, 0.27], oak)
        timber.box([side * w * 0.47, h * 0.5, 0], [0.32, h, 0.4], cream)
    for dx in np.arange(1.45, w - 1, 2.67):
        for y in [2, 6]:
            if y >= h:
                continue
            timber.box([dx - w / 2, y, 0], [1.92, 2.33, 0.28], dark)
            for sign in [-1, 1]:
                metal.box([dx - w / 2 + sign * 0.4, y, 0.15], [0.65, 1.72, 0.1], "6b8190")
    for m in (timber, metal, lit):
        m.frame()


for side in (-1, 1):
    for j, color in enumerate([blue, "ca4930", "ffad34", "905052"]):
        depot(15 * side, -21 + j * 15, 12, [8, 5, 9, 7][j], color, -side)
# Conical roof water towers
for x, y, z in [(17, -1, 43), (-18, -1, -38), (170, 22, -209), (228, 7, -99), (38, 4, 84)]:
    for m in [metal, timber]:
        m.frame([x, y, z])
    for a in range(4):
        dx, dz = cos(a * pi / 2) * 3, sin(a * pi / 2) * 3
        beam(timber, [dx * 1.4, -5, dz * 1.4], [dx, 9, dz], 0.55, dark)
        beam(timber, [dx * 1.15, 1, dz * 1.15], [-dz, 9, dx], 0.29, wood)
    timber.drum([0, 8.5, 0], 4.4, 6.5, "bf5730", 26)
    for dy in [8.6, 10, 14.7]:
        metal.drum([0, dy, 0], 4.51, 0.25, iron, 26)
    timber.drum([0, 11.14, 0], 4.43, 1.88, cream, 26)
    timber.drum([0, 15, 0], 5.26, 2, blue, 26, 0)
    metal.drum([0, 16.75, 0], 0.3, 1, gold)
for m in [metal, timber]:
    m.frame()
# Balloon festival at the second summit. Striped gores wrap the curved envelope.
for x, y, z, c in [
    (421, 41, -21, red),
    (495, 47, -61, blue),
    (457, 31, 45, gold),
    (525, 36, 82, red),
    (401, 27, 55, blue),
    (347, 34, 157, red),
]:
    for m in [metal, timber, lit]:
        m.frame([x, y, z])
    timber.box([0, 0, 0], [3.3, 2.4, 3.3], wood)
    timber.box([0, 1.21, 0], [3.6, 0.38, 3.6], oak)
    for dx in [-1, 1]:
        for dz in [-1, 1]:
            beam(metal, [1.48 * dx, 1, 1.48 * dz], [2 * dx, 6, 2 * dz], 0.12, dark)
    lit.ball([0, 4.6, 0], [0.64, 1.46, 0.64], gold)
    for stripe in range(16):
        metal.turn(
            [0, 0, 0],
            [(2.8, 5.6), (3.8, 8), (7.7, 13), (9.5, 17), (9.1, 21), (7, 24), (4, 26), (0, 26.8)],
            cream if stripe % 2 else c,
            3,
            a=stripe * tau / 16,
            arc=tau / 16,
        )
    metal.drum([0, 5.28, 0], 3, 0.57, blue if c == red else red)
    metal.drum([0, 26.5, 0], 2.65, 0.53, c)
for m in [metal, timber, lit]:
    m.frame()

# Prairie wind pumps on lattice towers beside the downhill run.
for x, z in [
    (353, -26),
    (460, -35),
    (498, -20),
    (514, 28),
    (503, 94),
    (465, 133),
    (384, 140),
    (335, 84),
]:
    y, d = floor(x, z)
    assert d > 9 and y > -12, (x, z, d, y)
    for m in [metal, timber]:
        m.frame([x, y, z], yaw(0.012 * x))
    for k in range(4):
        a, b = cos(k * pi / 2) * 3.1, sin(k * pi / 2) * 3.1
        beam(timber, [a * 1.25, -5, b * 1.25], [a * 0.25, 19, b * 0.25], 0.44, wood)
        for h in range(0, 18, 6):
            lo, hi = 1 - h * 0.04, 1 - (h + 6) * 0.04
            beam(timber, [a * lo, h, b * lo], [-b * hi, h + 6, a * hi], 0.25, oak)
            beam(timber, [a * lo, h, b * lo], [-b * lo, h, a * lo], 0.29, dark)
    timber.box([0, 19, 0], [3, 1.2, 3], wood)
    metal.ball([0, 20, 2], [1.55, 1.55, 1], red)
    for vane in range(16):
        a = vane * tau / 16
        end = np.array([cos(a), sin(a), 0])
        across = np.array([-sin(a), cos(a), 0])
        hub = np.array([0, 20, 2])
        beam(metal, hub, hub + end * 4, 0.16, dark)
        for l, h, c in [(3.3, 7.3, cream), (7.3, 8.1, red)]:
            metal.face(
                [
                    hub + end * t + across * t * w + Z * w * 2
                    for t, w in [(l, -0.15), (h, -0.15), (h, 0.15), (l, 0.15)]
                ],
                c,
            )
for m in [metal, timber]:
    m.frame()
# Start gantry and racing pennants
for sign in [-1, 1]:
    timber.box([sign * 10, 4, 0], [1.26, 9, 1.25], wood)
    beam(timber, [sign * 10, 4, 0], [sign * 6, 8, 0], 0.61, oak)
    for y in [1, 1.6, 5.6, 8]:
        metal.box([sign * 10, y, 0], [1.45, 0.31, 1.4], iron)
    timber.box([sign * 10, 9.5, 0], [0.17, 4, 0.17], gold)
    for row in range(3):
        for col in range(6):
            timber.box(
                [sign * (10.3 + col * 0.57), 11 - row * 0.57, sin(col * 1.4) * 0.21],
                [0.59, 0.58, 0.35],
                cream if (row + col) % 2 else red,
            )
timber.box([0, 7.61, 0], [23, 2.7, 1.28], dark)
for y in [6.3, 8.91]:
    timber.box([0, y, 0], [23.25, 0.25, 1.5], gold)
for i in range(30):
    for j in range(3):
        metal.box(
            [(i - 14.5) * 0.75, 6.86 + j * 0.75, 0], [0.75, 0.75, 1.31], cream if (i + j) % 2 else iron
        )
metal.box([0, 7.61, 0], [12, 3, 1.58], gold)
metal.box([0, 7.61, 0], [11.68, 2.66, 1.67], blue)
metal.box([0, 5.78, 0], [5.7, 1.3, 0.6], iron)
for x in range(-2, 3):
    lit.ball([x, 5.78, 0], [0.39, 0.39, 0.45], red)
for i in [22, 133, 224, 372, 481, 609, 764, 928, N - 56, N - 25]:
    timber.frame(p[i], rot[i])
    for sign in [-1, 1]:
        timber.box(
            [sign * 10.91, 5.5 if i == 372 else 3.5, 0], [0.26, 12 if i == 372 else 8, 0.27], wood
        )
    for j in range(28):
        x = -10.88 + j * 21.76 / 28
        y = (9.5 if i == 372 else 5.71) + 0.013 * x * x
        b = x + 21.76 / 28
        beam(timber, [x, y, 0], [b, (9.5 if i == 372 else 5.71) + 0.013 * b * b, 0], 0.047, dark)
        timber.face(
            [[x, y, 0], [x + 0.38, y - 0.91, 0.24], [b, (9.5 if i == 372 else 5.71) + 0.013 * b * b, 0]],
            [red, gold, blue, cream][j % 4],
        )
timber.frame()
# Instanced roadside directions and flowering saguaro, agave and talus.
for sign, name in [(-1, "Left"), (1, "Right")]:
    m = mesh(name)
    m.box([0, 1.15, 0], [0.24, 2.4, 0.21], wood)
    m.box([0, 2.7, 0], [4.15, 2.28, 0.25], gold)
    m.box([0, 2.7, 0], [3.95, 2.08, 0.28], iron)
    for x in [-1, 0, 1]:
        for dy in [-1, 1]:
            m.face(
                [
                    [x - 0.51 * sign, 2.7 + 0.86 * dy, 0.16],
                    [x + 0.09 * sign, 2.7 + 0.86 * dy, 0.16],
                    [x + 0.55 * sign, 2.7, 0.16],
                    [x - 0.03 * sign, 2.7, 0.16],
                ],
                gold,
            )
    for i in range(0, N, 10):
        if bend[i] * sign < 0.012 or 395 < i < 449:
            continue
        pos = road(i, -sign * ((left[i] if sign > 0 else right[i]) + 1.3))
        instance(name, pos, rot[i] @ yaw(0.72 * sign))
m = mesh("Cactus")
m.turn(
    [0, 0, 0], [(0.35, -1), (0.48, 4.76), (0.4, 5.04), (0.22, 5.21), (0, 5.28)], "698242", 12, warp=0.07
)
for side, h in [(-1, 1.9), (1, 2.95)]:
    m.ball([side * 0.66, h, 0], [0.64, 0.35, 0.36], "38764e", 10, 5)
    m.turn(
        [side * 1.04, h, 0],
        [(0.18, -0.22), (0.34, 0), (0.35, 1.35), (0.26, 1.56), (0, 1.68)],
        "8b9b48",
        10,
    )
    for a in range(5):
        m.ball(
            [side * 1.04 + sin(a * 1.26) * 0.15, h + 1.68, cos(a * 1.26) * 0.15],
            [0.16, 0.22, 0.16],
            "ff334e",
            5,
            3,
        )
m = mesh("Agave")
for a in range(16):
    angle = a * 2.4
    tip = np.array([sin(angle), rand(0.33, 1.54), cos(angle)])
    v = np.cross(Y, tip) * 0.23
    m.face([[0, -0.17, 0], tip * 0.42 - v, tip, tip * 0.42 + v], ["4c8649", "a8b537", "f5b037"][a % 3])
for a in range(3):
    q = np.array([0.48 * sin(a * 2.1), 0.43 + 0.4 * a, 0.42 * cos(a * 2.1)])
    m.ball(q, [0.21, 0.14, 0.21], "ffbd1c" if a < 2 else "fc594b", 5, 3)
m = mesh("Talus")
m.ball([0, 0, 0], [1, 0.85, 1.22], "ce8152", 8, 5)
for i in range(N):
    if bridge[i] or 393 < i < 451:
        continue
    for side in (-1, 1):
        for j in [0, 1]:
            off = rand(1.7, 3.8) if j == 0 else rand(4, 20)
            pos = road(i, side * ((left[i] if side < 0 else right[i]) + off))
            if abs(pos[0]) < 25 and abs(pos[2]) < 46:
                continue
            y, d = floor(pos[0], pos[2])
            if d < 1.6 or y < -13 or abs(pos[2] + 56) < 4:
                continue
            key = rng.choice(["Cactus", "Agave", "Talus"], p=[0.078, 0.57, 0.352])
            pos[1] = max(y - 0.25, pos[1] - 0.23) if off < 2.65 else y - 0.26
            size = rand(0.55, 1.3) * min(d * 0.39, 2.7 if key == "Talus" else 1.15)
            instance(key, pos, yaw(rand(0, tau)) * size)
# Ore wagons and rock falls encroach from opposite shoulders. Bake both
# the approach wedge and the bulk of each obstruction to the lane limits.
hazards = [[232, -1, "ore"], [279, 1, "ore"], [946, 1, "rock"], [993, -1, "rock"], [1169, 1, "ore"]]
limits = np.column_stack([-left, right])
for i, side, kind in hazards:
    w = left[i] if side < 0 else right[i]
    cut = -0.55 if kind == "rock" else 0.6
    limits[:, int(side > 0)] -= side * (w - cut) * np.clip((14 - abs(np.arange(N) - i)) / 10, 0, 1)
    for m in [metal, timber, lit, stone]:
        m.frame(p[i], rot[i])
    x = side * (cut + w) * 0.5
    if kind == "ore":
        for z in [-1.6, 1.6]:
            for dx in [-1.8, 1.8]:
                metal.ball([x + dx, 0.86, z], [0.9, 0.9, 0.42], iron, 14, 7)
                metal.ball([x + dx, 0.86, z * 1.16], [0.52, 0.52, 0.24], red, 12, 6)
            metal.box([x, 2.51, z], [6.3, 2.28, 0.25], blue)
            for dx in [-1.46, 1.46]:
                metal.face(
                    [
                        [x + dx + u, 2.77 + v, z * 1.1]
                        for u, v in [(0, 0.69), (0.64, 0), (0, -0.69), (-0.64, 0)]
                    ],
                    gold,
                )
            for dx in [-2.96, 0, 2.96]:
                metal.box([x + dx, 2.51, z * 1.08], [0.28, 2.5, 0.22], iron)
        metal.box([x, 2.5, 0], [6.03, 2, 3.18], dark)
        for y in [1.34, 3.68]:
            metal.box([x, y, 0], [6.72, 0.29, 3.8], iron)
        for k in range(24):
            dx = rand(-2.51, 2.51)
            metal.ball(
                [x + dx, 3.88 + rand(0, 1.2) - 0.34 * abs(dx), rand(-1.14, 1.14)],
                [0.8, 0.85, 0.77],
                rng.choice([gold, "ffcb33", "ee811c"]),
                6,
                4,
            )
    else:
        for dx, y, z, size in [
            (1.05, 2.55, -1, 3.42),
            (-1.89, 1.78, 1.4, 2.51),
            (1.2, 0.52, 2.67, 1.25),
            (-1, 0.6, -3, 1.3),
        ]:
            stone.ball(
                [x + side * dx, y, z], [size, size * 1.27, size], "865573" if dx > 0 else "ce8564", 8, 5
            )
    for z in [-1, 1]:
        for dx in [-2.6, 2.6]:
            timber.box([x + dx, 1, 4.7 * z], [0.34, 2.2, 0.36], wood)
            lit.box([x + dx, 2.13, 4.7 * z], [0.41, 0.32, 0.4], gold)
        metal.box([x, 1.11, 4.7 * z], [w - cut, 1.42, 0.26], iron)
        for dx in [-2, 0, 2]:
            for dy in [-1, 1]:
                beam(
                    metal,
                    [x + dx + 0.36 * side, 1.11 + dy * 0.57, 4.87 * z],
                    [x + dx - 0.32 * side, 1.11, 4.87 * z],
                    0.31,
                    gold,
                )
        for j in [6, 9, 12]:
            timber.drum([side * (cut + (w - cut) * (j - 4) / 10), 0, j * z * 1.25], 0.57, 1.12, red, 10)
            metal.drum(
                [side * (cut + (w - cut) * (j - 4) / 10), 0.54, j * z * 1.25], 0.58, 0.33, cream, 10
            )
for m in [metal, timber, lit, stone]:
    m.frame()
# Steam-driven ore crusher. The piston moves vertically in the road frame.
press = mesh("Crusher")
crush_at = 422
press.box([0, 1.31, 0], [5.9, 2.62, 3.4], iron)
press.drum([0, 2, 0], 1.05, 5.7, "ac6646", 16)
for y in [0.2, 2.44]:
    press.box([0, y, 0], [6.14, 0.36, 3.67], red)
for z in [-1.74, 1.74]:
    for x in range(-2, 3):
        beam(press, [x - 0.41, 0.52, z], [x + 0.41, 2.16, z], 0.41, gold)
for m in [metal, lit]:
    m.frame(p[crush_at], rot[crush_at])
for z in [-2.2, 2.2]:
    metal.box([-4, 6.95, z], [6.8, 0.8, 0.42], red)
    for x in [-6, -4, -2]:
        lit.box([x, 6.86, z], [0.56, 0.36, 0.48], "ff6118")
for j in range(8):
    metal.box([-4, 0.057, 1.4 + j * 1.33], [6, 0.04, 0.45], gold if j % 2 == 0 else iron)
for m in [metal, lit]:
    m.frame()
# Dry wisps, chipped sandstone and sparse stands of ribbed cactus.
layout["Cactus"] = layout["Cactus"][::4]
layout["Agave"] = layout["Agave"][::8]
grass = mesh("Straw")
for j in range(24):
    a = j * 2.4
    v = np.array([sin(a), 0, cos(a)])
    base = v * rand(0.01, 0.35) - Y * 0.14
    w = np.cross(v, Y) * 0.065
    grass.face(
        [base - w, base + w, base + v * rand(0.14, 0.66) + Y * rand(0.38, 0.93)],
        ["c97536", "f1af50", "ffda85"][j % 3],
    )
for i in range(0, N, 2):
    if bridge[i] or 393 < i < 451:
        continue
    for side in (-1, 1):
        for j in range(2):
            pos = road(i, side * (left[i] if side < 0 else right[i]) + side * rand(1, 7))
            y0, _ = floor(pos[0], pos[2])
            pos[1] = y0 - 0.18
            instance("Straw", pos, yaw(rand(0, tau)) * rand(0.55, 1.56))
# Copper coach lanterns on alternating fence posts.
lamp = mesh("Lantern")
lamp.drum([0, 0, 0], 0.17, 0.43, iron, 8)
lamp.drum([0, 0.4, 0], 0.31, 0.1, gold, 8)
lamp.drum([0, 0.5, 0], 0.23, 0.56, "ffe29a", 6, 0.29)
for j in range(4):
    a = j * pi / 2
    lamp.box([0.25 * sin(a), 0.78, 0.25 * cos(a)], [0.045, 0.58, 0.045], iron)
lamp.drum([0, 1.06, 0], 0.4, 0.28, iron, 8, 0.07)
lamp.ball([0, 1.37, 0], [0.09] * 3, gold, 6, 4)
for i in range(0, N, 8):
    if 397 < i < 448:
        continue
    for side in [-1, 1]:
        instance("Lantern", road(i, side * ((left[i] if side < 0 else right[i]) + 0.48), 1.12), rot[i])
# Rail sleepers and bolted saddles.
for x in np.arange(-90, 180, 1.35):
    timber.box([x, 16.91, -56], [0.46, 0.41, 7.23], oak)
    metal.box([x, 16.93, -52.36], [0.21, 0.2, 0.08], iron)
# Low corrugated processing shed against the western portal.
for m in [metal, timber, lit]:
    m.frame(p[397], rot[397])
timber.box([-18, 1, 14], [12, 10, 9], wood)
for j in range(13):
    timber.box([-24 + j, 3, 18.55], [0.9, 6, 0.22], oak if j % 3 == 0 else "b76138")
for side in [-1, 1]:
    for j in range(11):
        beam(
            metal, [-18, 9, 9 + j], [-18 + side * 7, 5.9, 9 + j], 0.37, red if j % 2 else "b84528", 1.17
        )
for x in [-22, -18, -14]:
    timber.box([x, 2.1, 18.8], [2.5, 4.2, 0.3], dark)
    for k in [-0.5, 0.5]:
        lit.box([x + k, 2.9, 19], [0.82, 1.42, 0.15], "ff8520")
metal.drum([-21, 6, 12], 0.67, 6, iron, 12)
metal.drum([-21, 11.8, 12], 0.82, 0.54, oak, 12)
for m in [metal, timber, lit]:
    m.frame()

dunes = {}
# Sandbanks around Needle Arch, the depot and the foot of the mine.
for i in [
    31,
    42,
    55,
    64,
    76,
    113,
    151,
    156,
    161,
    167,
    174,
    181,
    190,
    195,
    206,
    370,
    381,
    389,
    395,
    1061,
    1157,
    1166,
]:
    for side in (-1, 1):
        if (i < 100 and side < 0 and i < 42) or (i > 360 and i < 400 and side < 0):
            continue
        x = side * ((right if side > 0 else left)[i] + 5.6)
        earth.frame(road(i, x, -1.7), rot[i])
        dunes[i, side] = [rand(2.4, 4.35), rand(7, 11)]
        earth.ball([0, 0, 0], [5.3, *dunes[i, side]], "edb882", 24, 12)
        for j in range(6):
            pos = road(i, x - side * rand(2.5, 4.2), -0.23) + f[i] * rand(-4, 4)
            instance("Talus", pos, yaw(rand(0, tau)) * rand(0.28, 1.22))
        if i in (42, 156, 167, 181, 195, 381, 389, 1157):
            instance("Cactus", road(i, x, 0.72), yaw(i) * rand(0.89, 1.45))
earth.frame()
# Banded river boulders and pale rings of foam on the waterline.
for side in [-1, 1]:
    for z in np.arange(60, 158, 2.4):
        x = 104 + 9 * sin(z * 0.041) + side * rand(11, 20)
        size = rand(1.3, 4.2)
        stone.ball([x, -17.84, z], [size, size * 0.94, size * 1.14], "9a6257", 9, 6)
        metal.ball([x, -16.93, z], [size * 1.11, 0.065, size * 1.28], "a0dfed", 11, 4)
# Polished boiler, pipes, cab glazing and wheel flanges on the locomotive.
for side in [-1, 1]:
    train.box([0.9, 2.3, side * 1.98], [7.2, 0.18, 0.2], gold)
    train.box([-3.15, 4.72, side * 2.08], [1.84, 1.62, 0.09], "333347")
    train.box([-3.15, 4.72, side * 2.15], [0.12, 1.7, 0.1], oak)
    for dx in [-3, -1, 1, 3]:
        axle([dx, 0.88, side * 2.08], 0.14, 0.16, cream)
        for a in range(8):
            v = np.array([cos(a * pi / 4), sin(a * pi / 4), 0])
            hub = np.array([dx, 0.88, side * 1.99])
            beam(train, hub, hub + v * 0.63, 0.064, gold)
    for dx in np.arange(-4, 4, 0.65):
        train.ball([dx, 1.76, side * 2.09], [0.086] * 3, cream, 6, 3)
axle([4.76, 4.66, 0], 0.53, 0.61, iron, X)
axle([5.08, 4.66, 0], 0.42, 0.09, "fff0a8", X)
for x in [-1.4, 0.74]:
    train.drum([x, 4.5, 0], 0.49, 1.16, "9e391c")
    train.ball([x, 5.6, 0], [0.5, 0.4, 0.5], gold, 12, 6)


def wheel(x, y, z, radius):
    center = np.array([x, y, z])
    for j in range(24):
        a, b = j * tau / 24, (j + 1) * tau / 24
        v = center + radius * np.array([cos(a), sin(a), 0])
        u = center + radius * np.array([cos(b), sin(b), 0])
        beam(timber, v, u, 0.15 * radius, oak)
        if j % 2 == 0:
            beam(timber, center, v, 0.082 * radius, wood)
    metal.ball(center, [radius * 0.24] * 3, iron, 10, 6)
    metal.ball(center + Z * radius * 0.18, [radius * 0.14] * 3, gold, 9, 5)


# Headframe, winding drum and chute beside the entrance.
for m in [metal, timber, lit]:
    m.frame(p[397], rot[397])
for side in [-1, 1]:
    x = side * 9.24
    timber.box([x, 4, 5], [1.15, 10, 1.42], wood)
    beam(timber, [x, 4, 5.16], [x * 0.54, 9, 5.16], 0.82, oak)
    for y in [1, 2, 7.9]:
        metal.box([x, y, 5], [1.24, 0.39, 1.57], iron)
        for k in [-0.33, 0.33]:
            metal.ball([x + k, y, 5.82], [0.1] * 3, gold, 6, 4)
    instance("Lantern", road(397, x, 5.55) - f[397] * 6, rot[397] * 1.66)
    for j in range(3):
        lit.box([side * 8.15, 6.6, 1 - j * 5], [0.4, 0.5, 0.5], gold)
for x in [-16, -12]:
    timber.box([x, 4, 17], [0.72, 12, 0.64], dark)
    for y in [2, 6]:
        beam(timber, [x, y, 17], [-28 - x, y + 4, 17], 0.32, oak)
wheel(-14, 9.3, 17.42, 2.63)
for y in [0, 0.82]:
    beam(timber, [-14, 9 + y, 16], [-10, 4.3 + y, 7], 0.52, wood)
for j in range(2):
    x = -12.3 - 3.68 * j
    z = 20.1
    timber.box([x, 1.57, z], [3.38, 1.73, 2.2], wood)
    for h in [0.86, 2.32]:
        metal.box([x, h, z], [3.54, 0.21, 2.33], iron)
    for k in [-1, 1]:
        metal.ball([x + k, 0.58, z + 1], [0.56, 0.56, 0.27], iron, 10, 5)
    for k in range(14):
        metal.ball([x + rand(-1.3, 1.3), rand(2.18, 2.85), z + rand(-0.9, 0.9)], [0.48] * 3, gold, 6, 4)
for m in [metal, timber, lit]:
    m.frame()

# Inlaid sign surrounds, coach lamps and weathered depot porches.
for side in [-1, 1]:
    instance("Lantern", [side * 10, 3.54, -1.06], np.eye(3) * 1.57)
    for x in [9.58, 10.42]:
        timber.box([side * x, 3.7, -0.65], [0.11, 4.9, 0.14], oak)
    for y in [1, 1.6, 5.6, 8]:
        for dx in [-0.42, 0.42]:
            metal.ball([side * 10 + dx, y, -0.73], [0.095] * 3, gold, 7, 5)
    for z in [-6, 9, 24]:
        timber.frame([15 * side, 0, z], yaw(-side * pi / 2))
        metal.frame([15 * side, 0, z], yaw(-side * pi / 2))
        for x in [-4.6, 4.6]:
            timber.drum([x, 0.07, 2.21], 0.64, 1.55, oak, 14)
            for y in [0.21, 0.51, 1.42]:
                metal.drum([x, y, 2.21], 0.653, 0.11, iron, 14)
        wheel(2.56, 1.25, 2.76, 1.03)
        for j in range(19):
            timber.box([0, j * 0.43, 0.02], [12, 0.046, 0.09], wood)
        timber.frame()
        metal.frame()
    for y in [6.44, 8.78]:
        metal.box([0, y, 0.93 * side], [11.52, 0.08, 0.092], gold)
    for x in [-5.62, 5.62]:
        metal.box([x, 7.61, 0.93 * side], [0.08, 2.36, 0.09], gold)
        for y in [6.62, 8.6]:
            metal.ball([x, y, side * 0.95], [0.102] * 3, cream, 7, 4)

# Scatter stones and straw on top of each wind lip, accounting for banking.
for i in [
    31,
    42,
    55,
    64,
    76,
    151,
    156,
    161,
    167,
    174,
    181,
    190,
    195,
    206,
    370,
    381,
    389,
    395,
    1061,
    1157,
    1166,
]:
    for side in (-1, 1):
        if (i < 42 and side < 0) or (360 < i < 400 and side < 0):
            continue
        x = side * ((right if side > 0 else left)[i] + 5.6)
        for k in range(13):
            dx = rand(-4.9, -1.7)
            dz = rand(-4.8, 4.8)
            h0, depth = dunes[i, side]
            y = h0 * np.sqrt(max(0, 1 - (dx / 5.3) ** 2 - (dz / depth) ** 2)) - 1.7
            center = road(i, x + side * dx, max(0.0, y) - 0.1) + f[i] * dz
            size = rand(0.28, 0.92)
            instance("Straw" if k % 3 else "Talus", center, yaw(rand(0, tau)) * size)
# Bands on the coach cars, vented roofs and headlight surrounds.
for x in range(-10, -61, -10):
    for side in [-1, 1]:
        for dx in [-3, -1, 1, 3]:
            train.box([x + dx, 4.04, side * 2.06], [0.09, 1.66, 0.08], wood)
        train.box([x, 4.98, side * 2.02], [9.24, 0.14, 0.08], gold)
    train.box([x, 5.78, 0], [7.82, 0.38, 2.38], dark)
for x in [-18, 17, 38]:
    z, y = {-18: (-38, -1), 17: (43, -1), 38: (84, 4)}[x]
    for j in range(32):
        a = tau * j / 32
        beam(
            timber,
            [x + 4.43 * sin(a), y + 8.57, z + 4.43 * cos(a)],
            [x + 4.43 * sin(a), y + 14.9, z + 4.43 * cos(a)],
            0.064,
            wood,
        )
# River viaduct iron ties and timber braces.
for i in np.where(bridge)[0]:
    if i % 8:
        continue
    for m in [metal, timber]:
        m.frame(p[i], rot[i])
    for side in [-1, 1]:
        beam(timber, [side * 7.85, -1, 0], [side * 8.46, -10, 0], 0.82, wood)
        for h in [-1.6, -9.6]:
            metal.box([side * (7.95 - h * 0.05), h, 0], [1.08, 0.67, 1.17], iron)
            metal.ball([side * (8.51 - h * 0.05), h, 0], [0.16] * 3, gold, 7, 5)
for m in [metal, timber]:
    m.frame()
# Portal roof cap, trailing battens, warm recessed joist lights.
for m in [metal, timber, lit]:
    m.frame(p[397], rot[397])
for y in [8.52, 12.76]:
    timber.box([0, y, 4.34], [21, 0.46, 1.7], wood)
    timber.box([0, y + 0.24, 4.38], [21.4, 0.15, 1.91], oak)
for i in range(-10, 11):
    metal.ball([i, 8.5, 5.21], [0.093] * 3, gold, 6, 4)
for m in [metal, timber, lit]:
    m.frame()
# Inset grid signal bezels and riveted checkerboard frames.
for side in [-1, 1]:
    for y in [6.56, 8.68]:
        timber.box([side * 8.45, y, 0], [4.92, 0.1, 1.46], oak)
    for dx in [6.14, 10.8]:
        timber.box([dx * side, 7.61, 0], [0.17, 2.34, 1.47], wood)
    for y in [5.26, 6.21]:
        metal.box([0, y, side * 0.36], [5.48, 0.085, 0.12], oak)
for x in range(-2, 3):
    for j in range(14):
        a, b = tau * j / 14, tau * (j + 1) / 14
        beam(
            metal,
            [x + 0.41 * cos(a), 5.78 + 0.41 * sin(a), -0.31],
            [x + 0.41 * cos(b), 5.78 + 0.41 * sin(b), -0.31],
            0.087,
            iron,
        )

# Two continuous folded escarpments beyond the individual buttes. Their
# vertical faces catch the same key light as the near formations.
for tier in range(2):
    ang = np.linspace(0, tau, 601)
    fold = np.sin(13 * ang + 2 * tier) + 0.44 * np.sin(29 * ang) + 0.25 * np.sin(65 * ang + 1)
    plateau = np.tanh(2.7 * np.sin(9 * ang + 4 * tier) + fold)
    summit = 98 + 59 * tier + fold * 17 + plateau * 29 + 6 * np.sin(113 * ang)
    summit *= 0.72 - 0.34 * smooth(0.42, 0.88, np.sin(ang))
    rr = 460 + 146 * tier + 21 * fold
    rings = []
    colors = []
    for dx, hue, c in [
        (-95, -0.35, "6e4347"),
        (-37, 0.32, "9e5441"),
        (-32, 0.38, "cb7854"),
        (-11, 0.54, "9f5248"),
        (-8, 0.83, "bf684c"),
        (-2, 0.88, "eea265"),
        (1, 1, "bc6448"),
        (36, 0.97, "ffb67c"),
    ]:
        rad = rr + dx + np.sin(ang * 107 + hue) * 4
        rings.append(
            np.stack([204 + rad * 1.14 * np.cos(ang), summit * hue, -40 + rad * 0.97 * np.sin(ang)], 1)
        )
        colors.append(rgb(c))
    stone.grid(rings, np.repeat(colors, len(ang), axis=0))


# Flat-topped sandstone fins grouped into overlapping distant ridges.
def monument(x, z, w, h, aspect):
    angles = np.linspace(0, -tau, 25)
    phase = rand(0, tau)
    r0 = 1 + 0.1 * np.sin(angles * 4 + phase) + 0.055 * np.sin(angles * 11)
    rows = []
    colors = []
    for radius, y, tint in [
        (1.8, -0.25, "824139"),
        (1.46, 0.27, "b35c43"),
        (0.88, 0.53, "ef9658"),
        (0.78, 0.57, "924437"),
        (0.74, 0.82, "af4b33"),
        (0.81, 0.85, "eb8d55"),
        (0.78, 0.94, "c46343"),
        (0.77, 0.98, "ffc987"),
        (0.66, 1, "ef9858"),
        (0.0, 1.005, "ffbc71"),
    ]:
        rows.append(
            np.stack(
                [
                    x + w * radius * r0 * np.cos(angles),
                    h * (y + 0.017 * np.sin(angles * 3 + phase)),
                    z + w * radius * aspect * r0 * np.sin(angles),
                ],
                1,
            )
        )
        colors.append(rgb(tint))
    stone.grid(rows, np.repeat(colors, len(angles), axis=0))


for x, z, w, h in [
    (-33, -201, 28, 54),
    (7, -246, 21, 76),
    (90, -311, 33, 90),
    (187, -296, 18, 59),
    (294, -270, 21, 83),
    (215, 196, 40, 84),
    (277, 215, 18, 90),
    (118, 211, 27, 73),
    (-26, 205, 27, 33),
    (-160, 36, 33, 91),
    (-125, -29, 24, 80),
    (-80, -175, 22, 77),
    (555, 197, 35, 102),
    (443, -214, 28, 80),
]:
    monument(x, z, w, h, 0.75)
    for k in range(6):
        sx = x + rand(-1.7, 1.7) * w
        sz = z + rand(-1.27, 1.27) * w
        radius = rand(0.14, 0.46) * w
        if tree.query([sx, sz])[0] > radius * 2 + 17 and abs(sz + 56) > radius * 1.8 + 6:
            monument(sx, sz, radius, h * rand(0.55, 1.19), rand(0.72, 1.4))

# Terraced scree on the steep riverbanks and shallow rapids.
for i in range(175):
    z = rand(9, 147)
    x = 104 + 9 * sin(z * 0.041) + rng.choice([-1, 1]) * rand(13, 27)
    height, dist = floor(x, z)
    if dist < 10 or height < -20:
        continue
    stone.ball(
        [x, height - 0.55, z],
        [rand(1, 4), rand(1.4, 4.2), rand(1.7, 3.8)],
        rng.choice(["af6247", "994d35", "da8654"]),
        9,
        5,
    )
for i in range(45):
    z = rand(48, 142)
    x = 104 + 9 * sin(z * 0.041) + rand(-12, 12)
    radius = rand(0.3, 1.54)
    stone.ball([x, -17.29, z], [radius, radius * 0.92, 1.12 * radius], "7e5747", 8, 5)
    metal.ball([x, -16.93, z + 0.29], [radius * 1.12, 0.07, radius * 1.65], "c2edf1", 10, 4)

# Cluster talus along the exposed walls, with the largest slabs at the water.
for z in np.arange(60, 144, 3):
    channel = 104 + 9 * sin(z * 0.041)
    for side in (-1, 1):
        for inset, level in [(17, -17), (20, -13), (23, -9), (25, -6)]:
            x = channel + side * (inset + rand(-1.6, 1.6))
            y0, clear = floor(x, z)
            if clear < 11 or y0 > level + 3:
                continue
            stone.ball(
                [x, level - 1, z],
                [rand(2, 4.1), rand(2.6, 5.6), rand(2, 4.1)],
                rng.choice(["9d503c", "bd684e", "d58153"]),
                9,
                5,
            )
for key in ["Cactus", "Talus", "Agave", "Straw"]:
    layout[key] = [
        v
        for v in layout[key]
        if not (v[2] > 53 and abs(v[0] - 104 - 9 * sin(v[2] * 0.041)) < 30 and v[1] < 2)
    ]
# Platform lamps and gantry trim, with a matching arch over the mine sign.
for m in [metal, timber, lit]:
    m.frame(p[397], rot[397])
for side in [-1, 1]:
    beam(timber, [0, 14.22, 4.48], [side * 5, 12.6, 4.48], 0.68, wood)
    beam(metal, [0, 14.54, 4.84], [side * 5.2, 12.82, 4.84], 0.16, gold)
    beam(metal, [side * 0.96, 12.08, 5.15], [-side * 0.96, 13.89, 5.15], 0.14, gold)
    beam(metal, [side * 0.49, 14.07, 5.16], [side * 1.32, 13.42, 5.16], 0.21, gold)
    for h in [3.1, 7.7]:
        lit.box([side * 9.22, h, 5.84], [0.23, 0.54, 0.11], "ffab27")
timber.box([0, 13.04, 4.42], [3.58, 1.55, 1.02], blue)
for m in [metal, timber, lit]:
    m.frame()
# Rail crossing truss ironwork and station flag finials.
for x in np.arange(-62, 95, 12):
    for y in [15.92, 16.56]:
        timber.box([x, y, -52.64], [12.04, 0.14, 0.12], oak)
    for k in range(0, 12, 3):
        metal.box([x + k, 16.12, -52.55], [0.35, 1.44, 0.14], iron)
        for h in [15.75, 16.47]:
            metal.ball([x + k, h, -52.45], [0.085] * 3, cream, 6, 4)
for side in [-1, 1]:
    metal.ball([10 * side, 11.56, 0], [0.24] * 3, gold, 10, 5)
    for z in [-6, 9, 24]:
        x = side * 11.74
        for sign in [-1, 1]:
            pos = [x, 0.45, z + sign * 3.1]
            timber.box(pos, [1, 0.89, 1], wood)
            for k in [-1, 1]:
                beam(
                    timber,
                    [x + 0.55 * k, 0.08, z + sign * 3.1 - 0.51],
                    [x - 0.55 * k, 0.9, z + sign * 3.1 - 0.51],
                    0.092,
                    oak,
                )


# Landmark formations. Coordinates are shared across the full lap. Widths
# describe the vertical face, not the much wider apron of broken sandstone.
def butte(x, z, top, rx, rz, base=-8, lean=0, phase=0):
    a = np.linspace(0, -tau, 49)[None, :]
    # Rounded lip, narrow horizontal strata, broad fan at the base.
    profile = np.array(
        [
            [0, 1.66],
            [0.22, 1.48],
            [0.39, 1.23],
            [0.43, 1.18],
            [0.46, 1.08],
            [0.63, 1.02],
            [0.73, 0.99],
            [0.77, 0.94],
            [0.82, 0.97],
            [0.90, 0.94],
            [0.965, 0.88],
            [0.995, 0.75],
            [1, 0.52],
            [1, 0],
        ]
    )
    t = np.linspace(0, len(profile) - 1, 45)
    y, w = CubicSpline(np.arange(len(profile)), profile, bc_type="natural")(t).T
    y, w = y[:, None], w[:, None]
    flanks = (
        0.05 * np.sin(a * 5 + phase + y) + 0.03 * np.sin(a * 9 + phase) + 0.014 * np.cos(a * 18 + y * 4)
    )
    ledges = 0.014 * np.sin(104 * y + np.sin(3 * a)) + 0.018 * np.sin(42 * y + phase)
    r0 = w * (1 + flanks + ledges)
    strata = y + 0.017 * np.sin(3 * a + y + phase) + 0.006 * np.cos(8 * a)
    pts = np.stack(
        [
            x + lean * (1 - y) + rx * r0 * np.cos(a),
            base + (top - base) * strata,
            z + rz * r0 * np.sin(a),
        ],
        2,
    )
    bands = [
        (0.0, "913e35"),
        (0.36, "c35a3d"),
        (0.44, "e68a48"),
        (0.48, "a9482f"),
        (0.75, "ba5634"),
        (0.79, "e98c4c"),
        (0.86, "bf5c38"),
        (0.955, "e77f41"),
        (1, "ffc27b"),
    ]
    colors = np.stack([rgb(c) for _, c in bands])
    tint = np.stack([np.interp(y, [h for h, c in bands], channel) for channel in colors.T], 2)
    stone.grid(pts, tint * (0.94 + flanks * 1.35 + 0.08 * np.sin(85 * y + phase))[:, :, None])


# Railway: stagger the high rear crown, broad front table and lower steps.
for n, args in enumerate(
    [
        (35, -174, 89, 20, 20),
        (48, -161, 77, 22, 18),
        (39, -146, 67, 10, 9),
        (10, -161, 48, 14, 16),
        (23, -151, 37, 11, 12),
        (-48, -104, 49, 26, 23),
        # Paired stacks beyond the arch and right-hand sandstone wall.
        (158, -156, 62, 13, 14),
        (149, -141, 49, 11, 11),
        (187, -143, 76, 11, 12),
        (179, -207, 51, 8, 9),
        (156, -204, 49, 6, 6),
        # A shoulder behind the machinery and lower terraces past the mine.
        (275, -105, 44, 18, 15),
        (260, -102, 36, 9, 9),
        (147, 6, 67, 25, 15),
        # River Run: the gap between the left shelf and the tall pair
        # frames the water tower. The railroad stays clear on the right.
        (57, 45, 31, 14, 11),
        (68, 16, 42, 13, 12),
        (85, 9, 48, 9, 9),
        (-55, 86, 55, 17, 14),
        (-20, 97, 32, 11, 10),
        (-59, 47, 50, 13, 15),
        # Starting straight: frame a notch in the skyline over the checkerboard.
        (8, 163, 51, 13, 14),
        (-30, 132, 50, 16, 14),
        (-49, 127, 55, 16, 14),
        (84, 160, 55, 17, 14),
    ]
):
    butte(*args, phase=1.73 * n)

stone.frame(p[185], rot[185])
butte(-28, -4, 30, 10, 10, base=-16, phase=2)
butte(28, -6, 20, 10, 10, base=-16, phase=4)
stone.frame()

rows = np.column_stack([p, left, right, up])
route = {
    "crusher": crush_at,
    "hazards": hazards,
    "limits": limits.round(5).tolist(),
    "mine_sign": np.round(np.r_[road(397, 0, 10.7) - 5.09 * f[397], rot[397].T.ravel()], 5).tolist(),
    "pickup_rows": [86, 315, 574, 837, N - 154],
    "scale": 2,
    "path": np.round(rows, 5).tolist(),
    "fork": fork,
    "island": np.round(island, 4).tolist(),
    "layout": layout,
}
(out / "road/canyon.json").write_text(json.dumps(route, separators=(",", ":")))
write_glb(out / "tracks/canyon.glb", models)
print(N, arc[-1])
