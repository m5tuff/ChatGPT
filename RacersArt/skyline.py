"""Generate the Skyline Circuit water gardens from the imported City race line."""

import json, random, sys
from pathlib import Path
import numpy as np
from skyline_gate import gantry
from garden_mesh import Mesh, write_glb, unit, yaw, rgb, mix, X, Y, Z, pi, tau, sin, cos

out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / "GodotRacers"
data = json.loads((out / "road/city.json").read_text())
route = np.array(data["path"])
N = len(route)
center = route[:, :3]
up = unit(route[:, 5:8])
right = unit(np.cross(np.roll(center, -1, 0) - np.roll(center, 1, 0), up))
widths = route[:, 3:5]
step = data["scale"] * 0.5
rng = random.Random(855)
# Ease the steep outer camber into a level starting plaza. The runtime
# uses the same multipliers for tire contact and painted markings.
plaza = {}
for i in range(-70, 27):
    t = np.clip(max((-i - 47) / 23, (i - 12) / 15), 0.0, 1.0)
    factor = float(t * t * (3 - 2 * t))
    route[i, 8:] *= factor
    plaza[str(i % N)] = factor
models = {}
places = {}


def mesh(key):
    models[key] = Mesh()
    return models[key]


def instance(key, p, scale=1, axis=np.eye(3)):
    places.setdefault(key, []).append(np.round(np.r_[p, (axis * scale).T.ravel()], 5).tolist())


def course(i, d=0, h=0):
    i = np.asarray(i) % N
    pos = np.clip(14 + np.array(d) / step, 0, 28)
    j = np.minimum(27, pos.astype(int))
    offset = route[i, 8 + j] * (1 - (pos - j)) + route[i, 9 + j] * (pos - j)
    return center[i] + right[i] * np.asarray(d)[..., None] + up[i] * (offset + h)[..., None]


def frame(i):
    return np.array([right[i], up[i], np.cross(right[i], up[i])]).T


def roll(a):
    return np.array([[cos(a), -sin(a), 0], [sin(a), cos(a), 0], [0, 0, 1]])


def tube(m, path, r, c, k=8, axis=Y):
    p = np.asarray(path)
    tangent = unit(np.gradient(p, axis=0))
    u = unit(np.cross(tangent, axis))
    v = np.cross(tangent, u)
    a = np.linspace(0, tau, k + 1)
    n = u[:, None] * np.cos(a)[None, :, None] + v[:, None] * np.sin(a)[None, :, None]
    m.grid(p[:, None] + n * np.broadcast_to(r, len(p))[:, None, None], c, n=n)


def ring(m, p, u, v, r, c):
    a = np.linspace(0, tau, 65)[:, None]
    tube(m, p + u * np.cos(a) + v * np.sin(a), r, c, 8, np.cross(u, v))


def grade(p, ramp):
    return np.repeat(mix(ramp[0], ramp[1], np.linspace(0, 1, p[1] + 1)), p[0] + 1, axis=0)


white = "f7ffff"
silver = "b9dcf2"
lime = "b5ed14"
green = "59c816"
aqua = "16efff"
sky = "02baf7"
ink = "103b6d"
blue = "0865c7"
orange = "ff9433"
shell = mesh("Porcelain")
glow = mesh("Luminous")
glass = mesh("Crystal")
lawn = mesh("Meadow")
idx = np.arange(N + 1)
w = widths[idx % N]
# Sample the original banks, including the shoulders. UV.x measures metres
# from centre and UV.y is continuous around the loop.
path = mesh("Drive")
d = np.concatenate([-w[:, 0:1] * np.linspace(1, 0, 14)[:-1], w[:, 1:] * np.linspace(0, 1, 14)], axis=1)
p = course(idx[:, None], d)
path.grid(
    p,
    white,
    np.stack([d, np.broadcast_to(idx[:, None] * 1.25, d.shape)], 2),
    n=unit(np.cross(np.gradient(p, axis=1), np.gradient(p, axis=0))),
)
for s in (-1, 1):
    edge = w[:, int(s == 1)]
    base = course(idx, s * edge)

    # Low, open verges along the approach to the grid.
    height = np.clip(np.minimum((N - idx - 46) / 9, (idx - 15) / 7), 0.18, 1.0)[:, None]

    def strip(m, a, b, h, k, c, spacing=2):
        sel = np.unique(np.r_[idx[::spacing], N])
        m.grid(
            np.stack(
                [
                    base + right[idx % N] * (s * x) + up[idx % N] * y * (height if y > 0 else 1.0)
                    for x, y in [(a, h), (b, k)]
                ],
                1,
            )[sel, ::s],
            c,
        )

    strip(shell, 0, 1.3, 0, 0.2, white, 1)
    strip(shell, 1.3, 2.4, 0.2, 0.29, green)
    strip(shell, 2.4, 2.4, 0.29, -2.4, silver)
    strip(shell, 2.4, 0, -2.4, -2.7, blue)
    strip(glow, 0, 0, 0, 1.02, ink, 1)
    strip(shell, 0, 0.86, 1.02, 1.02, white, 1)
    strip(shell, 0.86, 0.86, 1.02, 0, sky, 1)
    strip(glow, -0.04, -0.04, 0.5, 0.88, aqua, 1)
    # Painted curbs follow the real camber.
    for i in range(22, N - 50, 2):
        a = np.arange(i, i + 3)
        ribbon = np.stack([course(a, s * (edge[a] - v), 0.045) for v in [0.82, 0.01]], 1)
        shell.grid(ribbon[:, ::s], white if i % 4 == 0 else sky if i < 440 else lime)
    for i in range(23, N - 53, 9):
        j = idx[i : i + 4]
        if len(j) > 1:
            glow.grid(
                np.stack([base[j] - right[j % N] * (s * 0.07) + up[j % N] * h for h in [0.14, 0.43]], 1)[
                    :, ::s
                ],
                lime,
            )
    # A white structural spine follows the skyway over the lagoon.
    strip(shell, 0, -2.6, -2.7, -3.15, white)
for i in range(9, N, 21):
    p = center[i]
    # End the column below the low side of the bank and cant the cap.
    top = p - up[i] * 3.85
    tube(shell, [p - Y * (p[1] + 9), top - 4 * Y, top], [1.68, 1.68, 1.89], silver, 10, X)
    shell.frame(top, frame(i))
    shell.drum(-Y * 1.6, 2.0, 2.22, white, 12, 3.9)
    shell.frame()
