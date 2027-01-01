"""Rebuild Purrloom Heights with python3 purr.py (NumPy, SciPy, Pillow, embreex 4.4.0.post1)."""

from pathlib import Path
import json
import numpy as np
from scipy.interpolate import CubicSpline
from garden_mesh import Mesh, write_glb, X, Y, Z, yaw, unit, rgb, mix, sin, cos, pi, tau

out = Path(__file__).resolve().parents[1] / "GodotRacers"
knots = np.array(
    [
        [0, 0, 0],
        [0, 2, -70],
        [28, 9, -146],
        [110, 15, -174],
        [172, 14, -127],
        [244, 12, -133],
        [315, 12, -193],
        [392, 12, -220],
        [457, 22, -188],
        [471, 35, -109],
        [420, 45, -62],
        [357, 47, -53],
        [336, 43, -10],
        [385, 36, 32],
        [434, 24, 80],
        [404, 15, 151],
        [314, 10, 174],
        [244, 17, 143],
        [184, 26, 177],
        [116, 31, 223],
        [36, 25, 200],
        [-21, 12, 126],
        [0, 1, 55],
        [0, 0, 0],
    ]
)


def arc(v):
    return np.r_[0, np.cumsum(np.linalg.norm(np.diff(v, axis=0), axis=1))]


d = arc(knots)
curve = CubicSpline(d, knots, bc_type="periodic")(np.linspace(0, d[-1], 7000))
s = arc(curve)
N = 1280
p = CubicSpline(s, curve, bc_type="periodic")(np.arange(N) * s[-1] / N) * (1600 / s[-1])
p[:, 1] *= 1.2
f = unit(np.roll(p, -1, 0) - np.roll(p, 1, 0))
r = unit(np.cross(f, Y))
up = unit(np.cross(r, f))
rot = np.stack([r, up, -f], 2)
w = 8.5 + 1.15 * np.cos(np.arange(N) * tau * 5 / N)


def road(i, x=0, h=0):
    return p[i] + r[i] * x + up[i] * h


def save():
    (out / "road/purr.json").write_text(
        json.dumps(
            dict(scale=1, path=np.column_stack([p, w, w, up]).round(6).tolist()), separators=(",", ":")
        )
    )


m = Mesh()
plush = Mesh()
deck = Mesh()
yarn = Mesh()
cloud = Mesh()
winding = Mesh()
ivory = "fff1cc"
gold = "ffa533"
ink = "342043"
teal = "008781"
pink = "ef154e"
palette = [pink, "ff8451", "ffe17b", "54dfca", "4180ce", "a565cb"]


def beam(obj, a, b, width, c):
    v = np.subtract(b, a)
    z = unit(v)
    x = unit(np.cross(Y if abs(z[1]) < 0.98 else X, z))
    obj.box(
        np.add(a, b) * 0.5, [width, width, np.linalg.norm(v)], c, np.stack([x, np.cross(z, x), z], 1)
    )


def band(obj, x1, x2, h1, h2, c):
    idx = np.arange(N + 1) % N
    obj.grid(
        np.stack([p + r * np.asarray(x).reshape(-1, 1) + up * h for x, h in [(x1, h1), (x2, h2)]], 1)[
            idx
        ],
        c,
        (
            np.stack(
                [
                    np.tile([-1.0, 1.0], (N + 1, 1)),
                    np.repeat(np.arange(N + 1)[:, None] * 1.25, 2, axis=1),
                ],
                2,
            )
            if obj == deck
            else None
        ),
    )


band(deck, -w, w, 0, 0, "432541")
for side in [-1, 1]:
    for j, col in enumerate(palette):
        band(m, side * (w - 1.6 + j * 0.25), side * (w - 1.35 + j * 0.25), 0.02, 0.02, col)
    band(m, w * side, w * side, 0.02, -2, ink)
    band(m, w * side, (w + 0.5) * side, 0.65, 0.65, gold)
    band(m, w * side, w * side, 0.01, 0.65, "b2495d")
    for i in range(0, N, 5):
        m.box(road(i, side * (w[i] - 1.9), 0.025), [0.14, 0.015, 4.7], ivory, rot[i])
        m.box(road(i, side * w[i], 0.44), [0.65, 1, 0.6], gold, rot[i])
wood = "914334"
rim = "f89036"


def rope(obj, points, d, c):
    v = unit(np.gradient(points, axis=0))
    axis = np.eye(3)[np.argmin(np.max(abs(v), axis=0))]
    u = unit(np.cross(v, axis))
    a = np.linspace(0, -tau, 7)[None, :, None]
    n = np.cos(a) * u[:, None, :] + np.sin(a) * np.cross(u, v)[:, None, :]
    obj.grid(np.asarray(points)[:, None, :] + n * d * 0.55, c, n=n)


def paw(obj, pos, s, c, vertical=Y):
    def dot(x, y, a):
        obj.ball(pos + X * s * x + vertical * s * y, [a * s] * 3, c, 10, 6)

    dot(0, -0.12, 0.32)
    for v in [-1, 0, 1]:
        dot(v * 0.34, 0.29 - 0.12 * v * v, 0.134)


def spool(x, y, z, h, s, col):
    m.turn(
        [x, y, z],
        [
            (0, 0),
            (s, 0),
            (s, 0.07 * h),
            (0.81 * s, h * 0.08),
            (0.81 * s, h * 0.92),
            (s, h * 0.93),
            (s, h),
            (0, h),
        ],
        wood,
        36,
    )
    m.drum([x, y + h + 0.03, z], s * 0.34, 0.13, wood, 32)
    m.drum([x, y + h + 0.17, z], s * 0.305, 0.12, gold, 32)
    m.drum([x, y + h + 0.30, z], s * 0.25, 0.11, ink, 32)
    for dy in [0, 0.063, 0.93, 0.991]:
        m.drum([x, y + dy * h, z], s * 1.012, h * 0.009, gold, 36)
    # Continuous UV around each bobbin, with diagonal layers of thread.
    a, v = np.meshgrid(np.linspace(0, 1, 49), np.linspace(0.08, 0.92, 25))
    points = np.stack([x + 0.83 * s * np.cos(-tau * a), y + h * v, z + 0.83 * s * np.sin(-tau * a)], 2)
    winding.grid(points, col, np.stack([a, v * h / s], 2))
    for j in range(3):
        a = np.linspace(0, 4 * pi, 84) * (-1 if j == 2 else 1) + 2 * j
        rope(
            m,
            np.stack(
                [
                    x + 0.835 * s * np.cos(a),
                    y + h * np.linspace(0.08, 0.92, len(a)),
                    z + 0.835 * s * np.sin(a),
                ],
                1,
            ),
            s * 0.036,
            gold,
        )


