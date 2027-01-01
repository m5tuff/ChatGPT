"""Rebuild Checkmate Gardens from the imported racing line. Run with Python, NumPy and SciPy."""

from pathlib import Path
from math import atan2
import random
import sys
from scipy.spatial import cKDTree
from scipy.interpolate import RegularGridInterpolator
from scipy.ndimage import gaussian_filter
import numpy as np
from garden_mesh import Mesh, write_glb, unit, yaw, rgb, mix, X, Y, Z, pi, tau, sin, cos, json

out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / "GodotRacers"
route = np.array(json.loads((out / "road/chess.json").read_text())["path"])
center = route[:, :3]
up = unit(route[:, 5:8])

width = route[:, 3]
N = len(center)

# Use the actual tile planes as the two racing surfaces. Ease out the slight
# twists of the imported ribbon on the ramps, preserving the rest of the lap.
R = yaw(0.3973)
depth = 102.65
cube = R @ np.array([181, 73, depth + 81.38])
square = (154, 244)
wall = (378, 528)
sections = []


def ease(x):
    t = np.clip(x, 0.0, 1.0)
    return t * t * (3 - 2 * t)


for i in range(153, 246):
    center[i, 1] = 0
    up[i] = Y
    # Open up the middle of the square while leaving room for the pieces.
    width[i] += (21.0 - width[i]) * ease(min(i - 154, 244 - i) / 23)
for i in range(355, 553):
    flat = ease(min(i - wall[0] + 23, wall[1] + 23 - i) / 23)
    center[i] += R[:, 2] * (depth - center[i] @ R[:, 2]) * flat
    up[i] = unit(up[i] * (1 - flat) - R[:, 2] * flat)
    width[i] += (15.0 - width[i]) * ease(min(i - wall[0], wall[1] - i) / 22)

for i in [*range(153, 246), *range(355, 553)]:
    sections.append([i, *np.round(np.r_[center[i], width[i], up[i]], 6).tolist()])
right = unit(np.cross(np.roll(center, -1, 0) - np.roll(center, 1, 0), up))
paved = [(0, square[0]), (square[1], wall[0]), (wall[1], N)]


def on_board(i):
    return any(a < i < b for a, b in (square, wall))


def road(i, d=0, h=0):
    i = np.asarray(i) % N
    return center[i] + right[i] * np.asarray(d)[..., None] + up[i] * np.asarray(h)[..., None]


models = {}
places = {}
anchors = []
rng = random.Random(3017)


def mesh(name):
    models[name] = Mesh()
    return models[name]


def plant(name, p, scale=1, angle=0, frame=None):
    if frame is None:
        frame = yaw(angle)
    places.setdefault(name, []).append(np.round(np.r_[p, (frame * scale).T.ravel()], 4).tolist())


stone = "efd9ab"
cream = "fff1ce"
bronze = "a35824"
gold = "ffb932"
sun = "ffe585"
blue = "143055"
green = "0b827b"
shadow = "805343"
# Inlaid paving follows the same local right/up frame as the anti-gravity controller.
m = mesh("Promenade")
idx = np.arange(N + 1)
dist = idx * 1.25


def lane(d, h=0):
    return road(idx, d, h)


w = width[idx % N]
p = np.stack([lane(-w), lane(0), lane(w)], axis=1)
# Terminate the paving at the two straight edges of the ground board.
p[square[0], :, 0] = 99.8
p[square[1], :, 0] = 214.2
for start, end in paved:
    span = slice(start, end + 1)
    m.grid(
        p[span],
        np.tile(np.array([rgb("bc947c"), rgb("efd3a7"), rgb("bc947c")]), (end - start + 1, 1, 1)),
        np.stack([np.stack([w[span] * j, dist[span]], axis=-1) for j in [-1, 0, 1]], axis=1),
    )
facade = mesh("RetainingWall")
m = mesh("RoyalKerb")
for s in [-1, 1]:

    def verge(a, b, h, k, c):
        ribbon = np.stack([lane(s * (w + a), h), lane(s * (w + b), k)], axis=1)
        for start, end in paved:
            st = np.r_[np.arange(start, end, 2), end]
            m.grid(ribbon[st, ::s], c)

    verge(-0.22, -0.045, 0.012, 0.013, cream)
    verge(0, 0.14, 0, 0.14, gold)
    verge(0.14, 0.83, 0.14, 0.14, blue)
    verge(0.83, 1, 0.14, 0.065, sun)
    verge(1, 1.15, 0.065, -0.20, stone)
    bottoms = np.stack([lane(s * (w + 1.15), -0.20), lane(s * (w + 1.15), -2.0)], 1)
    lower = bottoms[:, 1]
    normal = (idx < 315) | (idx > 566)
    lower[normal, 1] = np.minimum(lower[normal, 1], -3)
    # Sink the sides of the short transition ramps into the hill at the cube.
    ramps = ((idx >= 315) & (idx < 374)) | ((idx > 532) & (idx <= 566))
    lower[ramps, 1] = -3
    lower[(idx > 350) & (idx < 544)] -= np.array([-0.3869, 0, -0.9221]) * 2
    m = facade
    uv = np.stack([np.stack([dist, layer[:, 1]], 1) for layer in (bottoms[:, 0], bottoms[:, 1])], 1)
    for start, end in paved:
        span = slice(start, end + 1)
        m.grid(
            bottoms[span, ::s],
            np.tile(np.array([rgb("dbb891"), rgb("805751")])[::s], (end - start + 1, 1, 1)),
            uv[span, ::s],
        )
    m = models["RoyalKerb"]
    for i in range(0, N - 1, 4):
        if on_board(i + 1):
            continue
        a = np.arange(i, i + 3)
        m.grid(np.stack([road(a, s * (width[a] + j), 0.16) for j in [0.15, 0.82]], 1)[:, ::s], cream)
    # Discrete gilt studs mark the edges of the racing line across open tiles.
    for start, end in (square, wall):
        for i in range(start + 2, end - 1, 4):
            frame = np.array([right[i], up[i], np.cross(right[i], up[i])]).T @ yaw(pi * 0.25)
            pos = road(i, s * (width[i] + 0.25))
            if start == wall[0] and (i - start) % 16 == 2:
                # A pair of small arrowheads at the outer boundary, readable against either tile.
                frame_forward = np.cross(up[i], right[i])
                for dc in (-1, 1):
                    for height, size, tint in [(0.09, 1.0, blue), (0.13, 0.78, gold)]:
                        for side in [-1, 1]:
                            arm = np.array([[0, 1.2], [1.62, -0.11], [1.62, -1.12], [0, 0.14]])[::-side]
                            m.face(
                                [
                                    pos
                                    + up[i] * height
                                    + right[i] * (x * size * side)
                                    + frame_forward * (y * size + dc * 1.04)
                                    for x, y in arm
                                ],
                                tint,
                            )
                continue
            m.box(pos, [1.34, 0.08, 1.34], blue, frame)
            m.box(pos + up[i] * 0.05, [1.06, 0.08, 1.06], gold, frame)
            m.box(pos + up[i] * 0.10, [0.54, 0.06, 0.54], cream, frame)