# Reflecting canals and banks.
water = mesh("Lagoon")
water.face([[-920, -5, 900], [950, -5, 900], [950, -5, -980], [-920, -5, -980]], white)

# Elevated capsule towers. Vary plan, taper, setbacks, fins and crown.
masses = []


def clear(x, z):
    return np.min(np.linalg.norm(center[:, ::2] - [x, z], axis=1) - widths.max(axis=1))


def free(x, z, r):
    return clear(x, z) > r + 3 and all(np.hypot(x - a, z - b) > r + sz + 1 for a, b, sz in masses)


def tower(x, z, r, H, kind, far=False):
    # Step down the central skyline to frame the conservatory and grid.
    if z < -265 and -120 < x < 0:
        H = min(H, 81)
    masses.append((x, z, r * 1.14))
    c = rng.choice(["008fe6", "009af4", "00c9eb", "086ed1", "00babd", "088bf5"])
    pos = np.array([x, -6, z])
    axis = yaw(rng.uniform(0, tau))
    k = 16 if far else 32
    # Superellipse corners on offices, round pods on residential buildings.
    power = [0.52, 1.0, 0.36, 1.0, 0.75][kind]
    a = np.linspace(0, -tau, k + 1)

    def shape(q):
        return np.sign(q) * abs(q) ** power

    direction = (
        np.stack([shape(np.cos(a)), a * 0, shape(np.sin(a)) * (0.79 if power < 1 else 1.0)], 1) @ axis.T
    )
    terraces = (
        [(0, 1.0), (0.47, 0.86), (0.77, 0.7), (1.0, 0.7)]
        if kind == 2
        else (
            [(0, 0.98), (0.72, 0.98), (1, 0.65)]
            if kind == 4
            else [(0, 1.0), (1, 0.93 if kind == 0 else 1.0)]
        )
    )
    for j in range(len(terraces) - 1):
        (lo, b), (hi, t) = terraces[j : j + 2]
        bottom = pos + Y * (H * lo)
        top = pos + Y * (H * hi)
        if kind == 2:
            t = b
        pts = np.stack([bottom + direction * r * b, top + direction * r * t])
        cols = max(9, round(tau * r / 3.15))
        uv = np.stack(
            [np.stack([np.linspace(0, cols, k + 1), np.full(k + 1, y * H / 3.4)], 1) for y in [lo, hi]]
        )
        glass.grid(pts, c, uv)
        # Recessed seals and white eaves.
        for h, rad, color in [(0, 1.065, white), (-1.3, 1.02, sky)]:
            if far and h:
                continue
            edge = direction * rad * t * r
            shell.grid(np.stack([top + edge + Y * (h - 1.06), top + edge + Y * h]), color)
            shell.grid(np.stack([top + edge + Y * h, top + edge * 0.001 + Y * h]), white)
        if not far:
            for n in range(0, k, 8 if kind in (0, 1, 3) else 4):
                rib = direction[n]
                tube(shell, [bottom + rib * r * b, top + rib * r * t], 0.42, white, 6, X)
            if kind in (1, 3):
                for h in np.arange(lo * H + 11, hi * H - 2, 10 if kind == 1 else 16):
                    edge = direction * r * 1.045 + pos
                    shell.grid(np.stack([edge + Y * h, edge + Y * (h + 1)]), white)
                    shell.grid(
                        np.stack([edge + Y * (h + 1), pos + direction * r * 0.95 + Y * (h + 1)]), lime
                    )
    # Spiral garden terraces on the waterfront offices.
    if not far and kind in (0, 2, 4):
        for j, h in enumerate(np.arange(16.0, H * 0.72, 14.0)):
            scale = 1.0 - 0.07 * h / H if kind == 0 else 0.98
            if kind == 2:
                scale = next(a[1] for a, b in zip(terraces, terraces[1:]) if a[0] * H <= h <= b[0] * H)
            inner = pos + Y * h
            arc = direction[(np.arange(15) + j * 7) % k]
            rim = inner + arc * (scale * r + 2.2)
            shell.grid(np.stack([rim - Y * 0.8, rim]), white)
            shell.grid(np.stack([rim, inner + arc * scale * r]), green)
            glow.grid(np.stack([rim - Y * 0.94, rim - Y * 0.78]), aqua)
            for d in arc[1:-1:2]:
                instance("Crown", inner + d * (scale * r + 1), 0.36)
    roof = pos + Y * H
    if kind in (1, 4):
        shell.drum(roof, r * 0.54, 3.2, white, k, r * 0.45)
        shell.drum(roof + Y * 3, r * 0.13, H * 0.14, white, 8, 0.09)
        glow.ball(roof + Y * (3 + H * 0.14), 0.87, aqua, 8, 5)
    elif not far:
        shell.drum(roof, r * 0.57, 1.15, green, k)
        for j in range(5):
            instance("Crown", roof + direction[j * 5] * r * 0.53, 0.48)
    if not far:
        shell.drum([x, -7, z], r + 2, 9, white, k)
        shell.drum([x, 2, z], r + 1.9, 0.55, lime, k)
        # Recessed lobby and double cornices.
        for h in (4.1, 10.6):
            edge = direction * (1.025 * r + 1.24) + [x, h, z]
            shell.grid(np.stack([edge - Y * 0.72, edge]), white)
            shell.grid(np.stack([edge, pos + direction * r * 0.95 + Y * (h + 6)]), green)
            glow.grid(np.stack([edge - 0.95 * Y, edge - 0.7 * Y]), aqua)
        for t in range(0, k, 3):
            shell.drum(direction[t] * r * 1.03 + [x, 2, z], 0.33, 8.35, silver, 7, 0.47)


# Canopied boulevard trees and flower sprays.
m = mesh("Crown")
for j in range(7):
    a = j * 2.4
    m.ball(
        [2 * cos(a), 0.33 * j, 2 * sin(a)], [1.99, 1.88, 1.92], grade((8, 5), ("277934", "ceef3a")), 8, 5
    )
m = mesh("Trunk")
m.drum(-Y * 1, 0.5, 8, "704e3b", 9, 0.21)
for j in range(4):
    a = j * 1.57
    tube(m, [Y * 3.4, [cos(a) * 2.5, 7, sin(a) * 2.5]], [0.27, 0.12], "745034", 6)