def cat(i, x, size, c, angle=0):
    m.frame(road(i, x), rot[i] @ yaw(angle))

    def ball(a, b, col):
        if col in (ink, "ed224e", "a42244", gold) or b[0] < 0.05:
            m.ball(np.array(a) * size, np.array(b) * size, col, 20, 12)
            return
        plush.frame(m.p, m.r)
        u, v = np.meshgrid(np.linspace(0, -tau, 49), np.linspace(-pi / 2, pi / 2, 33))
        n = np.stack([np.cos(u) * np.cos(v), np.sin(v), np.sin(u) * np.cos(v)], 2)
        pts = n * b + a
        occlusion = 0.67 + 0.33 * np.clip(n[:, :, 1] + 0.64, 0, 1)
        if b[0] == 1:
            for k in (-1, 1):
                occlusion *= 1.0 - 0.49 * np.exp(
                    -np.sum(((pts - [k * 0.392, 1.67, 0.975]) / [0.127, 0.18, 0.12]) ** 2, axis=2)
                )
        if a[1] < 0.3:
            occlusion *= 0.69 + 0.31 * np.clip(n[:, :, 1] + 0.38, 0, 1)
        plush.grid(pts * size, rgb(col) * occlusion[:, :, None], np.stack([u, v], 2) * b[0], unit(n / b))

    def line(points, d, col):
        rope(m, np.array(points) * size, d * size, col)

    ball([0, -0.14, 0], [1.45, 0.31, 1.22], teal)
    ball([0, -0.42, 0], [1.62, 0.31, 1.42], pink)
    ball([0, 0.53, 0], [0.77, 0.82, 0.68], c)
    ball([0, 1.05, 0], [0.83, 0.21, 0.76], pink)
    ball([0, 1.66, 0.19], [1, 0.85, 0.85], c)
    for k in (-1, 1):
        a = k * 0.66
        for off, col in [(0, c), (0.15, "ff8796")]:
            m.drum(
                np.array([a, 2, 0.22 + off]) * size,
                (0.402 - off) * size,
                (0.81 - off) * size,
                col,
                18,
                0.036 * size,
            )
        ball([k * 0.393, 1.67, 0.975], [0.09, 0.135, 0.062], ink)
        ball([k * 0.37, 1.72, 1.032], [0.025] * 3, ivory)
        ball([k * 0.16, 1.45, 1.02], [0.2, 0.14, 0.088], ivory)
        ball([k * 0.51, 0.28, 0.66], [0.35, 0.32, 0.38], ivory)
        paw(m, np.array([k * 0.51, 0.28, 1.01]) * size, 0.42 * size, "f68080")
        ball([k * 0.47, 0.75, 0.93], [0.25, 0.25, 0.32], c)
        if i == 98:
            for j in range(3):
                line([[k * 0.36, 1.45 - 0.05 * j, 1.045], [k * 0.8, 1.5 - 0.14 * j, 1.14]], 0.017, ivory)
                v = np.linspace(0.78, 1.59, 14)
                b = 0.27 - 0.206 * j
                line(
                    np.stack(
                        [
                            k * np.sin(v) * cos(b),
                            1.66 + 0.85 * np.sin(b + v * 0.025),
                            0.19 + 0.858 * np.cos(v) * cos(b),
                        ],
                        1,
                    ),
                    0.049,
                    "be5125",
                )
    if i == 98:
        for j in [-1, 0, 1]:
            v = np.linspace(0.56 + abs(j) * 0.15, 1.5, 16)
            line(
                np.stack([j * 0.204 * np.cos(v), 1.66 + 0.853 * np.sin(v), 0.19 + 0.846 * np.cos(v)], 1),
                0.079,
                "bd5020",
            )
    else:
        ball([0, 0.665, 0.915], [0.47] * 3, pink)
        for j in range(18):
            v = np.linspace(0, tau, 37)
            line(
                np.stack([0.475 * np.cos(v), 0.475 * np.sin(v), 0 * v], 1)
                @ yaw(j * 0.41).T
                @ np.array(
                    [[cos(j * 0.39), sin(j * 0.39), 0], [-sin(j * 0.39), cos(j * 0.39), 0], [0, 0, 1]]
                )
                + [0, 0.665, 0.915],
                0.016,
                "ffb1ab",
            )
        v = np.linspace(0, 1, 29)
        line(
            np.stack([0.15 * np.sin(v * 9), 0.48 - v * 1.14, 1.38 + 0.18 * np.sin(v * pi)], 1),
            0.044,
            pink,
        )
        ball([0, 1.32, 1.027], [0.09, 0.116, 0.039], "a42244")
    v = np.linspace(0, 1, 20)
    for j in range(6):
        line(
            np.stack(
                [
                    0.58 + 1.67 * v,
                    1 + j * 0.05 + 0.25 * v - 0.086 * np.sin(tau * v),
                    0.44 - 0.22 * np.sin(tau * v),
                ],
                1,
            ),
            0.06,
            pink if j else gold,
        )
    # Rounded stuffed ears, collar clasp, folded bow and tassels.
    for k in (-1, 1):
        for j in range(3):
            ball([0.145 * k + 0.045 * k * j, 1.435 + 0.021 * (j % 2), 1.108], [0.012] * 3, "853843")
        for j in range(2):
            ball([0.47 * k + 0.049 * j, 1.52, 0.94 - 0.03 * j], [0.06, 0.025, 0.02], "f49785")
        for angle in np.linspace(0.31, 2.77, 9):
            z = sin(angle) * 1.17
            x = cos(angle) * 1.41
            line([[x, -0.09, z], [x * 0.962, -0.036, z * 0.973]], 0.018, gold)
    ball([0.576, 1.03, 0.764], [0.14, 0.14, 0.074], gold)
    ball([0.576, 1.03, 0.815], [0.1, 0.1, 0.047], "992649")
    paw(m, np.array([0.576, 1.03, 0.872]) * size, 0.135 * size, gold)
    for k in [-1, 1]:
        a = np.linspace(0, tau, 22)
        line(
            np.stack(
                [
                    0.58 + 0.18 * (1 - np.cos(a)),
                    1.02 + k * 0.19 * (1 - np.cos(a)) * 0.5 + 0.105 * np.sin(a),
                    0.73 + 0.06 * np.cos(a),
                ],
                1,
            ),
            0.064,
            pink,
        )
    for j in range(8):
        line(
            [
                [2.24, 1.28 + j * 0.034, 0.36],
                [2.37, 1.21 + j * 0.038, 0.38],
                [2.46, 1.18 + j * 0.044, 0.4],
            ],
            0.023,
            gold,
        )
    for j in range(2):
        v = np.linspace(-0.9, 0.95, 28)
        line(
            np.stack([v, 1.04 + j * 0.14 - 0.08 * np.cos(v * 3), 0.78 * np.sqrt(1 - v * v)], 1),
            0.042,
            "d12457",
        )
    ball([0, 1.54, 1.12], [0.083, 0.062, 0.047], "ed224e")
    m.frame()