m = mesh("MarbleCube")
m.frame(cube, R)
m.box([0, 0, 0], [162, 162, 162], blue)
for face in range(5):
    basis = R @ yaw(face * pi * 0.5) if face < 4 else R @ np.array([X, Z, -Y]).T
    m.frame(cube, basis)
    for i in range(8):
        for j in range(8):
            m.box(
                [(i - 3.5) * 19, (j - 3.5) * 19, -81.2],
                [18.88, 18.88, 0.36],
                ["1c3556", "fff0c8"][(i + j) % 2],
            )
    for n in range(4):
        a = n * pi / 2
        m.frame(cube, basis @ np.array([[cos(a), -sin(a), 0], [sin(a), cos(a), 0], [0, 0, 1]]))
        for y, h, d, c in [
            (78.6, 5.1, 0.4, "612b24"),
            (76.4, 0.74, 0.72, gold),
            (77.1, 0.28, 0.7, sun),
            (80.5, 0.9, 1, bronze),
            (80.7, 0.5, 1.18, sun),
        ]:
            m.box([0, y, -81], [162, h, d], c)
        for i in range(8):
            m.box(
                [19 * (i - 3.5), 78.7, -81.4],
                [1.45, 1.45, 0.5],
                gold,
                np.array([[0.707, -0.707, 0], [0.707, 0.707, 0], [0, 0, 1]]),
            )
        m.box([78.5, 78.5, -81], [5, 5, 1.35], gold)
# A sunken marble board in the central square.
m.frame()
m.box([157, -0.23, -118], [114, 0.42, 114], blue)
for i in range(8):
    for j in range(8):
        m.box(
            [157 + (i - 3.5) * 14, -0.18, -118 + (j - 3.5) * 14],
            [13.93, 0.36, 13.93],
            ["254864", "f4e5bf"][(i + j) % 2],
        )
for s in [-1, 1]:
    m.box([157 + s * 56.6, -0.175, -118], [1.2, 0.35, 114], gold)
    m.box([157, -0.175, -118 + s * 56.6], [114, 0.35, 1.2], gold)
# Turned chess pieces in two stone finishes. Shared mouldings, different silhouettes.
for team, body, shade in [("Ivory", "fff3d4", "c69d74"), ("Onyx", "253859", "101832")]:
    for kind in ["Pawn", "King", "Queen", "Rook", "Bishop"]:
        m = mesh(team + kind)
        k = 32

        def lat(prof, c):
            m.turn((0, 0, 0), prof, c, k)

        lat(
            [
                (0, 0),
                (2.75, 0),
                (2.96, 0.14),
                (3, 0.43),
                (2.93, 0.57),
                (2.76, 0.66),
                (2.7, 0.9),
                (2.6, 0.98),
                (2.48, 1.24),
                (2.22, 1.42),
                (0, 1.42),
            ],
            body,
        )
        lat([(2.95, 0.43), (3.025, 0.48), (3.025, 0.64), (2.74, 0.72)], gold)
        lat([(2.71, 0.76), (2.79, 0.82), (2.78, 0.92), (2.65, 0.96)], shade)
        h = {"Pawn": 4.95, "King": 7.55, "Queen": 7.2, "Rook": 6, "Bishop": 6.2}[kind]
        if kind == "Rook":
            lat(
                [
                    (2.25, 1.38),
                    (2.03, 1.72),
                    (1.72, 4.55),
                    (1.87, 5.2),
                    (2.62, 5.7),
                    (2.64, 6.34),
                    (0, 6.34),
                ],
                body,
            )
            lat([(1.73, 4.7), (1.94, 4.8), (1.95, 5.1), (1.88, 5.18)], gold)
            for i in range(8):
                r = yaw(i * pi / 4)
                m.box(r @ [0, 6.92, 2.1], [1.14, 1.22, 1.05], body, r)
                m.box(r @ [0, 7.53, 2.1], [1.16, 0.11, 1.07], gold, r)
            continue
        lat(
            [
                (2.25, 1.32),
                (2.06, 1.52),
                (1.74, 1.67),
                (1.54, 1.95),
                (1.23, 2.53),
                (0.96, h * 0.66),
                (0.91, h - 0.91),
                (1.02, h - 0.45),
                (1.35, h - 0.27),
                (1.72, h - 0.18),
                (1.86, h),
                (1.78, h + 0.17),
                (1.31, h + 0.28),
                (0, h + 0.28),
            ],
            body,
        )
        lat([(1.68, h - 0.17), (1.89, h - 0.06), (1.89, h + 0.07), (1.67, h + 0.12)], gold)
        lat([(1.94, 1.49), (2.04, 1.58), (2.01, 1.72), (1.64, 1.81)], gold)
        if kind == "Pawn":
            m.ball([0, h + 1.59, 0], 1.67, body, 32, 18)
        elif kind == "Bishop":
            lat(
                [
                    (0, h),
                    (1.2, h + 0.31),
                    (1.64, h + 1.13),
                    (1.53, h + 1.86),
                    (0.94, h + 2.9),
                    (0.25, h + 3.68),
                    (0, h + 3.79),
                ],
                body,
            )
            m.ball([0, h + 3.85, 0], 0.4, gold)
        else:
            lat(
                [
                    (0, h),
                    (1.34, h + 0.18),
                    (1.52, h + 0.4),
                    (1.48, h + 1),
                    (2.08, h + 2.4),
                    (2.08, h + 2.7),
                    (1.94, h + 2.75),
                    (0, h + 2.75),
                ],
                body,
            )
            lat([(1.87, h + 2.18), (2.16, h + 2.36), (2.16, h + 2.65), (1.85, h + 2.75)], gold)
            if kind == "King":
                m.ball([0, h + 2.58, 0], [1.52, 0.68, 1.52], shade)
                m.box([0, h + 4.16, 0], [0.55, 2.43, 0.57], gold)
                m.box([0, h + 4.36, 0], [2.05, 0.55, 0.57], gold)
            else:
                for i in range(10):
                    r = yaw(i * tau / 10)
                    m.ball(r @ [0, h + 3, 1.91], 0.42, gold)
                m.ball([0, h + 2.7, 0], 1.25, body, 20, 10)
                m.ball([0, h + 4.03, 0], 0.43, gold)