m = mesh("Foliage")
for j in range(64):
    a = j * 2.4
    d = np.array([cos(a), 0, sin(a)])
    h = rng.uniform(-1.95, 4.31)
    p = d * (4.31 - 0.23 * (h - 1.2) ** 2) + Y * h
    w = np.cross(Y, d) * 2.21
    v = (Y + d * rng.uniform(-1.3, 0.7)) * 1.6
    uv = (
        np.array([[0.02, 0.98], [0.98, 0.98], [0.98, 0.02], [0.02, 0.02]])
        + ([0, 0] if j % 3 else [1, 2])
    ) / 4
    m.put(
        [p - w - v, p + w - v, p + w + v, p - w + v],
        [unit(d + Y * 0.68)] * 4,
        lime,
        [0, 1, 2, 0, 2, 3],
        uv,
    )
m = mesh("Petals")
for j in range(10):
    a = j * 2.4
    w = np.array([cos(a), 0, sin(a)]) * 0.86
    p = np.cross(Y, w) * 0.82 + Y * rng.uniform(0.27, 0.62)
    v = Y * 0.87 + w * 0.24
    uv = (
        np.array([[0.02, 0.98], [0.98, 0.98], [0.98, 0.02], [0.02, 0.02]])
        + ([1, 1] if j % 3 else [2, 1])
    ) / 4
    m.put([p - w - v, p + w - v, p + w + v, p - w + v], [Y] * 4, white, [0, 1, 2, 0, 2, 3], uv)


def tree(p, s):
    axis = yaw(rng.uniform(0, tau))
    instance("Trunk", p, s, axis)
    for key in ["Crown", "Foliage"]:
        instance(key, p + Y * 6.6 * s, s, axis)


# Fountain island with a blue glass world and orbiting ribbons.
jewel = mesh("Opal")
bubbles = mesh("Bubbles")


def island(x, z, r):
    p = np.array([x, 1.7, z])
    shell.drum(p - Y * 9, r, 9, white, 48, r * 1.03)
    shell.drum(p - Y * 0.6, r * 1.035, 0.5, sky, 48)
    lawn.drum(p, r, 0.82, "87e126", 48)
    return p + Y * 0.82


def fountain(x, z, r):
    p = island(x, z, r)
    masses.append((x, z, r))
    shell.drum(p, r * 0.72, 1.2, white, 48)
    water.drum(p + Y * 1.2, r * 0.66, 0.14, aqua, 48)
    for i in range(32):
        a = i * tau / 32
        d = np.array([cos(a), 0, sin(a)])
        instance("Petals", p + d * r * 0.88, 1.46, yaw(a))
        if i % 2:
            continue
        t = np.linspace(0, 1, 14)[:, None]
        arc = p + d * r * (0.61 - 0.4 * t) + Y * (1.25 + r * t * (1 - t) * 1.6)
        tube(glow, arc, 0.155, "9afcff", 5, np.cross(Y, d))
    c = p + Y * r * 1.10
    shell.turn(
        p, [(0.42 * r, 1.1), (0.26 * r, 2), (0.07 * r, r * 0.43), (0.23 * r, r * 0.68)], white, 32
    )
    jewel.ball(c, 0.485 * r, "078af5", 48, 28)
    # Floating botanical ribbons and dewdrops.
    for j in [-1, 1]:
        a = roll(j * 0.57) @ yaw(j * 0.58)
        ring(shell, c, a @ X * r * 0.93, a @ Z * r * 0.61, 0.41, white)
        ring(glow, c, a @ X * r * 0.97, a @ Z * r * 0.65, 0.22, lime)
        jewel.ball(c + a @ X * r * 0.95, r * 0.126, lime, 16, 10)
    for lat in np.arange(-60, 61, 30):
        b = lat * pi / 180
        ring(
            glow,
            c + Y * sin(b) * 0.486 * r,
            X * cos(b) * 0.486 * r,
            Z * cos(b) * 0.486 * r,
            0.048,
            "8ce9ff",
        )
    for lon in range(6):
        ring(glow, c, yaw(lon * pi / 6) @ X * 0.486 * r, Y * 0.486 * r, 0.05, "8ce9ff")
    # Stylized raised green continents on the globe, centred on the Atlantic.
    for outline in [
        [(-164, 65), (-115, 74), (-56, 63), (-86, 36), (-80, 12), (-108, 24), (-125, 48)],
        [(-80, 9), (-63, 10), (-35, -8), (-54, -33), (-70, -55), (-76, -16)],
        [(-16, 14), (1, 36), (30, 31), (49, 7), (27, -35), (14, -25), (7, 1)],
        [
            (-8, 38),
            (11, 67),
            (40, 71),
            (125, 73),
            (172, 58),
            (112, 24),
            (102, 7),
            (88, 24),
            (76, 8),
            (58, 29),
            (35, 15),
            (26, 41),
        ],
        [(111, -23), (145, -11), (153, -32), (119, -36)],
    ]:

        def patch(pts):
            q = np.radians(pts)
            return (
                c
                + np.stack(
                    [
                        np.sin(q[..., 0]) * np.cos(q[..., 1]),
                        np.sin(q[..., 1]),
                        np.cos(q[..., 0]) * np.cos(q[..., 1]),
                    ],
                    -1,
                )
                @ yaw(-1.53).T
                * r
                * 0.494
            )

        a = np.array(outline)
        for v, w0 in zip(a, np.roll(a, -1, axis=0)):
            u, t = np.meshgrid(np.linspace(0, 1, 8), np.linspace(0, 1, 8))
            q = a.mean(0) * (1 - t[..., None]) + t[..., None] * (v + (w0 - v) * u[..., None])
            geo = patch(q)
            if np.dot(np.cross(geo[-1, -1] - geo[-1, 0], geo[-1, 0] - geo[0, 0]), geo[-1, 0] - c) < 0:
                geo = geo[:, ::-1]
            jewel.grid(geo, "98ec26", n=unit(geo - c))


