"""Skyline Circuit's start gantry. Work in a local elevation, metres from the road."""

import numpy as np
from garden_mesh import X, Y, Z, pi, unit


def gantry(origin, frame, mesh):
    casing = mesh("Enamel")
    lens = mesh("Ice")
    leds = mesh("Diodes")
    for m in (casing, lens, leds):
        m.frame(origin, frame)
    pearl = "f4f8ff"
    navy = "092471"
    cobalt = "0b56d2"
    azure = "00a2fa"
    chrome = "9bbbe9"
    cyan = "60faff"
    black = "101932"

    def trim(m, a, b, color):
        for i in range(len(a) - 1):
            m.face([a[i], a[i + 1], b[i + 1], b[i]], color)

    def extrusion(m, outer, inner, depth, col, side, bevel=0.04, z=0):
        # Paired edges follow the bends without opening gaps at the mitres.
        a, b = [np.column_stack([p, np.full(len(p), z)]) for p in (outer, inner)]
        for edge in (a, b):
            trim(m, edge - Z * (depth - bevel), edge + Z * (depth - bevel), side)
        for k in (-1, 1):
            at = a + unit(b - a) * bevel + Z * k * depth
            bt = b + unit(a - b) * bevel + Z * k * depth
            trim(m, a + Z * k * (depth - bevel), at, col)
            trim(m, b + Z * k * (depth - bevel), bt, col)
            trim(m, at, bt, col)
        for i in (0, -1):
            m.face([a[i] - Z * depth, b[i] - Z * depth, b[i] + Z * depth, a[i] + Z * depth], side)

    def row(pts):
        return [(-x, h) for x, h in reversed(pts) if x > 0] + pts

    # The upper and lower rails step around the blue centrepiece.
    a = row([(2.56, 13.18), (3.36, 13.8), (13.2, 13.8), (16.97, 10.18), (18.33, 2.4)])
    b = row([(2.56, 10.43), (3.36, 10.43), (10.85, 10.21), (13.26, 8.13), (14.81, 2.4)])
    extrusion(casing, a, b, 1.2, cobalt, navy, 0.14)
    extrusion(
        casing,
        a,
        row([(2.45, 12.57), (3.2, 13.13), (12.97, 13.13), (16.65, 9.52), (17.96, 2.4)]),
        1.46,
        pearl,
        chrome,
        0.09,
    )
    extrusion(
        casing,
        row([(2.56, 10.98), (3.36, 10.98), (11.14, 10.85), (13.79, 8.57), (15.44, 2.4)]),
        [(x, y - 0.13) for x, y in b],
        1.46,
        pearl,
        chrome,
        0.09,
    )
    # Two complete courses of blue/white checks fitted to the sloping fascia.
    for k in (-1, 1):
        for j in range(2):
            for i in range(18):
                quad = []
                for u, v in [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]:
                    x = (u - 9) * (1.26 - 0.055 * v)
                    quad.append([x, 10.95 - 0.017 * abs(x) + v * 1.11, 1.212 * k])
                casing.face(quad, pearl if (i + j) % 2 else "0b49b3")

    for s in (-1, 1):

        def leg(pts):
            return [(x * s, y) for x, y in pts]

        # Faceted cyan lenses with a deep blue bevel and narrow white light guide.
        edge = leg([(10.89, 10.84), (12.36, 10.84), (15.95, 8.02), (17.89, 2.65)])
        inner = leg([(10.75, 10.63), (11.07, 10.61), (13.68, 8.35), (15.27, 2.65)])
        extrusion(casing, edge, inner, 1.52, azure, navy, 0.055)
        extrusion(
            lens,
            leg([(11.21, 10.62), (12.32, 10.62), (15.68, 7.92), (17.58, 2.69)]),
            leg([(11.1, 10.52), (11.49, 10.39), (13.76, 8.38), (15.49, 2.69)]),
            1.59,
            azure,
            azure,
            0.045,
        )
        extrusion(
            leds,
            edge,
            leg([(10.89, 10.72), (12.30, 10.72), (15.80, 7.95), (17.76, 2.65)]),
            1.60,
            cyan,
            azure,
            0.02,
        )
        extrusion(
            leds,
            leg([(13.16, 7.94), (14.65, 2.56)]),
            leg([(13.29, 7.94), (14.78, 2.56)]),
            0.37,
            cyan,
            azure,
            0.035,
        )

        # Chamfered foot with a luminous reveal, flared lower boot and ceramic lip.
        def foot(m, y1, y2, r1, r2, c):
            def octagon(y, r):
                d = r * 0.79
                return np.array(
                    [
                        [s * 16.76 + x, y, z]
                        for x, z in [
                            (r - 0.31, d),
                            (-r + 0.31, d),
                            (-r, d - 0.31),
                            (-r, -d + 0.31),
                            (-r + 0.31, -d),
                            (r - 0.31, -d),
                            (r, -d + 0.31),
                            (r, d - 0.31),
                            (r - 0.31, d),
                        ]
                    ]
                )

            bottom = octagon(y1, r1)
            top = octagon(y2, r2)
            trim(m, bottom, top, c)
            trim(m, top, octagon(y2, 0.38), c)

        foot(casing, -1, 0.59, 2.71, 2.68, pearl)
        foot(casing, 0.59, 0.7, 2.63, 2.54, pearl)
        foot(casing, 0.7, 2.65, 2.47, 2.14, cobalt)
        foot(leds, 1.94, 2.08, 2.30, 2.27, cyan)
        foot(casing, 2.55, 2.72, 2.2, 2.2, navy)
        foot(casing, 2.72, 3.15, 2.35, 2.29, pearl)
        foot(casing, 3.15, 3.24, 2.29, 2.21, pearl)

    extrusion(
        casing,
        row([(8.9, 14.61), (10.28, 13.51)]),
        row([(8.46, 13.61), (9.53, 13.24)]),
        0.82,
        "0069d0",
        cobalt,
    )
    extrusion(
        leds, row([(8.46, 14.13), (8.83, 13.91)]), row([(8.41, 13.96), (8.68, 13.78)]), 0.89, cyan, azure
    )
    extrusion(
        casing,
        row([(2.98, 16.58), (6.96, 13.32)]),
        row([(2.46, 12.84), (3.09, 13.23)]),
        1.05,
        pearl,
        chrome,
        0.09,
    )
    extrusion(
        casing,
        row([(2.86, 16.07), (6.10, 13.54)]),
        row([(2.36, 12.91), (3.18, 13.19)]),
        1.12,
        navy,
        cobalt,
    )
    extrusion(
        lens,
        row([(2.66, 15.86), (5.97, 13.44)]),
        row([(1.93, 13.04), (3.2, 13.26)]),
        1.24,
        "0399ff",
        azure,
        0.13,
    )
    extrusion(
        leds,
        row([(2.04, 13.38), (2.21, 13.43)]),
        row([(2.04, 13.28), (2.09, 13.31)]),
        1.49,
        cyan,
        azure,
        0.01,
    )

    # Recessed signal housing with rounded corners, sockets and convex lenses.
    def bezel(w, h, r, d, color):
        loop = []
        for i in range(4):
            q = np.array([1 if i in (0, 3) else -1, 1 if i < 2 else -1]) * [w - r, h - r]
            for t in np.linspace(i * pi / 2, (i + 1) * pi / 2, 7):
                x, y = q + r * np.array([np.cos(t), np.sin(t)])
                loop.append([x, y + 10.06, d])
        face = np.array(loop + [loop[0]])
        trim(casing, face, face - [0, 0, 2 * d], color)
        for k in (-1, 1):
            for p, q in zip(face, face[1:]):
                casing.face([[0, 10.06, k * d], p * [1, 1, k], q * [1, 1, k]], color)

    bezel(4.52, 1.11, 0.45, 1.52, black)
    bezel(4.45, 1.05, 0.42, 1.59, "517395")
    bezel(4.32, 0.93, 0.35, 1.65, "17213c")
    for i in range(-2, 3):
        for s in [-1, 1]:
            axis = np.array([X, Z * s, -Y * s]).T
            at = origin + frame @ [i * 1.59, 10.06, 1.64 * s]
            for m in [casing, leds]:
                m.frame(at, frame @ axis)
            casing.turn(
                [0, 0, 0],
                [(0.72, 0), (0.705, 0.15), (0.66, 0.22), (0.56, 0.22), (0.535, 0.08)],
                "060d29",
                32,
            )
            casing.turn(
                [0, 0, 0],
                [(0.64, 0.225), (0.59, 0.238), (0.56, 0.225)],
                "a32021" if s == 1 else "005e74",
                32,
            )
            leds.ball([0, 0.16, 0], [0.557, 0.31, 0.557], "ff3021" if s == 1 else "00e8cc", 32, 16)
            leds.ball(
                [-0.203 * s, 0.424, -0.205 * s],
                [0.095, 0.035, 0.092],
                "ffefb5" if s == 1 else pearl,
                12,
                8,
            )