m = mesh("Plinth")
m.drum([0, -0.95, 0], 3.72, 1.32, stone, 16)
m.drum([0, 0.36, 0], 3.8, 0.18, cream, 16)
m.drum([0, 0.54, 0], 3.51, 0.17, bronze, 16)
m.drum([0, 0.71, 0], 3.42, 0.09, gold, 16)


def chess(kind, p, scale, team, angle=0):
    p = np.asarray(p)
    plant("Plinth", p, scale)
    plant(team + kind, p + Y * 0.8 * scale, scale, angle)
    anchors.append((p + Y * 2.7).tolist())


for i, k in enumerate(["Rook", "Pawn", "Bishop", "Queen", "King", "Pawn", "Rook", "Bishop"]):
    for s, team in [(-1, "Ivory"), (1, "Onyx")]:
        j = [5, 24, 43, 64, 86, 111, 135, 156][i]
        sz = 1.42 if i != 4 else 1.8
        pos = road(j, s * (width[j] + 9.8))
        if (i == 4 and s == 1) or i == 7:
            continue
        chess(k, pos, sz, team)
for i in range(8):
    for j, team in [(-1, "Onyx"), (1, "Ivory")]:
        if i == 0 or (i == 1 and j == 1):
            continue
        k = ["Rook", "Bishop", "Pawn", "Queen", "King", "Bishop", "Pawn", "Rook"][i]
        chess(k, [157 + (i - 3.5) * 14, 0, -118 + j * (35 if k == "Pawn" else 49)], 1.42, team)
for s in [-1, 1]:
    for k, i in enumerate([257, 276, 297, 318, 330]):
        chess(
            ["Queen", "Pawn", "Bishop", "Rook", "Pawn"][k],
            road(i, s * (width[i] + 9)),
            1.28,
            "Onyx" if s == 1 else "Ivory",
        )
for i in [0, 1, 6, 7]:
    chess(
        "Rook" if i in (0, 7) else "Pawn",
        cube + R @ [(i - 3.5) * 19, 81.4, -66.5],
        2.65,
        "Onyx" if i in (1, 7) else "Ivory",
    )
# Parterres, flowering borders and cypress walks
m = mesh("Poplar")
m.turn(
    [0, 0, 0],
    [(0.31, 0), (1.44, 2.1), (1.61, 6.2), (1, 10.6), (0.07, 13.8)],
    np.repeat(mix("153936", "5b9440", [0, 0.12, 0.19, 0.38, 0.72]), 8, axis=0),
    7,
)
m = mesh("Cypress")
m.drum((0, 0, 0), 0.26, 2.1, "58362a", 7, 0.18)
profile = np.array(
    [
        [0.13, 0.74],
        [1.24, 1.14],
        [1.71, 2.24],
        [1.95, 4.4],
        [1.83, 6.8],
        [1.45, 8.7],
        [1.15, 10.48],
        [0.52, 12.41],
        [0.08, 13.55],
    ]
)
# Fluted evergreen spires with lighter new shoots on their outer tips.
a, h = np.meshgrid(np.linspace(0, -tau, 17), np.linspace(0.74, 13.55, 17))
r = np.interp(h, profile[:, 1], profile[:, 0])
groove = 0.11 * np.sin(a * 7 + h * 0.31) + 0.052 * np.cos(a * 3 - h * 1.65)
m.grid(
    np.stack([np.cos(a) * r * (1 + groove), h, np.sin(a) * r * (1 + groove)], 2),
    mix("123e32", "8cb536", 0.06 + 0.55 * (h / 14) ** 1.4 + groove),
)
for i in range(19):
    a = 2.4 * i
    h = 2 + i * 0.5
    rr = np.interp(h, profile[:, 1], profile[:, 0])
    c = mix("14503b", "93ba3b", h * 0.059 + rng.uniform(-0.17, 0.15))
    # Narrow tapering sprays break up the outer edge without alpha overdraw.
    k, t = np.meshgrid(np.linspace(0, -tau, 6), [0, 0.21, 0.56, 0.81, 1])
    radial = rr * (0.7 + t * 0.27)
    radius = rr * np.interp(t, [0, 0.21, 0.56, 0.81, 1], [0, 0.44, 0.33, 0.2, 0])
    m.grid(
        np.stack(
            [
                cos(a) * radial + radius * np.cos(k),
                h + (t - 0.37) * rr * 2.35,
                sin(a) * radial + radius * np.sin(k),
            ],
            2,
        ),
        c * (0.5 + t[..., None] * 0.95),
    )
m = mesh("Boxwood")
m.turn(
    [0, 0, 0],
    [(0.72, 0), (1, 0.19), (1, 0.74), (0.89, 1.31), (0.54, 1.76), (0, 1.84)],
    np.repeat(mix("1d592c", "acc932", [0, 0.12, 0.32, 0.6, 0.87, 1]), 13, axis=0),
    12,
    warp=0.042,
)
m = mesh("Topiary")
m.drum([0, -0.8, 0], 1.3, 1.25, stone, 10, 1.57)
m.drum([0, 0.42, 0], 1.67, 0.24, cream, 10)
m.drum([0, 0.66, 0], 1.54, 0.12, bronze, 10)
m.drum([0, 0.78, 0], 0.25, 2.7, "4b3426", 8)
for y, rad in [(1.6, 1.47), (3.8, 1.23), (5.63, 0.88)]:
    m.ball([0, y, 0], rad, np.repeat(mix("115539", "9dce38", np.linspace(0, 1, 10)), 15, axis=0), 14, 9)
m = mesh("Roses")
for n in range(8):
    a = n * 2.4
    x, z = cos(a) * 0.58, sin(a) * 0.61
    h = rng.uniform(0.37, 0.84)
    # Layered cards drawn from the existing set of flower cutouts.
    tile = [(1, 1), (3, 1), (2, 1), (3, 1)][n % 4]
    for b in [a, a + 1.57]:
        d = np.array([cos(b), 0.1, sin(b)]) * 0.81
        p = np.array([x, h, z])
        coords = np.array([p - d - Y * 0.97, p + d - Y * 0.97, p + d + Y * 0.97, p - d + Y * 0.97])
        uv = (np.array([[0.02, 0.98], [0.98, 0.98], [0.98, 0.02], [0.02, 0.02]]) + tile) / 4
        m.put(coords, [Y] * 4, cream, [0, 1, 2, 0, 2, 3], uv)