fountain(39, 1, 19)
# The wind park hugs the outside of the banked turn.
# Measured strips keep the turf under the racing edge at each cross section.
inds = np.arange(138, 330)
base = course(inds, widths[inds, 1])
dist = np.linspace(0, 150, 29)
panel = base[:, None] + unit(right[inds] * [1, 0, 1])[:, None] * (dist[None, :, None] + 0.56)
fall = np.exp(-dist / 80)
panel[:, :, 1] = (
    base[:, 1, None]
    - 2.9
    + np.minimum(dist * 0.66, 9.0) * fall
    + 4 * np.sin(dist * 0.099) * np.sin(inds[:, None] * 0.08) * np.minimum(1, dist * 0.04)
    - 0.0024 * dist**2
)
panel[:, :, 1] -= 42 * (1 - np.minimum(1, np.minimum(inds - 138, 329 - inds) / 27))[:, None] ** 2
lawn.grid(
    panel,
    mix("358d18", "99de1c", 0.51 + 0.27 * np.sin(dist * 0.24) + 0.17 * np.sin(inds[:, None] * 0.163)),
)
garden_rng = random.Random(44)
for j in range(120):
    a = panel[garden_rng.randrange(19, 166), garden_rng.randrange(1, 6)]
    for k in range(3):
        q = a + np.array([garden_rng.uniform(-2, 2), 0, garden_rng.uniform(-1, 1)])
        if clear(q[0], q[2]) > 2.8:
            instance("Petals", q, 1.35, yaw(garden_rng.random() * tau))
for j in range(120):
    p = panel[rng.randrange(25, 165), rng.randrange(2, 15)]
    if clear(p[0], p[2]) > 6:
        tree(p, rng.uniform(0.44, 1.14))
# Instanced rotor in local XY, spun independently of camera frame rate.
m = mesh("Rotor")
m.ball([0, 0, 0], [1.08, 1.08, 1.63], white, 12, 8)
for j in range(3):
    m.frame(r=roll(j * tau / 3))
    for lo, hi, c in [(0, 13.8, white), (13.8, 15.2, sky)]:
        t = np.linspace(lo, hi, 7)
        tube(
            m,
            np.stack([0.007 * t * t, t, t * 0], 1),
            np.interp(t, [0, 3, 15.2], [0.33, 0.81, 0.11]),
            c,
            7,
            Z,
        )
for j, i in enumerate([171, 200, 224, 246, 265, 281, 300]):
    p = panel[i - 138, 6 + j % 2 * 4]
    axis = yaw(-1.3 + (j - 3) * 0.36)
    shell.drum(p - Y * 3, 1.45, 39, white, 16, 0.68)
    head = p + Y * 35.5
    shell.ball(head, 1.62, white)
    instance("Rotor", head + axis @ Z * 2, 1, axis)


# Bright domed conservatory with sweeping structural ribs.
def biosphere(x, z, r):
    p = island(x, z, r)
    masses.append((x, z, r))
    for i in range(16):
        a = i * tau / 16
        if not i % 2:
            tree(p + np.array([cos(a), 0, sin(a)]) * r * 0.86, 0.78)
        else:
            instance("Petals", p + np.array([cos(a), 0, sin(a)]) * r * 0.87, 1.5)
    jewel.ball(p + Y * 4, [r * 0.71, r * 0.95, r * 0.71], "00cfe3", 40, 24)
    shell.drum(p, r * 0.76, 4.35, white, 48, r * 0.72)
    for i in range(16):
        t = np.linspace(0, pi / 2, 24)[:, None]
        d = yaw(i * tau / 16) @ X
        tube(
            shell,
            p + Y * 4 + (Y * 0.95 * np.sin(t) + d * 0.713 * np.cos(t)) * r,
            0.26,
            white,
            6,
            np.cross(d, Y),
        )
    for b in [0.05, 0.58, 1.1]:
        ring(
            shell,
            p + Y * (4 + r * 0.95 * sin(b)),
            X * r * 0.714 * cos(b),
            Z * r * 0.714 * cos(b),
            0.34,
            white,
        )


biosphere(-8, -158, 32)
biosphere(166, -88, 16)


# Sweeping white monorail viaducts, over the circuit and between the towers.
def viaduct(start, end, h, bow):
    p, q = np.array(start), np.array(end)
    t = np.linspace(0, 1, 49)[:, None]
    n = unit(np.cross(q - p, Y))
    line = p + (q - p) * t + n * bow * 4 * t * (1 - t) + Y * h
    tangent = unit(np.gradient(line, axis=0))
    left = np.cross(tangent, Y)
    for s in [-1, 1]:
        tube(shell, line + left * s * 1.52, 1.2, white)
        tube(glow, line + left * s * 2.7, 0.24, sky)
    shell.grid(np.stack([line + left * 1.8 + Y, line - left * 1.8 + Y], 1)[:, ::-1], silver)
    for a in line[::5]:
        if clear(a[0], a[2]) > 6:
            shell.drum(a - Y * (h + 6), 1.24, h + 5, white, 12, 0.97)
            shell.drum(a - Y * 4, 0.97, 3.8, white, 12, 2.4)
    for i in range(17, 30, 3):
        v = line[i] + Y * 2.95
        axis = np.array([left[i], Y, -tangent[i]]).T
        shell.frame(v, axis)
        jewel.frame(v, axis)
        shell.ball([0, 0, 0], [2.43, 2.04, 9.81], white, 18, 10)
        jewel.ball([0, 0.27, 0], [2.5, 1.22, 8.52], "006ccb", 16, 8)
        shell.frame()
        jewel.frame()


viaduct([-107, 0, -29], [197, 0, 51], 29, 64)
viaduct([-106, 0, -284], [148, 0, -165], 34, -53)


# Towers are sited by their footprint. Preserve space around the tunnel.
def reserve(x, z, r):
    return free(x, z, r) and (x < 110 or z > 0 or z < -193) and (x < 245 or z > 50 or z < -290)


for args in [
    (-40, 11, 15, 62, 2),
    (-48, 65, 21, 94, 0),
    (34, 95, 13, 75, 1),
    (82, 84, 17, 114, 4),
    (113, 51, 13, 53, 3),
    (-52, -53, 18, 85, 4),
    (96, -172, 14, 66, 2),
    (-101, -154, 15, 109, 0),
    (11, -267, 17, 79, 3),
    (79, -253, 18, 109, 4),
]:
    if reserve(*args[:3]):
        tower(*args)
for i in range(1000):
    x, z = rng.uniform(-202, 205), rng.uniform(-335, 142)
    r = rng.uniform(9, 22)
    if reserve(x, z, r * 1.22) and clear(x, z) > r + 12:
        tower(x, z, r, rng.uniform(37, 131), rng.randrange(5), clear(x, z) > 88)
    if len(masses) > 59:
        break
