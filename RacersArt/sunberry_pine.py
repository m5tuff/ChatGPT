"""Common Sunberry foliage for the Blender island and the mill glen."""

from math import sin, cos


def spray_geometry(v, f, u, normals, distant, crown, x, y, z, a, width, length, tilt, tile, roll=0):
    # Bend the spray at mid-length instead of presenting a flat rectangle.
    # Blend its radial normals with those of the whole crown. Both sides
    # keep the same lighting even where their alpha-cut silhouettes cross.
    steps = 2 if not distant and crown and tile not in (5, 6, 7) else 1
    for row in range(steps + 1):
        along = row / steps
        for across in (0, 1):
            d = along * length * cos(tilt)
            raw = (across - 0.5) * width
            w = raw * cos(roll)
            d -= raw * sin(roll) * sin(tilt)
            px = d * cos(a) - w * sin(a)
            pz = -d * sin(a) - w * cos(a)
            h = (
                along * length * sin(tilt)
                + raw * sin(roll) * cos(tilt)
                + 0.54 * along * (1 - along) * length
            )
            i = len(v)
            v.append((x + px, -z + pz, y + h))
            u.append(
                ((tile % 4 + 0.005 + 0.99 * across) / 4, 1 - (tile // 4 + 0.995 - 0.99 * along) / 4)
            )
            if tile in (5, 6, 7):
                normals.append((px, pz, h + 0.42))
            else:
                cx, cy, cz, scale = crown
                nx = (x - cx + px) / scale
                nz = (cz - z + pz) / scale
                ny = (y + h - cy) / scale
                if tile in (3, 10, 11):
                    normals.append((nx, nz, 0.93 + 0.17 * ny + 0.24 * h / scale))
                else:
                    normals.append(
                        (nx + 0.6 * px / scale, nz + 0.6 * pz / scale, 0.95 + ny + 0.55 * h / scale)
                    )
            if across and row:
                f.append((i - 3, i - 2, i, i - 1))


def pine(x, y, z, s, r, yaw, bark, spray):
    jitter = r.uniform
    cypress = r.random() < 0.24
    tile = 11 if cypress else r.choice([3, 10, 10])
    width = jitter(0.31, 0.44) if cypress else jitter(0.84, 1.09)
    bark(
        x,
        y,
        z,
        [
            (0, -1.7 * s, 0, 0.54 * s),
            (0, 0.48 * s, 0, 0.31 * s),
            (0, 4 * s, 0, 0.2 * s),
            (0, 9.3 * s, 0, 0.07 * s),
        ],
        15,
    )
    # Spiral the boughs from skirt to crown. Roll breaks up the profile
    # at driver height, upright sprays fill the core between whorls.
    for j in range(70):
        t = j / 69
        size = (3.9 - 3.1 * t) * s * jitter(0.88, 1.08)
        if cypress:
            size = (1.68 - 0.71 * t**4) * s
            spray(
                x,
                y + (1.15 + 8.76 * t) * s,
                z,
                j * 2.4,
                size * 1.08,
                size,
                jitter(0.6, 1.17),
                tile,
                jitter(-0.4, 0.4),
            )
        else:
            spray(
                x,
                y + (3.5 + 5.88 * t + jitter(-0.16, 0.16)) * s,
                z,
                j * 2.4 + yaw,
                size * 0.91 * width,
                size * width,
                jitter(-0.73, -0.22),
                tile,
                jitter(-0.79, 0.79),
            )
    for j in range(18):
        t = j / 17
        spray(
            x,
            y + (1.82 + 6.6 * t) * s,
            z,
            j * 2.4,
            (3.75 - 2.2 * t) * s * width,
            (3.85 - 1.6 * t) * s,
            jitter(1.09, 1.63),
            tile,
        )