m = mesh("Laurel")
m.drum([0, -1, 0], 0.65, 7, "71452d", 8, 0.31)
for i in range(10):
    t = i * 2.4
    p = np.array([3 * cos(t), 6.5 + 0.47 * i, 3 * sin(t)]) if i < 9 else Y * 11
    r = rng.uniform(2.1, 3.8)
    m.ball(p, [r, 0.8 * r, r], mix("2c752d", "a2c531", i * 0.082), 8, 5)
m = mesh("Branches")
for i in range(90):
    t = 2.4 * i
    y = rng.uniform(5.5, 13.4)
    d = np.array([cos(t), 0, sin(t)])
    w = np.cross(Y, d) * 2.34
    p = d * (5.61 - 0.15 * (y - 8.6) ** 2) + Y * y
    k = (Y + d * rng.uniform(-1.6, 0.6)) * 1.65
    tile = (0, 0) if i % 4 else (1, 2)
    uv = (np.array([[0.02, 0.98], [0.98, 0.98], [0.98, 0.02], [0.02, 0.02]]) + tile) / 4
    m.put(
        [p - w - k, p + w - k, p + w + k, p - w + k],
        [unit(d + 0.84 * Y)] * 4,
        mix("80ba45", "fffc94", (y - 5) / 8),
        [0, 1, 2, 0, 2, 3],
        uv,
    )


def tree(x, z, sz=1, y=-0.6):
    for name in ["Laurel", "Branches"]:
        plant(name, [x, y, z], sz)


# Protect the sight line along the carriageway and thin rows on the outer edge.
for i in list(range(0, 330, 3)) + list(range(646, 749, 3)) + list(range(1015, 1080, 3)):
    for side in (-1, 1):
        if on_board(i):
            rng.random()  # Keep the other beds in the same positions.
            continue
        p = road(i, side * (width[i] + 2.58))
        p[1] = max(-0.4, p[1] - 0.34)
        plant("Boxwood", p, [1.55, 0.88, 2.75], atan2(-right[i, 2], right[i, 0]))
        if i % 3 == 0:
            plant("Roses", road(i, side * (width[i] + 1.85), 0.95), 1.31, rng.random() * tau)
        if i % 18 == 0:
            plant("Topiary", road(i, side * (width[i] + 3.12)), 0.92)
for i in range(7, 1081, 12):
    if 324 < i < 638 or 738 < i < 1010:
        continue
    for side in [-1, 1]:
        p = road(i, side * (width[i] + rng.uniform(17, 21)))
        if np.min(np.linalg.norm(center[:, ::2] - p[::2], axis=1) - width) < 5:
            continue
        if 125 < i < 247 or i % 36 == 7:
            continue
        plant("Cypress", [p[0], -0.9, p[2]], rng.uniform(0.98, 1.85), rng.random() * tau)
# Small piers, heraldic pennants and gilt finials
m = mesh("Lantern")
m.box([0, 0.33, 0], [0.77, 1.48, 0.77], stone)
m.box([0, 1.1, 0], [0.9, 0.18, 0.9], cream)
m.drum([0, 1.17, 0], 0.36, 0.3, bronze, 8, 0.21)
m.drum([0, 1.45, 0], 0.155, 2.55, blue, 8, 0.116)
m.drum([0, 4, 0], 0.33, 0.16, gold, 8)
m.drum([0, 4.16, 0], 0.34, 0.83, "fff6a6", 6, 0.47)
m.drum([0, 4.96, 0], 0.59, 0.48, blue, 6, 0.1)
m.ball([0, 5.51, 0], 0.13, gold, 8, 4)
m = mesh("Pennant")
m.drum([0, -0.5, 0], 0.15, 8.9, bronze, 8)
m.ball([0, 8.51, 0], 0.28, gold)
m.box([0, 7.99, 0], [3.6, 0.14, 0.18], gold)
for sign in [-1, 1]:

    def banner(x, h, w, l, c, z=0.08):
        m.box([x, h, sign * z], [w, l, 0.06], c)

    banner(0, 5.62, 2.96, 4.52, "722341", 0.2)
    banner(0, 5.62, 2.72, 4.33, "a8114b", 0.25)
    for x in [-1.4, 1.4]:
        banner(x, 5.62, 0.12, 4.54, gold, 0.27)
    for y in [3.47, 7.75]:
        banner(0, y, 2.8, 0.12, sun, 0.27)
    banner(0, 5.45, 1.58, 0.65, gold, 0.31)
    banner(0, 4.87, 1.39, 0.18, sun, 0.31)
    for x in [-0.67, 0, 0.67]:
        banner(x, 5.85, 0.25, 0.55, sun, 0.31)
        m.ball([x, 6.32 - abs(x) * 0.25, 0.33 * sign], 0.14, gold, 7, 4)
for i in range(11, N, 10):
    if on_board(i):
        continue
    for s in [-1, 1]:
        frame = np.array([right[i], up[i], np.cross(right[i], up[i])]).T
        if 336 < i < 564:
            if i % 20 == 1:
                frame = np.array([right[i], up[i], np.cross(right[i], up[i])]).T
                plant("Lantern", road(i, s * (width[i] + 0.85)), 0.82, frame=frame)
            continue
        if i % 40 == 1 and not 748 < i < 1016:
            plant("Pennant", road(i, s * (width[i] + 4)), frame=frame)
        else:
            plant("Lantern", road(i, s * (width[i] + 0.85)), 0.92, frame=frame)
# Guard rails only where the approaches turn vertical.
m = mesh("Gallery")
for s in [-1, 1]:
    for start, end in [(338, wall[0]), (wall[1], 564)]:
        a = np.arange(start, end + 1)
        for h, b, tint in [(1.1, 0.19, cream), (0.29, 0.11, bronze)]:
            edge = road(a, s * (width[a] + 0.91), h)
            u = up[a] * b
            v = right[a] * b
            strip = np.stack([edge - v + u, edge + v + u, edge + v - u, edge - v - u, edge - v + u], 1)
            for k in range(4):
                m.grid(strip[:, k : k + 2], tint)
        for j in a[::2]:
            frame = np.array([right[j], up[j], np.cross(right[j], up[j])]).T
            m.box(road(j, s * (width[j] + 0.91), 0.54), [0.39, 1.1, 0.4], stone, frame)
# Twin jets of water in stepped pools
# The hairpin surrounds a level garden shared by the queen and fountain.
terrace_height = 13.6
chess("Queen", [80, terrace_height, 138], 2.08, "Ivory")
for a in np.linspace(0, tau, 28, endpoint=False):
    point = [80, terrace_height, 138] + np.array([sin(a), 0, cos(a)]) * 10
    plant("Boxwood", point, 1.88)
    plant("Roses", point + Y * 2.7, 1.76)