for j in range(114):
    a = j * tau / 114
    x, z = 78 + cos(a) * rng.uniform(310, 520), -80 + sin(a) * rng.uniform(300, 510)
    if free(x, z, 24):
        tower(x, z, rng.uniform(10, 21), rng.uniform(46, 156), rng.choice([0, 1, 3]), True)
# Waterfront parks and pearlescent streetlights.
lamp = mesh("PetalLight")
lamp.drum([0, -0.8, 0], 0.47, 1.5, ink, 8, 0.35)
tube(
    lamp,
    [[0, 0.5, 0], [0, 6.6, 0], [0.34, 7.6, 0], [1.1, 8.2, 0], [2.4, 8.68, 0]],
    [0.24, 0.19, 0.18, 0.15, 0.13],
    white,
    8,
    Z,
)
lamp.ball([2.35, 8.59, 0], [1.6, 0.38, 0.53], lime, 12, 6)
lamp.ball([2.35, 8.36, 0], [1.36, 0.25, 0.49], white, 12, 6)
for s in (-1, 1):
    for i in range(2, N, 6):
        if 137 < i < 449:
            continue
        pos = course(i, s * widths[i, int(s > 0)])
        side = unit(right[i] * [1, 0, 1]) * s
        block = pos + side * 5.8
        if clear(block[0], block[2]) < 2.8:
            continue
        if any(np.hypot(block[0] - x, block[2] - z) < r + 1 for x, z, r in masses):
            continue
        p = block.copy()
        p[1] = 0.9
        shell.drum(p - 8 * Y, 4.65, 8, white, 12)
        lawn.drum(p, 4.56, 0.54, "88dd11", 12)
        if i % 18 == 2:
            size = rng.uniform(0.77, 1.22)
            if i >= N - 6 or i < 12:
                # The grid has its own wider avenue.
                rng.uniform(0, tau)
            else:
                tree(p, size)
        else:
            instance("Petals", p - side * 1.66 + 0.6 * Y, 1.53)
            instance("Crown", p + side * 1.4, 0.52)
    for i in range(9, N, 16):
        if 337 < i < 451 or (s == 1 and i == 153) or i > N - 67 or i < 15 or (s == 1 and i == 25):
            continue
        pos = course(i, s * widths[i, int(s > 0)])
        axis = frame(i) @ yaw(pi if s == 1 else 0)
        instance("PetalLight", pos - axis @ X * 0.47, 0.88, axis)
state_before_grid = rng.getstate()
# Reuse the Sunberry additive lamp shader for the warm pools of light.
halo = mesh("GridHalo")


def flare(p, w, h):
    halo.face(
        [p - X * w - Y * h, p + X * w - Y * h, p + X * w + Y * h, p - X * w + Y * h],
        white,
        [[0, 0], [1, 0], [1, 1], [0, 1]],
    )


# The grid is an open, landscaped plaza with a continuous grassy verge.
# All transforms use the same local track frame as the racing surface.
for s in [-1, 1]:
    seq = np.arange(-68, 16) % N
    p = course(seq, s * widths[seq, int(s > 0)])
    side = s * right[seq]
    lawn.grid(np.stack([p + side * 0.78 + Y * 0.10, p + side * 9.6 - Y * 0.03], 1)[:, ::s], "66bf32")
    shell.grid(np.stack([p + side * 9.6 - Y * 0.03, p + side * 9.6 - Y * 9], 1)[:, ::s], white)
    for i in [-62, -52, -42, -32, -22, -12, -5]:
        q = course(i, s * (widths[i, int(s > 0)] + 6.92))
        if clear(q[0], q[2]) > 3.9:
            tree(q, 0.90 + 0.085 * sin(i * 0.36))
    tree(course(1, s * (widths[1, int(s > 0)] + 8.37)), 1.11)
    for i in range(-49, 17):
        if -1 <= i <= 4:
            continue
        pos = course(i, s * (widths[i, int(s > 0)] + 1.89), 0.18)
        instance("Blossom", pos, 1.1 + 0.2 * sin(i * 3.48), yaw(i * 0.94))

# Hydrangeas with small clusters of lavender and ivory florets.
flowers = mesh("Blossom")
for j in range(10):
    a = j * 2.4
    tip = np.array([cos(a), 0.33 + 0.18 * sin(j * 3), sin(a)])
    w = unit(np.cross(tip, Y)) * 0.32
    mid = tip * 0.57 + Y * 0.21
    flowers.face([[0, 0, 0], mid - w, tip, mid + w], "348317" if j % 2 else "54ac19")
for j, c in enumerate(["6b77fc", "b29bff", "fff5dd", "899eff"]):
    a = j * 2.4
    base = np.array([0.46 * cos(a), 0.54 + 0.12 * cos(j * 2.66), 0.46 * sin(a)])
    flowers.ball(base, 0.32, c, 8, 5)
    for v in range(15):
        y = v / 16.0
        n = np.array([cos(v * 2.4) * np.sqrt(1 - y * y), y, sin(v * 2.4) * np.sqrt(1 - y * y)])
        u = unit(np.cross(Y, n)) * 0.123
        w = np.cross(u, n)
        pt = base + n * 0.32
        flowers.face([pt + u, pt - w, pt - u, pt + w], mix(c, white, 0.08 + 0.45 * y))