cat(98, -28, 13.55, "ff973d", 0.25)
cat(910, 27, 10.6, "fff0d9", -0.55)
spool(365, -22, -116, 100, 34, teal)
# Colours and outer faces of the display bobbins on each bend.
display = {
    70: ("c60444", 0.55),
    122: ("008c90", -0.71),
    174: ("ae2162", -0.67),
    330: ("d50948", -1.02),
    382: ("168d91", -0.7),
    434: ("ff9c36", -1.32),
    486: ("078e8b", 0.52),
    538: ("6624ae", 1.24),
    590: ("83249f", 1.83),
    902: ("8619a0", 1.69),
    954: ("d21343", 1.09),
    1006: ("ffcd82", 1.77),
    1214: ("7033ae", 2.76),
    1266: ("ce1240", -2.49),
}
for i in range(18, 1280, 52):
    a = 1 if i % 8 == 2 else -1
    x, y, z = road(i, 30 * a)
    if i == 1266:
        x -= 4
    spool(x, -28, z, y + 45, 10, display[i][0] if i in display else palette[(i // 52) % 6])


def crest(y, z, s):
    m.ball([0, y, z], [s, 0.76 * s, 0.24 * s], gold)
    for k in [-1, 1]:
        m.drum([k * s * 0.68, y + 0.34 * s, z], s * 0.34, s * 0.63, gold, 6, 0.04)
        m.ball(
            [k * s * 0.38, y + 0.06 * s, z + np.sign(z) * 0.23 * s], [0.064 * s, 0.1 * s, 0.035 * s], ink
        )
        beam(
            m,
            [0, y - 0.21 * s, z + np.sign(z) * 0.25 * s],
            [k * 0.17 * s, y - 0.11 * s, z + np.sign(z) * 0.25 * s],
            0.05 * s,
            ink,
        )


for i in [0, 322, 346]:
    m.frame(p[i], rot[i])
    height = 13 if i else 8
    side = 11 if i else 10.6
    face = 1 if i else -1
    for k in (-1, 1):
        x = side * k
        m.box([x, height * 0.5, 0], [2.42, height + 3, 2], wood)
        m.box([x, height * 0.5, face * 1.06], [1.7, height * 0.84, 0.18], "116377")
        for y in [0.3, 1.2, height - 1.6, height + 1.4]:
            m.box([x, y, 0], [2.78, 0.27, 2.65], gold)
        paw(m, [x, 2, face * 1.28], 0.9, gold)
        m.box([x, height, 0], [3, 2.91, 2.9], rim)
        paw(m, [x, height, face * 1.5], 1.3, ivory)
    m.box([0, height, 0], [side * 2 + 5, 2.78, 1.98], wood)
    m.box([0, height, face], [18, 2.45, 0.045], "124459")
    for h in [-1.31, 1.31]:
        m.box([0, height + h, 0], [side * 2 + 5, 0.19, 2.2], gold)
    crest(height + (2.2 if i != 346 else 0), face * 1.3, 1.66)
    if not i:
        m.box([0, 6.27, 0], [5.3, 0.99, 1], ink)
        for j in range(-2, 3):
            m.ball([j, 6.27, -0.55], [0.34] * 3, "58ff88")
m.frame()
yarn.ball([0, -10, 0], [2.25] * 3, pink, 24, 16)
yarn.drum([0, -10, 0], 0.115, 10, gold)
yarn.drum([0, -7.95, 0], 0.65, 0.45, gold, 16, 0.22)
for j in range(8):
    t = np.linspace(0, tau, 43)
    rope(
        yarn,
        np.stack([2.27 * np.cos(t), 2.27 * np.sin(t), 0 * t], 1) @ yaw(j * 0.51).T - Y * 10,
        0.074,
        "ff9a94",
    )
amber = Mesh()


def lantern(a, s):
    m.turn(
        a,
        [
            (0.42 * s, 0),
            (0.46 * s, 0.12 * s),
            (0.33 * s, 0.2 * s),
            (0.39 * s, 0.84 * s),
            (0.53 * s, 0.91 * s),
            (0.11 * s, 1.2 * s),
            (0, 1.39 * s),
        ],
        wood,
        6,
    )
    amber.drum(a + Y * 0.19 * s, 0.377 * s, 0.64 * s, "ffe29b", 6, 0.43 * s)
    for k in range(6):
        m.box(
            a + np.array([0.407 * cos(k * tau / 6), 0.5, 0.407 * sin(k * tau / 6)]) * s,
            np.array([0.065, 0.81, 0.065]) * s,
            gold,
        )


for i in range(0, N, 15):
    for side in (-1, 1):
        lantern(road(i, side * w[i], 0.92), 1.25)
for i in [0, 322, 346]:
    for side in (-1, 1):
        lantern(road(i, side * 11, 14.55 if i else 9.55), 2.6)
for i in range(12, N, 40):
    m.frame(road(i, 0, 0.035), rot[i])
    for x, z, radius in [(0, 0.25, 0.62), (-0.65, -0.35, 0.24), (0.65, -0.35, 0.24), (0, -0.62, 0.24)]:
        m.drum([x, 0, z], radius, 0.015, gold, 12)
    m.frame()


def blimp(pos, ang, s):
    m.frame(pos, yaw(ang))
    for j in range(8):
        t = np.linspace(-pi / 2, pi / 2, 20)
        a = j * pi / 4
        rope(
            m,
            np.stack([np.sin(t), 0.404 * np.cos(t) * cos(a), 0.404 * np.cos(t) * sin(a)], 1) * s,
            0.015 * s,
            gold,
        )
    for k in [-1, 1]:
        for j in range(-2, 3):
            m.box(
                np.array([0.14 * j, -0.629, k * 0.14]) * s, np.array([0.098, 0.097, 0.012]) * s, "ffd175"
            )
        m.drum(np.array([-0.62, 0.26, k * 0.11]) * s, 0.14 * s, 0.226 * s, teal, 7, 0.01 * s)
        m.box(np.array([0, -0.753, k * 0.13]) * s, np.array([0.85, 0.033, 0.055]) * s, gold)
    m.ball(X * s, [s * 0.071] * 3, gold)
    m.ball([0, 0, 0], [s, 0.4 * s, 0.4 * s], teal, 22, 10)
    for j in [-0.68, -0.34, 0, 0.34, 0.68]:
        t = np.linspace(0, tau, 28)
        rope(
            m,
            np.stack(
                [
                    0 * t + j,
                    0.41 * np.cos(t) * np.sqrt(1 - j * j),
                    0.41 * np.sin(t) * np.sqrt(1 - j * j),
                ],
                1,
            )
            * s,
            0.032 * s,
            gold,
        )
    m.box([0, -0.64 * s, 0], np.array([0.78, 0.21, 0.27]) * s, wood)
    for k in (-1, 1):
        beam(m, [k * 0.32 * s, -0.62 * s, 0], [k * 0.45 * s, -0.31 * s, 0], 0.035 * s, gold)
        m.ball([0, 0, 0.395 * s * k], [0.29 * s, 0.26 * s, 0.043 * s], pink)
        paw(m, [0, 0, 0.44 * s * k], s * 0.34, gold)
        m.box([-0.95 * s, k * 0.14 * s, 0], np.array([0.36, 0.073, 0.38]) * s, pink)
    m.frame()


for args in [
    ([59, 78, -193], -0.3, 18),
    ([365, 76, -170], -1, 15),
    ([290, 75, -46], 1.3, 17),
    ([111, 63, 167], 1.3, 18),
    ([-38, 44, 113], 0.4, 11),
    ([86, 46, 152], 0.1, 14),
    ([510, 69, 161], -0.6, 14),
]:
    blimp(*args)


def mill(pos):
    m.frame(pos)
    m.turn([0, 0, 0], [(0, -21), (14, -6), (25, -3), (26, 0), (0, 0)], wood, 24)
    m.drum([0, -2, 0], 26, 1, gold, 24)
    for y0 in [0.46, 2.1]:
        t = np.linspace(0, tau, 27)
        rope(m, np.stack([24 * np.cos(t), 0 * t + y0, 24 * np.sin(t)], 1), 0.29, gold)
    for a in np.linspace(0, tau, 26, endpoint=False):
        m.drum([24 * cos(a), 0, 24 * sin(a)], 0.31, 2.6, wood, 5)
    for a in [0.55, 2.56, 4.52]:
        x, z = 19 * cos(a), 19 * sin(a)
        m.drum([x, 0, z], 0.66, 6, wood, 6)
        for k in range(5):
            m.ball(
                [x + 2.42 * cos(k * 2), 6 + 0.51 * k, z + 2.42 * sin(k * 2)],
                [3.32, 3.8, 3.32],
                ["f35a8c", "ffb1ad", "f39386"][k % 3],
                8,
                5,
            )
    for x, z, h, r0 in [
        (0, 0, 17, 10),
        (14, 2, 10, 5),
        (-13, 6, 9, 5),
        (9, -14, 22, 4),
        (-10, -12, 24, 4),
    ]:
        m.drum([x, 0, z], r0, h, "aa4953")
        for j in range(9):
            a = tau * j / 9
            m.box(
                [x + r0 * sin(a), h * 0.63, z + r0 * cos(a)],
                [0.39 * r0, h * 0.44, 0.47],
                "ffde81",
                yaw(a),
            )
        m.turn(
            [x, h, z], [(1.23 * r0, 0), (1.2 * r0, 0.8), (0.58 * r0, 0.97 * r0), (0, 1.3 * r0)], teal, 12
        )
        m.drum([x, h, z], r0 * 1.24, 0.61, gold)
        m.drum([x, h + r0, z], 0.4, 6, gold)
        m.box([x + 2.5, h + r0 + 4, z], [5, 2, 0.24], pink)
    for j in range(6):
        v = np.linspace(0, 1, 16)
        rope(
            m,
            np.stack([j * 2 - 5 + v * v * 6, 1 - v * 37, 23 + v**0.5 * 6 + v * v * 6], 1),
            2.16,
            palette[j],
        )
    m.frame()


for pos in [
    [114, 45, -275],
    [-128, 40, -289],
    [-100, 41, -194],
    [334, 39, -366],
    [475, 66, -300],
    [238, 17, -35],
    [319, 39, -254],
    [176, 32, 34],
    [81, 19, 66],
    [-88, 17, 187],
    [120, 44, 282],
    [476, 36, 23],
    [-41, 35, 279],
    [530, 55, -196],
]:
    mill(pos)
rng = np.random.default_rng(128)
# Cluster smaller cloud puffs around the high horizon and beneath the climb.
for j in range(94):
    a = j * 2.4
    center = np.array([215 + 349 * cos(a), rng.uniform(-43, 12), 303 * sin(a)])
    for k in range(4):
        cloud.ball(center + rng.normal(0, [12, 5, 12]), rng.uniform(11, 26, 3), "ffbfd3", 11, 6)
for j in range(72):
    a = tau * j / 72
    center = np.array([215 + 530 * cos(a), rng.uniform(-20, 42), 445 * sin(a)])
    for k in range(5):
        cloud.ball(center + rng.normal(0, [25, 16, 24]), rng.uniform(21, 54, 3), "f6b6d2", 12, 7)


def pennants(a, b, drop, n):
    v = np.linspace(0, 1, n + 1)
    pts = np.array(a) + (np.subtract(b, a)) * v[:, None] - np.sin(pi * v[:, None]) * drop * Y
    rope(m, pts, 0.09, gold)
    for j, (aa, bb) in enumerate(zip(pts, pts[1:])):
        m.face(
            [
                aa * 0.9 + bb * 0.1,
                bb * 0.9 + aa * 0.1,
                (aa + bb) * 0.5 - Y * np.linalg.norm(bb - aa) * 0.96,
            ],
            palette[j % 6],
        )


for k in [-1, 1]:
    m.frame(p[0], rot[0])
    beam(m, [k * 10, 8, 0], [k * 9, 12, 0], 0.17, gold)
    for i in range(6):
        for j in range(3):

            def corner(a, b):
                return [
                    k * (9.26 - a * 0.48 - b * 0.1),
                    11.7 - b * 0.44 - 0.29 * sin(a * 0.75),
                    sin(0.8 * a) * 0.28,
                ]

            m.face(
                [corner(i, j), corner(i + 1, j), corner(i + 1, j + 1), corner(i, j + 1)],
                ink if (i + j) % 2 else ivory,
            )
    pennants([k * 10, 9, 0], [k * 32, 15, -18], 2, 10)
    for i in [322, 346]:
        m.frame(p[i], rot[i])
        pennants([k * 10, 11.65, 0], [0, 11.65, 0], 0.8, 6)
        pennants([k * 11, 14, 0], [k * 36, 20, -8], 4, 12)
    for index in [1268, 1254]:
        m.frame(road(index, 16 * k), rot[index])
        for x in [-3.6, 3.6]:
            for z in [-8, 8]:
                m.box([x, 1, z], [0.36, 9, 0.36], wood)
        m.box([0, -1.7, 0], [9, 3, 17], wood)
        for j in range(10):
            m.box([0, 5, j * 1.7 - 7.65], [10, 0.36, 1.71], ivory if j % 2 else pink)
        for row in range(2):
            m.box([k * (row * 2.7 - 1.6), 0.5 + row * 0.89, 0], [2.7, 1 + row * 1.78, 17], teal)
            for j in range(7):
                a = np.array([k * (row * 2.7 - 1.6), 1.58 + row * 0.9, 2.34 * j - 7])
                c = [ivory, "eb8845", "926ab2", "fda299"][(j + row) % 4]
                m.ball(a, [0.77, 0.76, 0.9], c, 10, 7)
                for side in (-1, 1):
                    m.drum(a + [0, 0.41, side * 0.56], 0.3, 0.68, c, 6, 0)
                    m.ball(a + [-k * 0.71, 0.17, side * 0.32], [0.07, 0.124, 0.084], ink, 6, 4)
                m.ball(a + [-k * 0.78, 0, 0], [0.09] * 3, pink, 6, 4)
    m.frame()
for i in range(420, 636, 18):
    for k in [-1, 1]:
        loc = road(i, w[i] * k, -7)
        beam(m, loc, loc + Y * 6, 0.21, wood)
        lantern(loc, 4.2)
        if i < 630:
            pennants(road(i, w[i] * k, -1.6), road(i + 18, w[i + 18] * k, -1.6), 2.6, 5)
for i in [124, 180, 422, 736, 965, 1035, 1110]:
    for k in [-1, 1]:
        a = road(i, k * (w[i] + 1.6), 9)
        beam(m, a, a - Y * 11, 0.4, wood)
        pennants(a, road(i + 21, k * 24, 16), 2, 11)
for k in [-1, 1]:
    m.frame(p[0], rot[0])
    for j in range(2):
        t = np.linspace(0, 1, 18)
        rope(
            m,
            np.stack([k * (2.5 + t * 6.66), 6.95 - 1.0 * np.sin(t * pi) + 0.14 * j, 0.08 * t - 1.12], 1),
            0.23,
            pink,
        )
    m.frame()
# Gilded cat crest at the crown of the spiral, with a knitted canopy.
lantern(np.array([365, 78, -116]), 8.6)
for az in np.linspace(0, tau, 10, endpoint=False):
    m.frame(np.array([365, 74, -116]) + yaw(az) @ Z * 34, yaw(az))
    paw(m, [0, 0, 0.4], 4, gold)
    m.frame()
for i in [98, 910]:
    size = 13.55 if i == 98 else 10.6
    m.frame(road(i, -28 if i == 98 else 27), rot[i] @ yaw(0.25 if i == 98 else -0.55))
    for y0, radius in [(-0.14, 1.45), (-0.42, 1.62)]:
        v = np.linspace(0, tau, 70)
        rope(
            m,
            np.stack([radius * np.cos(v), 0 * v + y0, (radius - 0.2) * np.sin(v)], 1) * size,
            0.38,
            gold,
        )
    for j in range(6):
        v = np.linspace(0, tau, 60)
        rope(
            m,
            np.stack([0.84 * np.cos(v), 1.01 + 0.037 * j + 0.035 * np.cos(v * 3), 0.79 * np.sin(v)], 1)
            * size,
            0.64,
            "fb4475" if j else gold,
        )
    m.frame()
# Spun threads arc between workshops, high above the racing line.
for start, end in [
    ([-100, 76, -194], [114, 86, -275]),
    ([114, 86, -275], [334, 74, -366]),
    ([475, 102, -300], [238, 99, -35]),
    ([176, 98, 34], [34, 77, 94]),
    ([-88, 68, 187], [120, 93, 282]),
]:
    v = np.linspace(0, 1, 80)
    for j in range(5):
        pts = np.array(start) + np.subtract(end, start) * v[:, None]
        pts[:, 1] += 10 * np.sin(v * tau * 1.35 + j * 0.18) + j * 0.76
        rope(m, pts, 0.63, palette[j])
# Paired woven drapes around the two loom housings.
for i in [322, 346, 0]:
    m.frame(p[i], rot[i])
    for k in [-1, 1]:
        z = 1.23 if i else -1.23
        x = (11 if i else 10.6) * k
        y0 = 6.9 if i else 4.07
        for j in [-1, 1]:
            beam(m, [x + j * 1.14, y0 + 0.69, z], [x - j * 1.14, y0 - 0.69, z], 0.41, pink)
        m.ball([x, y0, z * 1.14], [0.57, 0.57, 0.22], gold)
        paw(m, [x, y0, z * 1.35], 0.65, wood)
    m.frame()
# A continuous gold cord picking out the lower rim of the elevated track.
for side in [-1, 1]:
    band(m, w * side, (w + 0.15) * side, -1.7, -1.84, gold)
rng = np.random.default_rng(42)
for i in range(200):
    x, z = rng.uniform(-390, 390, 2) + [205, 0]
    cloud.ball([x, -56, z], [54, 41, 50], "ffdeec", 12, 8)
    for j in [-1, 1]:
        cloud.ball([x + j * 13, -27, z + 14 * j], [20, 19, 21], "ffc4d8", 9, 6)


# Gem-set brass bezels and double seams on the gates.
def oval(x, y, z, rx, ry, d, col):
    t = np.linspace(0, tau, 33)
    rope(m, np.stack([x + rx * np.cos(t), y + ry * np.sin(t), 0 * t + z], 1), d, col)


for i in [0, 322, 346]:
    m.frame(p[i], rot[i])
    h = 13 if i else 8
    face = 1 if i else -1
    for k in (-1, 1):
        x = k * (11 if i else 10.6)
        for side in (-1, 1):
            m.box([x + 0.83 * side, h / 2, 1.17 * face], [0.094, h - 2.7, 0.1], gold)
            for y in np.arange(1.7, h - 1.6, 0.39):
                m.box([x + 0.69 * side, y, 1.167 * face], [0.044, 0.26, 0.04], ivory)
            for dy in [-1, 1]:
                m.ball([x + 1.22 * side, h + dy * 1.14, 1.47 * face], [0.126] * 3, ivory, 8, 4)
        m.ball([x, h, 1.451 * face], [1.16, 1.15, 0.082], wood, 24, 9)
        oval(x, h, face * 1.52, 1.16, 1.15, 0.12, gold)
        for step in range(3):
            m.box(
                [x, 0.32 + step * 0.35, 0],
                [2.98 - step * 0.16, 0.33, 2.82 - step * 0.17],
                wood if step == 1 else gold,
            )
        for level in [k]:
            m.box([0, h + level * 1.183, face * 1.05], [18.6, 0.092, 0.084], gold)
        m.drum([k * 5, h + 1.38, 0], 0.46, 1.14, teal)
        for y in [1.47, 2.56]:
            m.drum([k * 5, h + y, 0], 0.61, 0.12, gold)
        for j in range(3):
            t = np.linspace(0, 1, 39)
            rope(
                m,
                np.stack(
                    [
                        k * (1 + 7.82 * t),
                        h + 1.5 + 1.28 * (1 - t) ** 2 + 0.13 * np.sin(23 * t + tau * j / 3),
                        0.25 * np.cos(23 * t + tau * j / 3),
                    ],
                    1,
                ),
                0.31,
                [pink, teal, gold][j],
            )
    if not i:
        for j in range(-2, 3):
            oval(j, 6.27, -0.67, 0.404, 0.404, 0.095, gold)
    m.frame()
# Fringed swallowtail pennants fastened through the wooden spool rims.
for i in range(18, N, 52):
    k = 1 if i % 8 == 2 else -1
    target = road(i, 30 * k)
    towards = unit(-k * r[i] + 0.87 * unit(f[i] * -1))
    if i == 1266:
        target -= X * 4
    if i in display:
        towards = yaw(display[i][1]) @ Z
    m.frame(target + Y * 17 + towards * 9.15, np.stack([np.cross(Y, towards), Y, towards], 1))
    for scale, depth, col in [(1, 0, gold), (0.925, 0.08, teal if k < 0 else "b51a4b")]:
        w0 = scale * 2.7
        m.face(
            [[-w0, -11 * scale, depth], [w0, -11 * scale, depth], [w0, -0.8, depth], [-w0, -0.8, depth]],
            col,
        )
        m.face([[-w0, -11 * scale, depth], [0, -13 * scale, depth], [w0, -11 * scale, depth]], col)
    paw(m, [0, -6.8, 0.22], 2.96, gold)
    for k0 in [-1, 1]:
        m.ball([k0 * 2, -1.7, 1], [0.24] * 3, gold, 8, 4)
        beam(m, [k0 * 2, -2.36, 1.05], [k0 * 2, -10.65, 0.21], 0.101, gold)
    for side in (-1, 1):
        for j in range(5):
            beam(
                m,
                [side * (1.0 + j * 0.22), -9 + j * 0.56, 0.21],
                [side * (1.55 + j * 0.16), -8.8 + j * 0.56, 0.21],
                0.19,
                gold,
            )
    m.drum([0, -15.88, 0], 0.49, 2.9, gold, 8, 0.12)
    m.frame()


# Embroidered flourishes. Sample each stitch on the curved surface.
for i in [8, 68, 310, 475, 545, 885, 1005, 1155]:
    for k in (-1, 1):
        for j in [0, 1]:
            t = np.linspace(0, 1, 25)
            x = k * (0.58 + 2.95 * t + 0.37 * np.sin(t * 3 * pi))
            z = 0.13 + 0.63 * np.sin(t * 2 * pi) + j * 0.16
            pts = np.stack([road(i, a, 0.063) + f[i] * b for a, b in zip(x, z)])
            rope(m, pts, 0.065, gold if not j else pink)
        for j in range(4):
            x = k * (1.12 + j * 0.29)
            beam(
                m,
                road(i, x, 0.06) + f[i] * 0.32,
                road(i, x + k * 0.21, 0.06) + f[i] * 0.68,
                0.115,
                ivory,
            )
    m.frame(road(i, 0, 0.041), rot[i])
    for dx, dz, radius in [
        (0, 0.18, 0.47),
        (-0.54, -0.27, 0.214),
        (0.54, -0.27, 0.214),
        (0, -0.55, 0.208),
    ]:
        m.drum([dx, 0, dz], radius, 0.015, gold, 16)
    m.frame()


# Lattice on the larger lanterns and feet on the posts.
def cage(a, s):
    for j in range(6):

        def at(q, h):
            return a + s * np.array([0.425 * cos(q * tau / 6), h, 0.425 * sin(q * tau / 6)])

        for k in [-1, 1]:
            beam(m, at(j, 0.20), at(j + k, 0.84), 0.038 * s, wood)
    m.drum(a + 0.82 * s * Y, 0.47 * s, 0.057 * s, gold, 12)
    m.drum(a + 0.132 * s * Y, 0.437 * s, 0.057 * s, gold, 12)


for i in [0, 322, 346]:
    for k in [-1, 1]:
        cage(road(i, k * 11, 14.55 if i else 9.55), 2.6)
for i in range(420, 636, 18):
    for k in [-1, 1]:
        cage(road(i, w[i] * k, -7), 4.2)
cage(np.array([365, 78, -116]), 8.6)
for i in range(0, N, 15):
    for k in [-1, 1]:
        m.box(road(i, w[i] * k, 0.43), [0.95, 0.96, 0.96], wood, rot[i])
        m.box(road(i, w[i] * k, 0.89), [1.01, 0.135, 1.01], gold, rot[i])
        if i < 130 or 265 < i < 370 or 810 < i < 970 or i > 1225:
            cage(road(i, w[i] * k, 0.92), 1.25)


# The cloud weavers are complete figures in world space. Their paws anchor
# the threads so the silhouettes stay connected during the moving tour.
def weaver(pos, angle, s, side, c):
    pivot = np.array(pos)
    basis = yaw(angle)
    m.frame(pivot, basis)

    def sphere(q, scale, col):
        m.ball(np.array(q) * s, np.array(scale) * s, col, 16, 10)

    sphere([0, -1.17, 0], [1.04, 1.1, 0.8], c)
    sphere([0, 0, 0], [1.0, 0.86, 0.85], c)
    for k in (-1, 1):
        m.drum(np.array([k * 0.626, 0.44, 0]) * s, 0.384 * s, 0.68 * s, c, 10, 0.041 * s)
        m.drum(np.array([k * 0.626, 0.52, 0.163]) * s, 0.22 * s, 0.45 * s, "ed8f93", 8, 0.012 * s)
        t = np.linspace(-1, 1, 9)
        rope(
            m,
            np.stack([k * 0.36 + 0.142 * t, 0.04 - 0.08 * t**2, 0.812 - 0.06 * k * t], 1) * s,
            s * 0.052,
            ink,
        )
        sphere([k * 0.122, -0.16, 0.837], [0.16, 0.124, 0.058], ivory)
    sphere([0, -0.077, 0.901], [0.086, 0.059, 0.044], "aa2842")
    sphere([0, -0.76, 0], [1.012, 0.219, 0.87], "be3264")
    sphere([0, -0.83, 0.81], [0.14, 0.14, 0.12], gold)
    tip = np.array([1.37 * side, -0.58, 0.44])
    rope(m, np.array([[0.57 * side, -1.27, 0], [0.97 * side, -0.96, 0.21], tip]) * s, 0.51 * s, c)
    sphere(tip, [0.32, 0.29, 0.298], c)
    for k in range(3):
        sphere(tip + [0.15 * (k - 1), 0.065, 0.205], [0.102, 0.139, 0.11], ivory)
    m.frame()
    for j in range(7):
        a = j * tau / 7
        cloud.ball(
            pivot + basis @ np.array([1.24 * cos(a), -1.82 + 0.21 * sin(a * 3), 0.87 * sin(a)]) * s,
            np.array([1.04, 0.78, 1]) * s,
            "ffe0db",
            12,
            7,
        )
    return pivot + basis @ tip * s


def sunset_yarns(a, b, drop):
    t = np.linspace(0, 1, 48)
    for j, col in enumerate(["ff9b32", "ffc16b", "ffdc83", "ff6277", "f988bb"]):
        sag = np.sin(pi * t) * (drop + j * 1.85 + 3 * np.cos(8 * t + j * 0.53))
        rope(amber, a + np.outer(t, b - a) - np.outer(sag, Y) + np.outer(t * 0 + j * 0.54, Z), 0.93, col)


sunset_yarns(
    weaver([-84, 108, -249], 0.69, 14, 1, "ffbe81"), weaver([15, 135, -280], -0.34, 11, -1, "fff1d2"), 16
)
sunset_yarns(
    weaver([299, 84, -305], -0.09, 17, 1, "ffb561"), weaver([369, 79, -190], -0.11, 12, -1, "dfa3d2"), 7
)
sunset_yarns(
    weaver([22, 59, 147], -2.65, 8, 1, "dab1eb"), weaver([-32, 58, 141], 2.65, 7, -1, "ffd09b"), 1
)
sunset_yarns(weaver([129, 66, 103], 1.53, 11, 1, "ffd69a"), np.array([176, 58, 34]), 7)


# Raised dye looms with a continuous waterfall of parallel warp threads.
def dyeworks(pos, angle, s):
    for obj in [m, amber]:
        obj.frame(pos, yaw(angle) * s)
    m.turn([0, 0, 0], [(0.3, -7), (8, -3), (12, -1), (12, 0)], wood, 24)
    m.drum([0, 0, 0], 12.2, 0.65, gold, 24)
    for side in (-1, 1):
        a = side * 7
        m.drum([a, 0, 0], 1.6, 10, teal, 12)
        for h in (1, 7, 9.5):
            m.drum([a, h, 0], 1.95, 0.7, gold, 12)
        m.drum([a, 10, 0], 2.65, 4, pink, 12, top=0.1)
        m.ball([a, 14, 0], [0.55] * 3, gold)
        beam(m, [a, 7, 0], [0, 13, 0], 0.48, gold)
    t = np.linspace(0, pi, 27)
    for radius, c in [(6.6, gold), (7.25, wood), (7.9, gold)]:
        rope(m, np.stack([radius * np.cos(t), 7 + radius * np.sin(t), t * 0], 1), 0.7, c)
    for t in np.linspace(0.22, pi - 0.22, 13):
        amber.ball([7.25 * cos(t), 7 + 7.25 * sin(t), 0.4], [0.27] * 3, "ffcb59", 8, 5)
    m.ball([0, 14, 0], [2.25, 2.25, 0.78], pink)
    oval(0, 14, 0.62, 2, 2, 0.4, gold)
    paw(m, [0, 14, 0.85], 2.8, ivory)
    beam(m, [-8, 7, 0], [8, 7, 0], 1.2, gold)
    path = np.array(
        [
            [0, 7, 0],
            [0, 7.7, 1],
            [0, 7, 2],
            [0, 4, 4],
            [0, 2, 8],
            [0, 1.3, 12],
            [0, 1, 13],
            [0, -1, 15],
            [0, -6, 16],
            [1, -15, 17],
            [3, -24, 18],
            [6, -36, 20],
        ]
    )
    for i, c in enumerate(
        [gold, "db1556", "ff642e", "ffac35", "ffdd70", "22cec6", "149bb5", "8245bb", "d61e70", gold]
    ):
        rope(m, path + X * (i - 4.5), 1.2, c)
    # Each ribbon disappears in its own puff of spun sugar.
    for j in range(7):
        a = j * tau / 7
        center = (
            np.array(pos)
            + yaw(angle) @ np.array([6 + 6 * cos(a), -36 + 1.5 * sin(3 * a), 20 + 3 * sin(a)]) * s
        )
        cloud.ball(center, np.array([6.7, 4.7, 5]) * s, "ffd4d5", 14, 8)
    for obj in [m, amber]:
        obj.frame()


dyeworks([85, 43, -219], -0.46, 1.22)
dyeworks([280, 32, -275], -0.35, 1.0)
dyeworks([420, 51, -188], 0.59, 1.05)
dyeworks([173, 53, 174], 1.28, 0.9)
dyeworks([61, 18, 99], -2.68, 0.64)


def skein(obj, q, s, base, thread):
    if obj is not yarn:
        obj.ball(q, [s] * 3, base, 18, 12)
    a = np.linspace(0, tau, 28)
    for i in range(12):
        u = i * 1.98
        t = a + i * 0.19
        axis = np.array([cos(u), sin(u), 0])
        normal = np.cross(axis, Z)
        ang = 0.58 + 0.27 * sin(i * 1.17)
        strand = np.outer(np.cos(t), axis) + np.outer(np.sin(t), Z * cos(ang) + normal * sin(ang))
        rope(obj, q + s * 1.006 * strand, s * 0.044, thread if i % 2 else base)


skein(yarn, [0, -10, 0], 2.25, pink, "ff7387")


def basket(at, basis, size):
    m.frame(at, basis * size)
    m.turn([0, 0, 0], [(0.01, 0), (0.84, 0), (1.04, 0.85), (0.91, 0.85), (0.72, 0.1)], wood, 20)
    t = np.linspace(0, tau, 29)
    for j in range(6):
        radius = 0.85 + 0.04 * j
        rope(
            m,
            np.stack(
                [radius * np.cos(t), 0.1 + 0.15 * j + 0.023 * np.cos(12 * t), radius * np.sin(t)], 1
            ),
            0.115,
            gold if j in [0, 5] else "c97037",
        )
    for j, (a, b) in enumerate([(teal, "72ece0"), (pink, "ff8f87"), ("ff9225", "ffdc70")]):
        skein(m, [(j - 1) * 0.52, 1.05 + 0.3 * (j == 1), 0.41 if j == 1 else 0], 0.46, a, b)
    for k in (-1, 1):
        tip = [k * 0.74, 2.1 - 0.14 * k, -0.23]
        beam(m, [0, 0.86, -0.24], tip, 0.069, ivory)
        m.ball(tip, [0.105] * 3, gold)
    m.frame()


for side in [-1, 1]:
    basket(road(0, side * 13), rot[0], 1.61)
basket([450, 5, -140], yaw(0.61), 8.5)
m.frame(road(98, -28), rot[98] @ yaw(0.25))
skein(m, [-11, 3.3, 8.5], 4.15, "e64756", "ffa06e")
skein(m, [-8, 2, 13], 3.08, "fb9022", "ffdf77")
m.frame()


# Scalloped brocade, silk tassels, and gilt loops on the two cat seats.
for i, offset, s, ang in [(98, -28, 13.55, 0.25), (910, 27, 10.6, -0.55)]:
    m.frame(road(i, offset), rot[i] @ yaw(ang))
    t = np.linspace(0, tau, 181)
    rope(
        m,
        np.stack([1.62 * np.cos(t), -0.42 + 0.067 * np.cos(t * 14), 1.42 * np.sin(t)], 1) * s,
        0.022 * s,
        gold,
    )
    for j in range(14):
        a = j * tau / 14
        q = np.array([1.62 * cos(a), -0.368, 1.42 * sin(a)]) * s
        m.ball(q, [0.052 * s] * 3, gold, 9, 6)
        m.drum(q - Y * 0.245 * s, 0.067 * s, 0.19 * s, "fc9539", 10, 0.023 * s)
        m.drum(q - Y * 0.11 * s, 0.041 * s, 0.036 * s, gold, 10)
    m.frame()
# Curling brass lamp brackets and embroidery on both loom and start portals.
for i in [0, 322, 346]:
    h, side, face = (13, 11, 1) if i else (8, 10.6, -1)
    for k in (-1, 1):
        m.frame(p[i], rot[i])
        q = k * side
        t = np.linspace(0, 1, 29)
        rope(
            m,
            np.stack([q + k * 2.7 * t, h - 0.4 - 1.6 * t * t + 0.48 * np.sin(t * pi), t * 0], 1),
            0.23,
            gold,
        )
        oval(q + k * 1.78, h - 1.31, 0, 0.62, 0.65, 0.14, gold)
        x = q + k * 2.7
        beam(m, [x, h - 2, 0], [x, h - 2.85, 0], 0.09, wood)
        oval(q, 1.72, 1.58 * face, 1.05, 1.05, 0.17, gold)
        m.ball([q, 1.72, 1.58 * face], [1, 1, 0.12], rim)
        paw(m, [q, 1.72, 1.76 * face], 1.3, gold)
        for j in range(2):
            rope(
                m,
                np.stack(
                    [
                        k * (1.1 + t * 7.9),
                        h + 1.29 + (0.98 - j * 0.33) * np.sin(pi * t),
                        face * (1.21 + t * 0),
                    ],
                    1,
                ),
                0.14,
                gold,
            )
        m.frame()
        a = road(i, x, h - 5.7)
        lantern(a, 2.1)
        cage(a, 2.1)


def bake_occlusion(*meshes):
    """Cosine-weighted vertex AO. Moving yarn and emissive glass are excluded."""
    from embreex.rtcore_scene import EmbreeScene
    from embreex.mesh_construction import TriangleMesh

    scene = EmbreeScene()
    geometry = []
    for obj in meshes:
        coords, normals, colors, indices, uvs = map(np.concatenate, zip(*obj.parts))
        geometry.append(TriangleMesh(scene, coords.astype("f"), indices.reshape(-1, 3).astype("i")))
        obj.parts = [(coords, normals, colors, indices, uvs)]
    for obj in meshes:
        if obj is deck:
            continue
        pos, normals, colors, indices, uvs = obj.parts[0]
        n = unit(normals).astype("f")
        origin = (pos + n * 0.038).astype("f")
        tang = unit(np.cross(n, np.where(abs(n[:, 1:2]) > 0.94, X, Y))).astype("f")
        bitang = np.cross(n, tang)
        block = np.zeros(len(n))
        samples = 24
        for j in range(samples):
            phi = j * 2.39996323
            r0 = ((j + 0.5) / samples) ** 0.5
            direction = n * (1.0 - r0 * r0) ** 0.5 + (tang * cos(phi) + bitang * sin(phi)) * r0
            dist = scene.run(origin, direction.astype("f"), query="DISTANCE")
            block += np.maximum(0.0, 1.0 - dist / 4.5) ** 2
        # One ring of smoothing keeps adjacent vertices in a fold consistent.
        a = indices.reshape(-1, 3)
        b = np.roll(a, 1, 1).ravel()
        neighbors = np.bincount(indices, weights=block[b], minlength=len(block))
        degree = np.maximum(1, np.bincount(indices, minlength=len(block)))
        shadow = (0.66 * block + 0.34 * neighbors / degree) / samples
        colors *= np.exp(-shadow[:, None] * [1.65, 2.1, 1.72])


bake_occlusion(m, plush, winding, deck)


# Pack tileable pile, twisted yarn and timber into one mipmapped data texture.
def textile_map():
    from PIL import Image
    from scipy.ndimage import gaussian_filter

    random = np.random.default_rng(108)
    y, x = np.indices((512, 512)) * tau / 512

    def noise(radius):
        a = gaussian_filter(random.normal(size=x.shape), radius, mode="wrap")
        return a / a.std()

    fiber = noise(0.55)
    drift = noise(12)
    u = 24 * x + 0.26 * drift
    v = 24 * y + 0.24 * noise(7)
    linen = (
        0.48
        + 0.23 * np.cos(u) * np.cos(v)
        + 0.10 * np.cos(2 * u)
        + 0.09 * np.cos(2 * v)
        + 0.075 * fiber
        + 0.055 * drift
    )
    strand = y * 14 + 0.21 * drift
    twist = (
        0.49
        + 0.24 * np.cos(strand)
        + 0.14 * np.cos(69 * x + strand * 3)
        + 0.07 * fiber
        + 0.055 * noise(2)
    )
    grain = (
        0.51
        + 0.145 * np.sin(y * 12 + np.sin(x * 2) + drift * 2)
        + 0.09 * np.sin(y * 73 + 3 * drift)
        + 0.05 * fiber
        + 0.09 * drift
    )
    Image.fromarray((255 * np.stack([linen, twist, grain], 2).clip(0, 1)).astype("uint8")).save(
        out / "tracks/purr_weave.png"
    )


textile_map()

save()
write_glb(
    out / "tracks/purr.glb",
    {
        "Mill": m,
        "Ribbon": deck,
        "Pendulum": yarn,
        "Mist": cloud,
        "Amber": amber,
        "Winding": winding,
        "Plush": plush,
    },
)