# Framed entrance to the main drive.
m = mesh("CrownGate")
for s in [-1, 1]:
    x = 12.92 * s
    for y, h, span, c in [
        (1.2, 2.4, 4, stone),
        (2.3, 0.46, 4.2, cream),
        (2.7, 0.35, 3.8, gold),
        (6.6, 7.6, 3.21, stone),
        (10.5, 0.57, 3.74, cream),
        (10.97, 0.41, 4.27, bronze),
        (11.3, 0.38, 4.3, gold),
        (12.76, 2.5, 3.4, cream),
        (14.05, 0.41, 4.04, stone),
        (14.37, 0.32, 4.14, gold),
    ]:
        m.box([x, y, 0], [span, h, span], c)
    for k in [-1, 1]:
        m.box([x, 6.6, k * 1.63], [2.5, 7.5, 0.13], "8b143e")
        for side in [-1, 1]:
            m.box([x + side * 1.19, 6.6, k * 1.72], [0.13, 7.5, 0.09], gold)
        m.box([x, 6.48, k * 1.71], [1.54, 0.56, 0.14], sun)
        for t in [-0.63, 0, 0.63]:
            m.box([x + t, 6.98, k * 1.71], [0.26, 0.66, 0.15], gold)
            m.ball([x + t, 7.52 - abs(t) * 0.18, k * 1.78], 0.18, sun, 8, 5)
    plant("IvoryPawn" if s == -1 else "OnyxPawn", [x, 14.57, 0], 0.68)
    for z in [-2.4, 2.4]:
        for dx in [-0.9, 0.9]:
            plant("Roses", [x + s * dx, 0.71, z], 1.68)
# Curved keystone arch with a gilded cornice.
for j in range(23):
    theta = np.linspace(j / 23 * pi, (j + 1) / 23 * pi, 3)
    p = np.stack([11.7 * np.cos(theta), 9.2 + 3.99 * np.sin(theta), np.zeros(3)], axis=1)
    for y, h, d, c in [
        (0, 1.49, 2.47, [stone, cream][j % 2]),
        (0, 0.15, 2.65, gold),
        (1.5, 0.22, 2.69, gold),
    ]:
        pts = np.stack(
            [
                p + Y * y - Z * d * 0.5,
                p + Y * y + Z * d * 0.5,
                p + Y * (y + h) + Z * d * 0.5,
                p + Y * (y + h) - Z * d * 0.5,
                p + Y * y - Z * d * 0.5,
            ],
            1,
        )
        for k in range(4):
            m.grid(pts[:, k : k + 2], c)
for side in [-1, 1]:
    m.ball([0, 13.8, side * 1.4], [2.06, 2.06, 0.22], gold, 24, 12)
    m.ball([0, 13.8, side * 1.56], [1.89, 1.89, 0.18], blue, 24, 12)
    for j in range(3):
        m.box([(j - 1) * 0.84, 14.1, side * 1.8], [0.37, 1.07, 0.23], gold)
        m.ball([(j - 1) * 0.84, 14.9 - 0.3 * abs(j - 1), side * 1.84], 0.22, sun)
    m.box([0, 13.59, side * 1.8], [2.04, 0.71, 0.24], gold)
    m.box([0, 12.93, side * 1.8], [1.91, 0.26, 0.24], sun)
m = mesh("Fountain")
for rad, h, c in [(8.2, 0.42, stone), (8.44, 0.75, cream), (8, 1, "38cbd1"), (4.88, 1.09, "109fae")]:
    m.drum([0, h - 0.91, 0], rad, 0.91, c, 40)
for h, r in [(1, 3.8), (4, 2.54), (6.4, 1.45)]:
    m.turn(
        [0, h, 0],
        [(0, 0), (0.46 * r, 0), (0.23 * r, 0.4), (0.17 * r, 1.36), (0.9 * r, 1.93), (r, 2.3), (0, 2.3)],
        stone,
        24,
    )
    m.drum([0, h + 2.28, 0], r, 0.12, cream, 24)
    m.drum([0, h + 2.4, 0], 0.9 * r, 0.04, "56ecf8", 24)
for i in range(16):
    d = np.array([sin(i * pi / 8), 0, cos(i * pi / 8)])
    v = np.cross(Y, d)
    for h, r, b, span in [(3.38, 3.34, 2.4, 3.5), (5.67, 2.28, 2.32, 1.2), (8.9, 1.27, 3, 1.1)]:
        a = np.linspace(0, 1, 12)[:, None]
        p = d * (r + span * a) + Y * (h + 2.4 * a - (b + 2.4) * a * a)
        m.grid(
            np.stack([p + v * 0.08, p + d * 0.08, p - v * 0.08, p - d * 0.08, p + v * 0.08], 1), "a6faff"
        )
m.ball([0, 9.3, 0], 0.65, gold)
pools = [
    ((102, 0, -28), 1.36),
    ((202, 0, -47), 1.23),
    ((-41, 0, -92), 1.68),
    ((32, 0, -153), 1.93),
    ((281, 0, -95), 1.36),
    ((45, 0, 76), 1.56),
    ((97, 0, 15), 1.28),
    ((76, terrace_height, 111), 1.28),
]
for p, scale in pools:
    plant("Fountain", p, scale)
    for i in range(16):
        d = np.array([cos(i * pi / 8), 0, sin(i * pi / 8)])
        if i % 4:
            plant("Roses", p + d * 9.39 * scale, scale)
        else:
            plant("Topiary", p + d * 10.15 * scale, scale)


# Italian villa, campanile and distant terracotta farmsteads
def roof(m, y, w, d, h):
    w, d = w / 2, d / 2
    for s in [-1, 1]:
        a, b = [-w, y, s * d], [w, y, s * d]
        c, e = [w - d, y + h, 0], [-w + d, y + h, 0]
        m.face([a, b, c, e][::s], "bd5027")
        m.face([[s * w, y, d], [s * w, y, -d], [s * (w - d), y + h, 0]][::s], "e06a31")
        m.box([0, y, s * d], [w * 2, 0.24, 0.3], "ec853d")
    m.box([0, y + h, 0], [2 * (w - d), 0.24, 0.42], "fa954b")