# Warm white lamps on narrow polished stems.
for s in [-1, 1]:
    for i in [-60, -50, -40, -30, -20, -10, 5]:
        edge = course(i, s * widths[i, int(s > 0)])
        axis = frame(i) @ yaw(pi if s == 1 else 0)
        origin = edge - axis @ X * 1.12
        if i == 5:
            origin -= axis @ X * 3.21
        for m in [shell, glow]:
            m.frame(origin, axis)
        if i == 5:
            shell.drum([0, 0, 0], 0.139, 8.15, ink, 10)
            shell.ball([0, 7.99, 0], [1.41, 0.2, 1.08], silver, 24, 8)
            glow.ball([0, 7.86, 0], [1.32, 0.19, 1.03], "fff0bc", 24, 8)
            flare(origin + axis @ [0, 7.77, 0] + Z * 1.03, 2.38, 0.69)
            # Silk banner with a two-tone folded cyan hem.
            shell.box([1.13, 7.33, 0], [2.67, 0.09, 0.11], ink)
            for x1, x2 in [(0.23, 1.3), (1.3, 2.38)]:
                h1 = 3.12 + 0.32 * abs(x1 - 1.3)
                h2 = 3.12 + 0.32 * abs(x2 - 1.3)
                shell.face([[x1, h1, 0], [x2, h2, 0], [x2, 7.26, 0], [x1, 7.26, 0]], "064aca")
                for h, c in [(0, sky), (-0.39, aqua)]:
                    shell.face(
                        [
                            [x1, h1 + h, 0],
                            [x2, h2 + h, 0],
                            [x2, h2 + h - 0.39, 0],
                            [x1, h1 + h - 0.39, 0],
                        ],
                        c,
                    )
        else:
            tube(
                shell,
                [
                    [0, 0, 0],
                    [0, 4.6, 0],
                    [0.12, 5.45, 0],
                    [0.42, 6.12, 0],
                    [0.93, 6.61, 0],
                    [1.69, 6.84, 0],
                    [2.36, 6.84, 0],
                ],
                0.152,
                white,
                10,
                Z,
            )
            shell.ball([2.31, 6.8, 0], [1.12, 0.19, 0.76], ink, 20, 7)
            flare(origin + axis @ [2.31, 6.54, 0] + Z * 0.79, 1.81, 0.68)
            glow.ball([2.31, 6.64, 0], [1.04, 0.18, 0.71], "ffeab1", 20, 7)
        for m in [shell, glow]:
            m.frame()

rng.setstate(state_before_grid)
# Glazed aquarium tunnel taking the place of the old dark underpass.
bay = mesh("Aquarium")
# Alternate clownfish and yellow tang schools on either side of the glass.
for key in ["Fin", "Tang"]:
    fish = mesh(key)
    tang = key == "Tang"
    body = "ffda00" if tang else "ff7810"
    fin = "074bba" if tang else orange
    fish.ball([0, 0, 0], [1.52, 1.04 if tang else 0.83, 0.44], body, 16, 10)
    if not tang:
        for x in [-0.73, 0.41]:
            f = np.sqrt(1 - (x / 1.52) ** 2)
            fish.ball([x, 0, 0], [0.25, f * 0.888, f * 0.495], white, 12, 8)
    for side in [-1, 1]:
        fish.ball([1.06, 0.17, 0.315 * side], 0.16, ink, 8, 5)
        fish.ball([1.12, 0.22, 0.441 * side], 0.051, white, 7, 5)
        fish.face(
            [[-0.05, 0.08, 0.45 * side], [-0.61, 0.14, 0.67 * side], [-0.46, -0.25, 0.53 * side]], fin
        )
    fish.face([[-1.21, 0, 0], [-2.31, 0.84, 0], [-2.22, 0, 0], [-2.31, -0.85, 0]], fin)
    fish.face([[-0.85, 0.57, 0], [-0.61, 1.28, 0], [0.38, 0.69, 0]], fin)
aa = np.linspace(0, pi, 35)


def hull(indices, rad):
    f = np.array(indices)[:, None]
    return (
        center[f]
        + right[f] * np.cos(aa)[None, :, None] * rad
        + up[f] * (np.sin(aa)[None, :, None] * rad * 0.84 - 1.6)
    )


# Interior normal towards the centre of the passage.
bay.grid(hull(np.arange(345, 448), 21.5), sky)
for i in range(345, 448, 6):
    arch = hull([i], 17.58)[0]
    for s in [-1, 1]:
        p = center[i] + right[i] * s * 17.53 - up[i] * 1.85
        shell.frame(p, frame(i))
        shell.drum([0, 0, 0], 0.82, 1.87, ink, 10, 0.63)
        shell.drum([0, 1.63, 0], 0.71, 0.19, aqua, 10)
        shell.frame()
    tube(shell, arch, 0.62 if i % 18 == 3 else 0.29, white, 8, frame(i) @ Z)
    tube(glow, hull([i], 17.16)[0], 0.16, "9cffff", 6, frame(i) @ Z)
    for j in range(4):
        t = rng.uniform(0.13, pi - 0.13)
        # Keep the shoals off the rays' sweep along the top of the glass.
        if 375 <= i <= 395 and abs(t - pi / 2) < 0.88:
            t = 0.32 + 0.1 * j if j % 2 else pi - 0.34 - 0.1 * j
        p = center[i] + right[i] * cos(t) * 19.8 + up[i] * (sin(t) * 16.7 - 1.6)
        direction = right[i] * sin(t) - up[i] * cos(t) * 0.84
        axis = np.array([frame(i) @ Z, unit(direction), unit(np.cross(frame(i) @ Z, direction))]).T
        if rng.random() < 0.39:
            instance("Fin", p, rng.uniform(0.48, 1.29), axis @ yaw(pi if j % 2 else 0))
        else:
            bubbles.ball(p, rng.uniform(0.19, 0.89), aqua, 12, 8)
for i, side in [(354, 1), (362, -1), (369, 1), (381, -1), (390, 1), (401, -1), (412, 1), (429, -1)]:
    for j in range(4):
        t = 0.30 + 0.115 * j
        p = (
            center[i + j * 2]
            + right[i + j * 2] * cos(t) * side * 19.7
            + up[i + j * 2] * (sin(t) * 16.5 - 1.6)
        )
        forward = frame(i + j * 2) @ Z
        v = unit(-right[i + j * 2] * side * sin(t) + up[i + j * 2] * cos(t))
        axis = np.array([forward, v, np.cross(forward, v)]).T
        instance("Tang" if i % 2 else "Fin", p, 1.23 - j * 0.17, axis @ yaw(2.85 * side))
for k in [2, 8, 14, 20, 26, 32]:
    tube(glow, hull(np.arange(345, 448), 17.68)[:, k], 0.19, white, 6, Y)
# Spotted eagle rays glide across the vault. Local X runs from wing tip to wing tip.
ray = mesh("Ray")
ray.ball([0, 0, 0], [1.39, 0.58, 2.1], "046ec3", 20, 10)
ray.ball([0, -0.16, 0.07], [1.35, 0.49, 2.05], "b3f6ff", 20, 10)
for s in [-1, 1]:
    a = np.linspace(0, 1, 16)[:, None]
    v = np.linspace(-1, 1, 9)[None, :]
    x = s * (0.47 + 4.38 * a) + v * 0
    z = 0.29 + a * 0.85 + v * (1.85 * (1 - a) ** 1.39 + 0.05)
    y = 0.12 * np.sin(v * pi) - 0.3 * a + 0.26 * np.sin(pi * a)
    wing = np.stack([x, y, z], -1)
    ray.grid(wing, mix("26bfe8", "024485", 0.35 + 0.65 * a + v * 0.45))
    for j in range(9):
        u = (j + 1) / 12
        ray.ball(
            [(u * 4.38 + 0.47) * s, -0.025 - u * 0.3 + 0.26 * sin(pi * u), 0.29 + u * 0.85],
            [0.097, 0.055, 0.098],
            white,
            6,
            4,
        )
    ray.ball([0.87 * s, -0.17, -1.34], [0.24, 0.21, 0.23], ink)
    ray.ball([0.89 * s, -0.31, -1.47], 0.09, aqua, 6, 4)
    tube(
        ray,
        [[s * 0.79, 0, -1.36], [s * 0.68, -0.08, -1.94], [s * 0.53, 0.23, -2.36]],
        [0.27, 0.23, 0.09],
        sky,
        7,
        X,
    )
    for j in range(4):
        tube(
            ray,
            [[s * 0.26, -0.64, -0.97 + 0.29 * j], [s * 0.85, -0.54, -0.84 + 0.29 * j]],
            0.041,
            "1485b0",
            5,
            Y,
        )
tube(
    ray,
    [[0, 0, 1.3], [0, -0.02, 2.42], [0.25, 0.27, 4.23], [0.48, 0.61, 6.21]],
    [0.22, 0.13, 0.08, 0.019],
    ink,
    8,
    Y,
)
for i, theta, size, angle in [
    (356, -0.58, 0.85, 0.85),
    (383, 0.06, 1.12, -1.05),
    (388, 0.68, 0.71, -1.11),
    (410, -0.4, 0.95, 0.83),
    (437, 0.14, 1.14, -1.12),
]:
    p = center[i] + right[i] * 19.5 * sin(theta) + up[i] * (16.4 * cos(theta) - 1.6)
    instance("Ray", p, size, frame(i) @ roll(-theta) @ yaw(angle))

# Flared glass gantry at the grid. Match the grid camera's viewing axis.
grid_origin = center[0] + np.array([0.22, 0, 1.43])
grid_frame = yaw(0.085)
gantry(grid_origin, grid_frame, mesh)
for i in range(-2, 3):
    flare(grid_origin + grid_frame @ [i * 1.59, 10.06, 2.17], 0.9, 0.9)

# Floating refractive-looking soap bubbles above the canals, kept off the road.
for x, z, r in masses[:34]:
    for j in range(4):
        a = rng.uniform(0, tau)
        p = np.array([x + (r + 6) * cos(a), rng.uniform(7, 39), z + (r + 6) * sin(a)])
        if clear(p[0], p[2]) > 3:
            bubbles.ball(p, rng.uniform(0.51, 2.92), aqua, 14, 9)
# Iridescent highlights on the sunny side of the plaza and over the park.
for x, y, z, r in [
    (-9, 24.5, -5, 1.16),
    (30, 29, 25, 2.14),
    (39, 25, 20, 1.24),
    (53, 15, 12, 2.35),
    (61, 27, 24, 1.9),
    (28, 15, 22, 0.86),
    (57, 21, 15, 0.74),
    (31, 26, 28, 0.8),
    (213, 37, -110, 2.6),
    (218, 39, -122, 1.42),
    (-21, 19, -68, 2.9),
    (26, 18, -54, 2.1),
    (26, 22, -58, 1.17),
]:
    bubbles.ball([x, y, z], r, aqua, 20, 13)
# Sky ferries. The envelope, hull, leaf badge and rudders move as one instance.
ferry = mesh("Ferry")
ferry.ball([0, 0, 0], [12, 4.76, 4.76], white, 36, 16)


def stripe(lo, hi, color):
    angle = np.linspace(0, tau, 28)
    lat = np.linspace(lo, hi, 8)[:, None]
    radial = np.cos(angle)[:, None] * Y + np.sin(angle)[:, None] * Z
    ferry.grid(12.04 * np.sin(lat)[:, :, None] * X + 4.81 * np.cos(lat)[:, :, None] * radial, color)


stripe(-1.28, -0.85, blue)
stripe(-0.8, -0.70, lime)
stripe(0.65, 0.72, sky)
for side in [-1, 1]:
    ferry.face([[-8, 2 * side, 0], [-10, 6 * side, 0], [-13, 6 * side, 0], [-11, 0, 0]], sky)
    ferry.face([[-8, 0, 2 * side], [-10, 0, 6 * side], [-13, 0, 6 * side], [-11, 0, 0]], lime)
    for k in [-1, 1]:
        ferry.frame([1 + 1.6 * k, 0.32, 4.61 * side], roll(-k * 0.95))
        ferry.ball([0, 0, 0], [0.96, 2.1, 0.35], green if k == 1 else sky, 12, 8)
    ferry.frame()
    tube(ferry, [[1, -2, 4.57 * side], [1, 0, 4.83 * side]], 0.22, green, 7, Z)
    ferry.ball([-6, -3.5, 2.9 * side], [2.45, 0.9, 0.9], blue)
    ferry.ball([-7.6, -3.5, 2.9 * side], [0.53, 0.81, 0.81], aqua)
ferry.ball([1, -4.43, 0], [5.3, 1.56, 2], white, 20, 10)
ferry.ball([1.62, -4.78, 0], [4.8, 1.08, 2.07], ink, 20, 10)
for x, y, z, size, angle in [
    (117, 58, -27, 1.27, -0.78),
    (230, 69, -195, 1.19, -0.55),
    (84, 82, -87, 1.08, -1.61),
    (-31, 46, -179, 1.15, 0.84),
]:
    instance("Ferry", [x, y, z], size, yaw(angle))

# Low luminous wayfinding on the outside of each bend. Face incoming drivers.
sign = mesh("Beacon")
sign.box([0, 2.76, 0], [5.7, 2.18, 0.34], silver)
sign.box([0, 2.76, 0.18], [5.42, 1.91, 0.16], "032e7b")
for x in [-1.6, 0, 1.6]:
    for k in [-1, 1]:
        sign.face(
            [
                [x - 0.67, 2.76 + 0.74 * k, 0.28],
                [x + 0.07, 2.76 + 0.74 * k, 0.28],
                [x + 0.69, 2.76, 0.28],
                [x - 0.05, 2.76, 0.28],
            ],
            lime,
        )