m = mesh("Villa")
for x, w, h, d in [
    (0, 19, 17, 14),
    (-25, 13, 14, 12),
    (25, 13, 14, 12),
    (-13.5, 9, 10, 9),
    (13.5, 9, 10, 9),
]:
    m.frame([x, 0, 0])
    m.box([0, h * 0.5 - 1, 0], [w, h + 2, d], "ffca7e" if x else "ffe0a2")
    for s in [-1, 1]:
        for y in (1, h * 0.45, h * 0.5, h - 0.85, h):
            m.box([0, y, 0], [w + 1, 0.32, d + 1], cream)
        for t in [-1, 1]:
            m.box([t * (w * 0.5 - 0.4), h * 0.5, s * d * 0.5], [0.91, h, 0.51], stone)
        for dx in np.arange(-(w // 4 - 1), w // 4, 2) * 1.95:
            for y in [h * 0.27, h * 0.73]:
                m.box([dx, y, s * d * 0.5], [2.5, h * 0.32, 0.26], cream)
                m.box([dx, y, s * (d * 0.5 + 0.15)], [1.84, h * 0.26, 0.25], "234058")
                m.box([dx, y, s * (d * 0.5 + 0.3)], [0.095, h * 0.26, 0.1], gold)
                m.box([dx, y - h * 0.15, s * (d * 0.5 + 0.32)], [2.76, 0.36, 0.83], stone)
                for t in [-1, 1]:
                    m.box([dx + t * 1.35, y, s * (d * 0.5 + 0.14)], [0.71, h * 0.27, 0.21], "226450")
    roof(m, h + 0.29, w + 1.6, d + 1.6, 3)
m.frame()
for s in [-1, 1]:
    m.box([0, 8.35, s * 9.1], [20.7, 1, 6], cream)
    m.box([0, 0.44, s * 9.1], [21, 1.22, 6], stone)
    m.face([[-10.35, 8.81, 12 * s], [10.35, 8.81, 12 * s], [0, 13, 12 * s]][::s], cream)
    # Tile the sloping roof and give the pediment an inset royal seal.
    for side in (-1, 1):
        a, b = [0, 13.2, 12.42 * s], [10.8 * side, 8.85, 12.42 * s]
        m.face([a, b, [b[0], b[1], 6.9 * s], [0, 13.2, 6.9 * s]][:: s * side], "c14623")
        m.face([a, [a[0], a[1] - 0.35, a[2]], [b[0], b[1] - 0.35, b[2]], b][:: s * side], gold)
    m.box([0, 8.78, 12.1 * s], [21.4, 0.28, 0.7], gold)
    m.ball([0, 10.48, s * 12.01], [1.55, 1.55, 0.29], gold, 24, 10)
    m.ball([0, 10.48, s * 12.18], [1.31, 1.31, 0.27], blue, 24, 10)
    for dx in [-0.5, 0, 0.5]:
        m.box([dx, 10.68, 12.46 * s], [0.25, 0.84, 0.15], gold)
    m.box([0, 10.23, 12.46 * s], [1.26, 0.41, 0.13], gold)
    for x in [-9, -5.5, -2, 2, 5.5, 9]:
        m.drum([x, 1, s * 11], 0.64, 7.21, cream, 12, 0.49)
        m.box([x, 7.62, s * 11], [1.56, 0.63, 1.6], stone)
        m.box([x, 1.3, s * 11], [1.63, 0.69, 1.63], stone)
m = mesh("Bell")
m.box([0, 11, 0], [6.3, 25, 6.3], "eeae68")
for y in [1, 17, 22, 29, 30]:
    m.box([0, y, 0], [7.6, 0.69, 7.6], cream)
m.box([0, 26, 0], [5.3, 6, 5.3], "4b3637")
for a in range(4):
    m.frame(r=yaw(a * pi / 2))
    for x in [-2.84, 0, 2.84]:
        m.box([x, 26, 2.95], [0.81, 6, 0.83], cream)
    m.box([2.84, 11, 2.95], [0.68, 22, 0.58], stone)
    m.ball([0, 19.5, 3.2], [1.79, 1.79, 0.24], cream, 16)
    m.box([0, 20, 3.48], [0.15, 1.17, 0.1], blue)
    m.box([0.4, 19.56, 3.48], [0.91, 0.16, 0.1], blue)
m.drum([0, 30, 0], 5.35, 9.3, "2d817b", 4, 0.3)
m.ball([0, 39.7, 0], 0.66, gold)
m = mesh("Farm")
m.box([0, 2, 0], [14, 9, 8], stone)
roof(m, 6.5, 15, 9, 3.1)
for s in [-1, 1]:
    for x in [-5, -1.7, 1.7, 5]:
        m.box([x, 4, s * 4], [1.4, 2.32, 0.2], "364757")
    m.box([s * 7, 4, 0], [0.2, 2.32, 1.4], "364757")
m.box([-4, 8, -0.4], [1.6, 3, 1.2], shadow)
for x, z, s, a in [
    (53, -198, 1.87, -0.18),
    (312, -131, 1.64, -1.56),
    (-106, 52, 1.42, 1.28),
    (135, -255, 1.32, -0.37),
]:
    plant("Villa", [x, 0, z], s, a)
    plant("Bell", [x, 0, z] + yaw(a) @ [40 * s, 0, -12 * s], s * 1.18, a)
    for side in (-1, 1):
        for j in range(6):
            pos = [x, 0, z] + yaw(a) @ [(j * 6 + 5) * s * side, 0, 14 * s]
            plant("Cypress", pos, s * rng.uniform(0.68, 1.09))
for i in range(128):
    x, z = rng.uniform(-125, 333), rng.uniform(-190, 231)
    if min(np.linalg.norm(center[:, ::2] - [x, z], axis=1) - width) < 18:
        continue
    if 92 < x < 219 and -182 < z < -53:
        continue
    if 191 < x < 320 and 0 < z:
        continue
    tree(x, z, rng.uniform(0.91, 2.11))
# Cypress rows on terraces and planted avenues.
for j in range(20):
    for x, z in [(275, -152 + j * 8), (-76, -146 + j * 16), (8 + j * 10, -185), (-35 + j * 9, 217)]:
        plant("Cypress", [x, -0.8, z], rng.uniform(0.97, 1.8))
# Grade the garden from the actual banked cross sections. Only the two
# approaches touch the hill: the vertical board must not become a ridge.
m = mesh("Estate")
gx = np.r_[np.arange(-204, -70, 5.0), np.arange(-70, 290, 1.85), np.arange(291, 447, 5.0)]
gz = np.r_[np.arange(-321, -95, 5.0), np.arange(-95, 240, 1.85), np.arange(241, 352, 5.0)][::-1]
x, z = np.meshgrid(gx, gz)
p = np.stack((x, z), 2)
land = np.r_[0:353, 551:N]
samples = road(land[:, None], (width[land, None] + 1.25) * np.linspace(-1, 1, 29))
points = samples.reshape(-1, 3)
dist, near = cKDTree(points[:, ::2]).query(p)
# Extend the outside of each bend into an undulating slope. Average several
# profiles away from the kerb, blending the inside of the hairpin together.
top = points[near, 1]
spread = np.maximum(16.0, top * 1.72 + 13)
slope = top * ease(1 - dist / spread)
slope += (
    np.minimum(1.0, np.maximum(top, 0) * 0.24)
    * ease(dist / 11)
    * ease(1 - dist / spread)
    * (1.7 * np.sin(x * 0.17) + 1.2 * np.sin(z * 0.23))
)
height = (1 - ease(dist / 11)) * gaussian_filter(slope, 0.65) + ease(dist / 11) * gaussian_filter(
    slope, 3.8
)
height -= 0.57
# Flat terraces for the queen and the central fountain, with soft shoulders.
for tx, tz, rad, level in [
    (80, 138, 12, terrace_height),
    (76, 111, 15, terrace_height),
    (45, 76, 17, 0),
    (97, 15, 14, 0),
]:
    blend = ease((rad + 11 - np.hypot(x - tx, z - tz)) / 11)
    height += (level - 0.22 - height) * blend
# Keep the grass below both lanes and the marble playing surface.
height = np.minimum(height, top - 0.48 + np.maximum(0, dist - 1.6) * 0.94)
height = np.minimum(height, -0.45 + np.maximum(0, np.maximum(abs(x - 157), abs(z + 118)) - 59))
ground = RegularGridInterpolator((gz, gx), height, bounds_error=False, fill_value=-0.45)


def soil(x, z):
    return ground((z, x)).item()


shade = np.minimum(
    np.clip((dist + 1.6) / 5, 0.43, 1.0),
    0.74 + 0.042 * np.sin(x * 0.24 + z * 0.14) + 0.047 * np.sin(z * 0.38 + x * 0.16),
)
tint = mix("387735", "b2ce50", shade**2)
steep = np.hypot(*np.gradient(height, gz, gx))
tint = mix(tint, "928971", ease((steep - 0.85) / 0.95))
m.grid(np.stack([x, height, z], 2), tint)
# Tight ornamental beds beside the start and along the square.
for x, z, dx, dz in [
    (-34, -52, 11, 23),
    (74, -151, 17, 17),
    (160, -205, 24, 16),
    (186, -29, 26, 24),
    (101, 18, 23, 26),
    (40, 80, 17, 21),
]:
    for s in [-1, 1]:
        for t in range(-1, 2, 2):
            a, b = (dx, dz) if s == 1 else (dz, dx)
            for i in np.arange(-a + 1, a, 3.1):
                px, pz = (i, t * b) if s == 1 else (t * b, i)
                pos = [x + px, 0, z + pz]
                if np.min(np.linalg.norm(center[:, ::2] - np.array(pos)[::2], axis=1) - width) < 6:
                    continue
                plant("Boxwood", pos, [1.9, 1, 1.4] if s == 1 else [1.4, 1, 1.9])
                plant("Roses", np.array(pos) + Y * 1.27, 1.15)


# The Lombard plain gives way to folded foothills and the Orobie ridges.
def terrain(x, z):
    r = np.hypot(x - 108, z - 23)
    hills = (
        44
        + 23 * np.sin(0.023 * x + 0.017 * z)
        + 14 * np.cos(0.039 * z - 0.007 * x)
        + 8 * np.sin(0.056 * x + 0.027 * z)
    )
    return -1.32 + np.clip((r - 208) / 151, 0, 1) ** 1.4 * hills


m = mesh("Orchards")
for i in range(-14, 15):
    for j in range(-17, 18):
        x, z = np.meshgrid(np.linspace(43 * i, 43 * i + 43, 7), np.linspace(32 * j + 32, 32 * j, 5))
        x, z = x + 0.21 * z + 17 * np.cos(z * 0.009) + 106, z + 14 * np.sin(x * 0.021) + 22
        if not 181 < np.hypot(x[2, 3] - 108, z[2, 3] - 23) < 570:
            continue
        veg = rng.choice(
            ["99b640", "578f3d", "639d54", "487947", "d3b153", "dbc86b", "98b457", "7cae48"]
        )
        m.grid(
            np.stack([x, terrain(x, z), z], 2),
            rgb(veg) * np.linspace(0.63, 1.08, 5)[:, None, None] * np.ones((1, 7, 1)),
        )
        if rng.random() < 0.54:
            for a, b in zip(x[:, 0], z[:, 0]):
                plant("Poplar", [a, terrain(a, b) - 2, b], rng.uniform(0.58, 1.18))
        if rng.random() < 0.09:
            a, b = x[2, 3], z[2, 3]
            plant("Farm", [a, terrain(a, b), b], rng.uniform(0.75, 1.6), rng.random() * pi)
for x, z in [(-234, -155), (391, -237), (77, -365), (-256, 133), (103, 395), (448, 72)]:
    plant("Bell", [x, terrain(x, z) - 4, z], 1.33)
    for i in range(13):
        a, b = x + rng.uniform(-50, 50), z + rng.uniform(-22, 26)
        plant("Farm", [a, terrain(a, b) - 0.4, b], rng.uniform(0.87, 1.83), rng.uniform(-1, 1))
m = mesh("Orobie")
a, r = np.meshgrid(np.linspace(0, tau, 601), np.linspace(400, 930, 65))
x, z = r * np.sin(a), r * np.cos(a)


def noise(x, z, period):
    i, j = x / period, z / period
    u, v = i % 1, j % 1
    i, j = np.floor(i).astype(int), np.floor(j).astype(int)
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    pattern = np.random.default_rng(550 + period).uniform(-1, 1, (256, 256))

    def row(t):
        return (1 - u) * pattern[i % 256, t % 256] + u * pattern[(i + 1) % 256, t % 256]

    return (1 - v) * row(j) + v * row(j + 1)


dist = r + noise(x, z, 84) * 28
h = np.maximum(
    93 + 48 * noise(x, z, 75) - abs(dist - 528) * 1.44,
    193 + 74 * noise(x, z, 147) - abs(dist - 735) * 1.36,
)
for scale, delta in [(95, 71), (39, 37), (18, 19), (9, 10), (4, 4)]:
    h += delta * (0.35 - abs(noise(x, z, scale)))
h -= np.maximum(0, 480 - r) * 2.1
p = np.stack([x + 108, h, z + 23], 2)
dv, du = np.gradient(p, axis=(0, 1))
normal = unit(np.cross(dv, du))
grade = normal[:, :, 1]
crags = noise(x, z, 18)
colors = mix("195448", "79a158", grade + crags * 0.35)
colors = mix(colors, mix("445777", "adaba4", grade + crags * 0.4), (h - 105) / 61 + (0.53 - grade) * 1.7)
colors = mix(colors, "f4f9ff", (h - 216) / 64 + (grade - 0.67) * 2.1 + crags * 0.51)
# Narrow rock buttresses and cool shadow in valleys.
relief = np.clip(0.77 + 0.3 * normal[:, :, 0] - 0.2 * normal[:, :, 2] + 0.32 * grade, 0.38, 1.22)
for k in (1, 3, 7):
    relief *= np.clip(1.0 - 0.037 * (np.roll(h, k, 1) + np.roll(h, -k, 1) - 2 * h) / k, 0.61, 1.08)
colors *= relief[..., None]
m.grid(p[:, ::-1], colors[:, ::-1], n=normal[:, ::-1])
# Leave clear basins and keep trees out of the palace porticoes.
for name in ["Cypress", "Laurel", "Branches", "Roses", "Boxwood", "Topiary"]:

    def clear(row):
        x, y, z = row[:3]
        if name in ["Laurel", "Branches"] and np.hypot(x - 76, z - 111) < 21:
            return False
        if name in ["Laurel", "Branches", "Cypress"] and abs(x - 52) < 18 and -220 < z < -151:
            return False
        for (u, _, v), size in pools:
            if np.hypot(x - u, z - v) < 8.7 * size:
                return False
        return True

    places[name] = [row for row in places[name] if clear(row)]
for key in ["Farm", "Poplar"]:
    places[key] = [r for r in places[key] if np.hypot(r[0] - 108, r[2] - 23) > 244]
# Root all hillside plants at the local grade. The hairpin garden
# and its monument are already positioned on the raised terrace.
for name in ["Cypress", "Laurel", "Branches", "Roses", "Boxwood", "Topiary"]:
    for row in places[name]:
        x, y, z = row[:3]
        if y > 6 or z < -55:
            # Follow the outer lip where the raised bed rolls into the bank.
            if name in ["Boxwood", "Roses", "Topiary"] and z > -90:
                cap = soil(x, z) + (
                    2.84 if name == "Roses" and y > 16 else 1.15 if name == "Roses" else 0.0
                )
                row[1] = min(y, round(cap, 3))
            continue
        if name in ["Cypress", "Laurel", "Branches"]:
            row[1] = round(soil(x, z) - 0.66, 3)
        elif name == "Roses":
            row[1] = round(soil(x, z) + 1.2, 3)
        else:
            row[1] = round(soil(x, z) - 0.28, 3)

# Gateways and parallel alleys of pencil cypresses. Vary height and
# rotation slightly while keeping a cadence related to the size of the tiles.
trees = random.Random(115)


def spire(x, z, h, base=None):
    if base is None:
        base = soil(x, z)
        nearby = center[:, 1] - np.abs(right[:, 1]) * width < base + h * 1.06 + 3
        if np.min(np.linalg.norm(center[nearby, ::2] - [x, z], axis=1) - width[nearby]) < 5:
            return
        if any(np.hypot(x - a, z - b) < 8.7 for a, _, b, *_ in places["Plinth"]):
            return
        if any(np.hypot(x - a, z - b) < 9 * size + 3 for (a, _, b), size in pools):
            return
        if any(np.hypot(x - a, z - b) < 5.4 for a, _, b, *_ in places["Cypress"]):
            return
    scale = h * trees.uniform(0.94, 1.05) / 13.55
    girth = scale * trees.uniform(0.49, 0.57)
    plant("Cypress", [x, base - 0.67, z], [girth, scale, girth], trees.random() * tau)


for s in [-1, 1]:
    for j in range(11):
        spire(157 + 11 * j - 55, -118 + s * 61, 31 if j % 5 == 0 else 24)
    for dz in [-51, -41, -31, -21, 21, 31, 41, 51]:
        spire(157 + s * 61, -118 + dz, 29 if abs(dz) == 21 else 24)
    # A colonnade at the foot of the cube. Keep the two ramps open.
    for j in range(15):
        for xx, zz in [(s * 87, 11 * j - 77), (11 * j - 77, s * 87)]:
            x, _, z = cube + R @ [xx, 0, zz]
            spire(x, z, 36 if j % 7 == 0 else 28)

# Boxed cypresses crown the upper terrace behind the giant pieces.
m = mesh("Terrace")
for j in range(9):
    local_x = (j - 4) * 14
    p = cube + R @ [local_x, 81.38, -39]
    for y, h, span, c in [(0.65, 1.4, 8.5, stone), (1.4, 0.36, 9, cream), (1.64, 0.15, 8.4, green)]:
        m.box(p + Y * y, [span, h, span], c, R)
    spire(p[0], p[2], 21 if j % 2 == 0 else 16, p[1] + 1.6)
# Low planting on the raised return, leaving views over the valley.
for i in range(745, 1021, 4):
    for side in (-1, 1):
        x, _, z = road(i, side * (width[i] + 3.7))
        y = soil(x, z)
        plant("Boxwood", [x, y - 0.38, z], [1.45, 1.02, 2.14], atan2(-right[i, 2], right[i, 0]))
        plant("Roses", [x, y + 1.06, z], 1.28, trees.random() * tau)
for i in range(756, 1010, 13):
    x, _, z = road(i, -(width[i] + 9.8))
    spire(x, z, trees.uniform(11, 17))
# Smaller drifts of flowering shrubs follow the slopes between avenues.
for j in range(104):
    i = trees.randrange(743, 1020)
    x, _, z = road(i, -(width[i] + trees.uniform(11, 38)))
    if soil(x, z) < 1.9 or np.min(np.linalg.norm(center[:, ::2] - [x, z], axis=1) - width) < 9:
        continue
    for _ in range(trees.randint(3, 6)):
        px, pz = x + trees.uniform(-2.8, 2.8), z + trees.uniform(-2.8, 2.8)
        y = soil(px, pz)
        size = trees.uniform(0.65, 1.52)
        plant(
            "Boxwood", [px, y - 0.75 * size, pz], [size * 1.22, size, size * 1.48], trees.random() * tau
        )
        if trees.random() < 0.54:
            plant("Roses", [px, y + 0.65 * size, pz], size, trees.random() * tau)
write_glb(out / "tracks/chess.glb", models)
(out / "road/garden.json").write_text(
    json.dumps(
        dict(garden=places, anchors=anchors, sections=sections), separators=(",", ":"), allow_nan=False
    )
)