for side in [-1, 1]:
    sign.drum([1.95 * side, 0, 0], 0.115, 1.8, ink, 6)
    sign.ball([side * 2.7, 2.78, 0], [0.18, 1.08, 0.22], white, 8, 5)
for start, end, side in [
    (24, 62, 1),
    (96, 115, -1),
    (223, 311, 1),
    (411, 443, -1),
    (510, 648, 1),
    (713, 735, -1),
]:
    for i in range(start, end, 16):
        edge = course(i, widths[i, int(side > 0)] * side)
        # Reversing the panel also reverses its chevrons. Keep the front facing out.
        axis = frame(i) @ yaw(-side * 0.91) @ np.diag([-side, 1, 1])
        instance("Beacon", edge + right[i] * side * 1.35, 0.86, axis)

# Banners share the same sprout crest as the arch and airships.
pennant = mesh("Pennant")
pennant.drum([0, 0, 0], 0.12, 8.85, ink, 8)
pennant.ball([0, 8.86, 0], 0.24, lime)
pennant.box([1, 8.54, 0], [2.27, 0.14, 0.15], white)
pennant.face([[0.26, 8.48, 0], [2, 8.48, 0], [2, 4.56, 0], [0.26, 5.24, 0]], blue)
pennant.face([[0.26, 4, 0], [2, 4, 0], [2, 4.39, 0], [0.26, 5.07, 0]], lime)
pennant.face([[0.26, 5.07, 0], [2, 4.39, 0], [2, 4.56, 0], [0.26, 5.24, 0]], aqua)
for s in [-1, 1]:
    pennant.frame([1.13 + 0.34 * s, 6.91, 0], roll(-s * 0.89))
    pennant.ball([0, 0, 0], [0.23, 0.51, 0.1], lime if s < 0 else white, 10, 6)
pennant.frame()
pennant.box([1.13, 6.33, 0], [0.105, 0.65, 0.1], white)
for s in [-1, 1]:
    for i in [19, 35, 59, 86, 109, 490, 522, 554, 597, 636, 666, 697]:
        edge = course(i, widths[i, int(s > 0)] * s)
        instance("Pennant", edge + right[i] * s * 2.24, 1, frame(i) @ yaw(0.46 if s < 0 else pi + 0.46))

# Daisy drifts on the green banks. One small cluster, repeated along the actual slope.
daisy = mesh("Bloom")
for x, z, h in [(0, 0, 1.14), (0.62, 0.44, 0.7), (-0.67, -0.45, 0.85)]:
    daisy.drum([x, -0.4, z], 0.05, h + 0.4, "339d17", 5)
    daisy.frame([x, h, z], yaw(x * 2) @ roll(0.46))
    daisy.ball([0, 0.09, 0], [0.23, 0.17, 0.23], "ffaf00", 8, 5)
    for j in range(8):
        a = j * tau / 8
        daisy.frame([x, h, z], yaw(x * 2) @ roll(0.46) @ yaw(a))
        daisy.face([[0.07, 0.04, 0], [0.4, 0.15, 0.165], [0.61, 0.12, 0], [0.4, 0.15, -0.165]], white)
    daisy.frame()
for j in range(150):
    a = panel[garden_rng.randrange(24, 166), garden_rng.randrange(1, 5)]
    if clear(a[0], a[2]) > 2.8:
        instance("Bloom", a, garden_rng.uniform(0.66, 1.4), yaw(garden_rng.random() * tau))
for row in places["Petals"]:
    if row[1] < 3:
        instance("Bloom", np.array(row[:3]) + [0.9, -0.08, 0.34], 0.81, yaw(row[0]))

# Populate the gap between the glass ribs and the aquarium shell.
reef = mesh("Reef")
for j in range(6):
    p = np.array([0.48 * sin(j), -0.14, 1.28 * cos(j * 2.42)])
    reef.ball(p, [0.94, 0.44 + (j % 3) * 0.21, 0.88], "0c638a" if j % 2 else "2278b2", 8, 5)
    color = ["ff4364", "ffad17", "ed4ec0", "ff6532", "8255ff", "ffb10c"][j]
    stem = p + Y * 0.35
    hh = 1.94 + 0.9 * sin(j * 4.4)
    tube(reef, [stem, stem + Y * hh * 0.42, stem + Y * hh + X * 0.21], [0.16, 0.14, 0.06], color, 6, Z)
    for s in [-1, 1]:
        b = stem + Y * hh * (0.25 + 0.13 * s)
        tip = b + Z * 0.46 * s + Y * 0.95
        tube(reef, [b, b + Z * 0.4 * s + Y * 0.36, tip], [0.14, 0.11, 0.06], color, 6, X)
for j in range(12):
    a = j * 2.4
    p = np.array([0.76 * cos(a), 0, 1.6 * sin(a)])
    h = 2.2 + 0.75 * sin(1.7 * a)
    w = Z * 0.26
    reef.grid(
        np.array(
            [
                [p - w * 0.3, p + w * 0.3],
                [p + Y * h * 0.58 - w, p + Y * h * 0.58 + w],
                [p + Y * h + Z * 0.51 - w * 0.04, p + Y * h + Z * 0.51 + w * 0.04],
            ]
        ),
        "069a92" if j % 2 else "23bc8d",
    )
for side in [-1, 1]:
    for i in range(347, 446, 3):
        p = center[i] + right[i] * side * 19.36 - up[i] * 1.33
        instance(
            "Reef", p, garden_rng.uniform(0.76, 1.34), frame(i) @ yaw(garden_rng.uniform(-0.24, 0.24))
        )
        if i % 4 == 0:
            for j in range(9):
                a = 0.12 + 0.055 * j
                bubbles.ball(
                    center[i]
                    + right[i] * side * 19.5 * cos(a)
                    + up[i] * (16.4 * sin(a) - 1.4)
                    + frame(i) @ Z * sin(j) * 0.42,
                    garden_rng.uniform(0.094, 0.29),
                    aqua,
                    8,
                    6,
                )

write_glb(out / "tracks/city.glb", models)
(out / "road/skyline.json").write_text(
    json.dumps(dict(places, plaza=plaza), separators=(",", ":"), allow_nan=False)
)
