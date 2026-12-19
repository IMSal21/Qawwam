"""The farm's art: date palms at every stage, plot soil, the island and five Najdi buildings.

Run `python3 tools/farm-art/build.py` to write every model to `App/Farm/Art/`. Each function draws one
asset into a `Mesh` with its base on y = 0 at the origin, facing +z (towards the camera).
"""

from __future__ import annotations

import math

import numpy as np

from mesh import Mesh, mix, rot_x, rot_y, rot_z, shade

# -- Palette ----------------------------------------------------------------------------------

LEAF = [0x3F9A4C, 0x4FAA57, 0x63B85A, 0x34833F]
LEAF_YOUNG = 0x86C46A
LEAF_DRY = [0xB49A5E, 0xA68A52, 0x9C8A55, 0xC2A970]
RACHIS = 0x9DBA5E
RACHIS_DRY = 0x9E8452
TRUNK = [0x8A6542, 0x9C7650, 0x7B5838]
TRUNK_DRY = [0x8C7A66, 0x9A8873, 0x7E6E5B]
FIBRE = 0x5E4630
DATE_COLORS = [0xF39A35, 0xE8842A, 0xD8742A, 0xF5B347]
DATE_STALK = 0xE0A93A

SOIL_WET = 0x6F4A2F
SOIL = 0x8E6240
BERM = 0xA87A4E
BERM_SIDE = 0x8A6038
SAND = 0xE6D3AC
SAND_DARK = 0xD8C095
DRY = 0xC9B48D
DRY_BERM = 0xBBA27C
CRACK = 0x8C7558
WATER = 0x5FA4B0
GOLD = 0xE9B949
GOLD_SIDE = 0xC9962E

MUD = 0xD4AC7C
MUD_LIGHT = 0xE0BE92
MUD_DARK = 0xB88D5E
PLASTER = 0xEFE4CF
WOOD = 0x7A4E2D
WOOD_LIGHT = 0x9A6A40
SHADOW = 0x4A3424
DOOR_GREEN = 0x2F6E5A
DOOR_RED = 0xA8432E
DOOR_YELLOW = 0xD6A73C
STONE = [0xC9B596, 0xB8A283, 0xD6C4A6]


def rng(seed):
    return np.random.default_rng(seed)


# -- Palm parts -------------------------------------------------------------------------------


def frond(m: Mesh, length, width, rise, bend, colors, rachis, segs=8, teeth=True, seed=0, ragged=0.0):
    """One pinnate palm leaf along +x from the origin. It leaves at angle `rise` above horizontal and curls
    down by `bend` radians along its length. Leaflets are drawn as alternating saw teeth on both sides,
    which reads as a feathery date-palm frond from any angle."""
    r = rng(seed)
    pts = [np.zeros(3)]
    ds = length / segs
    for i in range(segs):
        a = rise - bend * ((i + 0.5) / segs) ** 1.3
        pts.append(pts[-1] + np.array([math.cos(a) * ds, math.sin(a) * ds, 0]))
    # The rachis: a thin strip along the spine.
    for i in range(segs):
        p0, p1 = pts[i], pts[i + 1]
        w = 0.012 * (1 - i / segs) + 0.003
        m.quad(rachis, p0 + [0, 0, -w], p1 + [0, 0, -w], p1 + [0, 0, w], p0 + [0, 0, w], both=True)
    start = 1 if segs > 4 else 0
    for i in range(start, segs):
        t = (i + 0.5) / segs
        p0, p1 = pts[i], pts[i + 1]
        along = p1 - p0
        along /= np.linalg.norm(along)
        w = width * math.sin(math.pi * min(1.0, t * 1.05)) ** 0.55
        if r.random() < ragged:
            continue
        for side, color in ((1, colors[0]), (-1, colors[1])):
            if teeth:
                # Leaflets point forwards and hang a little below the spine (a V-shaped fold).
                tip = (p0 + p1) / 2 + along * w * 0.55 + np.array([0, -w * 0.38, side * w])
                m.tri(color, p0, p1, tip, both=True)
            else:
                tip0 = p0 + np.array([0, -w * 0.2, side * w * 0.6])
                tip1 = p1 + np.array([0, -w * 0.2, side * w * 0.6])
                m.quad(color, p0, p1, tip1, tip0, both=True)
    return pts[-1]


def crown(m: Mesh, count, length, width, tiers, seed, dry=False, ragged=0.0, young_spears=2):
    """A palm crown: tiers of fronds around the top of the trunk, plus young spear leaves in the middle."""
    r = rng(seed)
    leaves = LEAF_DRY if dry else LEAF
    rachis = RACHIS_DRY if dry else RACHIS
    n = 0
    for tier, (share, rise, bend, scale) in enumerate(tiers):
        k = max(1, round(count * share))
        for i in range(k):
            yaw = 2 * math.pi * (i + 0.5 * tier) / k + r.uniform(-0.18, 0.18)
            c0 = leaves[(n + tier) % len(leaves)]
            c1 = shade(c0, 0.9)
            with m.at(rotation=rot_y(yaw)):
                frond(m, length * scale * r.uniform(0.92, 1.06), width * scale, rise + r.uniform(-0.1, 0.1),
                      bend + r.uniform(-0.15, 0.15), (c0, c1), rachis, seed=seed * 31 + n, ragged=ragged)
            n += 1
    for i in range(young_spears):
        yaw = r.uniform(0, 2 * math.pi)
        color = shade(LEAF_DRY[0], 0.95) if dry else LEAF_YOUNG
        with m.at(rotation=rot_y(yaw)):
            frond(m, length * 0.5, width * 0.45, 1.35, 0.35, (color, shade(color, 0.88)), rachis, segs=5,
                  teeth=False, seed=seed + 90 + i)


def trunk(m: Mesh, height, radius, rings, seed, dry=False, lean=0.0):
    """A date-palm trunk: stacked, slightly flared rings of leaf bases, each turned half a facet, so the
    trunk gets the criss-cross texture of a real palm. Returns the top centre."""
    colors = TRUNK_DRY if dry else TRUNK
    sides = 7
    h = height / rings
    top = np.zeros(3)
    for k in range(rings):
        t = k / rings
        rk = radius * (1 - 0.28 * t)
        x0 = lean * t * t * height
        x1 = lean * ((k + 1) / rings) ** 2 * height
        m.frustum(colors[k % 2], sides, rk * 0.86, rk * 1.07, h * 1.02, y0=k * h, phase=k * math.pi / sides,
                  center=(x0, 0), top_shift=(x1 - x0, 0), bottom=(k == 0), cap=False)
        top = np.array([x1, (k + 1) * h, 0])
    # Fibre collar where the fronds leave the trunk.
    rt = radius * 0.72
    m.frustum(FIBRE, sides, rt * 1.05, rt * 1.35, h * 0.9, y0=top[1] - h * 0.3, center=(top[0], 0),
              phase=0.2, cap=True, bottom=False, top=shade(FIBRE, 1.1))
    return top + np.array([0, h * 0.55, 0])


def dates(m: Mesh, at, radius, count, seed, drop=0.16):
    """Hanging date bunches (عذوق): an arching golden stalk and a cluster of faceted dates."""
    r = rng(seed)
    for b in range(count):
        a = 2 * math.pi * b / count + r.uniform(-0.2, 0.2) + 0.4
        out = np.array([math.cos(a), 0, math.sin(a)])
        base = at + out * radius * 0.35 + [0, -0.02, 0]
        bend = base + out * radius * 0.9 + [0, 0.02, 0]
        hang = bend + out * 0.03 + [0, -drop * 0.5, 0]
        for p0, p1 in ((base, bend), (bend, hang)):
            d = p1 - p0
            side = np.cross(d, [0, 1, 0])
            side = side / (np.linalg.norm(side) + 1e-9) * 0.012
            m.quad(DATE_STALK, p0 - side, p1 - side, p1 + side, p0 + side, both=True)
        for j in range(14):
            u = j / 14
            yy = -u * drop
            spread = 0.035 + 0.045 * math.sin(math.pi * min(1, u * 1.3))
            ang = j * 2.4
            pos = hang + [math.cos(ang) * spread, yy, math.sin(ang) * spread]
            color = DATE_COLORS[int(r.integers(0, len(DATE_COLORS)))]
            m.gem(color, 0.034, center=pos, stretch=1.35, rough=0.45, detail=0)


def mound(m: Mesh, color, radius=0.17, height=0.06, seed=0):
    m.blob(color, radius, center=(0, 0, 0), flat=height / radius, sides=8, seed=seed)


# -- Palms by stage ---------------------------------------------------------------------------


def palm(stage: int, wilted=False, fruit=False) -> Mesh:
    m = Mesh()
    seed = stage * 7 + (3 if wilted else 0)
    if stage == 1:
        mound(m, shade(SOIL, 1.12) if not wilted else DRY_BERM, radius=0.22, height=0.08, seed=seed)
        # The date seed, half buried, with a first green tip unless it dried out.
        with m.at((0.04, 0.075, 0.02), rot_z(0.5) @ rot_y(0.4)):
            m.gem(0x7A4A28 if not wilted else 0x6E5640, 0.045, stretch=1.7, rough=0.6)
        if not wilted:
            for k, yaw in enumerate((0.3, 2.6)):
                with m.at((-0.03, 0.07, 0), rot_y(yaw)):
                    frond(m, 0.12, 0.022, 1.3, 0.5, (LEAF_YOUNG, shade(LEAF_YOUNG, 0.85)), RACHIS, segs=3,
                          teeth=False, seed=1 + k)
        else:
            with m.at((0.07, 0.006, -0.04), rot_y(0.8)):
                m.tri(CRACK, (0, 0, 0), (0.08, 0, 0.004), (0.04, 0, -0.01))
        return m
    if stage == 2:
        mound(m, shade(SOIL, 1.1) if not wilted else DRY_BERM, radius=0.2, height=0.06, seed=seed)
        leaves = LEAF_DRY if wilted else [LEAF_YOUNG, 0x6AA25E, LEAF[2]]
        for i in range(4):
            yaw = i * 1.7 + 0.4
            with m.at((0, 0.05, 0), rot_y(yaw)):
                frond(m, 0.32 if not wilted else 0.26, 0.065, 1.25 if not wilted else 0.7,
                      0.9 if not wilted else 1.9, (leaves[i % 3], shade(leaves[i % 3], 0.85)),
                      RACHIS_DRY if wilted else RACHIS, segs=5, teeth=False, seed=seed + i)
        return m
    lean = 0.0
    if stage == 3:
        # An offshoot (فسيلة): a fat bulb with a fan of fronds straight from the ground.
        m.frustum(TRUNK_DRY[0] if wilted else TRUNK[0], 7, 0.07, 0.05, 0.07, phase=0.3, bottom=True)
        m.frustum(FIBRE, 7, 0.055, 0.075, 0.05, y0=0.06, phase=0.7, top=shade(FIBRE, 1.1))
        with m.at((0, 0.1, 0)):
            crown(m, 8, 0.36, 0.085,
                  [(0.6, 0.75, 1.0, 1.0), (0.4, 1.15, 0.7, 0.85)] if not wilted else
                  [(0.6, 0.2, 1.6, 0.95), (0.4, 0.5, 1.5, 0.85)],
                  seed=seed, dry=wilted, ragged=0.25 if wilted else 0.0, young_spears=0 if wilted else 2)
        return _lean(m, wilted)
    if stage == 4:
        top = trunk(m, 0.46, 0.078, 6, seed, dry=wilted)
        with m.at(top):
            crown(m, 11, 0.44, 0.12,
                  [(0.55, 0.45, 1.35, 1.0), (0.45, 0.95, 1.05, 0.88)] if not wilted else
                  [(0.55, -0.2, 1.3, 0.95), (0.45, 0.2, 1.6, 0.85)],
                  seed=seed, dry=wilted, ragged=0.3 if wilted else 0.0, young_spears=0 if wilted else 2)
        return _lean(m, wilted)
    # Stage 5: a full palm.
    top = trunk(m, 0.95, 0.085, 10, seed, dry=wilted, lean=0.04)
    with m.at(top):
        crown(m, 16, 0.5, 0.15,
              [(0.4, 0.3, 1.75, 1.0), (0.35, 0.8, 1.45, 0.92), (0.25, 1.2, 1.0, 0.78)],
              seed=seed, dry=wilted)
        if fruit:
            dates(m, np.zeros(3) + [0, -0.05, 0], 0.16, 4, seed, drop=0.2)
    return m


def _lean(m: Mesh, wilted: bool) -> Mesh:
    if not wilted:
        return m
    out = Mesh()
    with out.at(rotation=rot_z(-0.16)):
        for (color, rough), tris in m.groups.items():
            for t in tris:
                out.tri(color, *t, rough=rough)
    return out


# -- Plot tiles -------------------------------------------------------------------------------

TILE = 0.96
TILE_TOP = 0.09   # the berm's top, where outlines lie
SOIL_TOP = 0.055  # the basin floor, where palms stand


def tile(kind: str) -> Mesh:
    """A plot: a square of earth with a raised berm round a basin (حوض), as palms are watered in Najd.
    `soil` is a planted or upcoming day, `dry` a missed day, `unused` a day before the user started."""
    m = Mesh()
    h = TILE / 2
    if kind == "unused":
        m.frustum(SAND_DARK, 4, h * math.sqrt(2), (h - 0.03) * math.sqrt(2), 0.045, phase=math.pi / 4,
                  top=0xDCC9A2)
        r = rng(4)
        for _ in range(5):
            x, z = r.uniform(-0.32, 0.32, 2)
            m.gem(shade(SAND_DARK, 0.92), r.uniform(0.012, 0.022), center=(x, 0.045, z), stretch=0.6, rough=0.9,
                  detail=0)
        return m
    dry = kind == "dry"
    fruit = kind == "fruit"
    berm_top = DRY_BERM if dry else GOLD if fruit else BERM
    berm_side = shade(DRY_BERM, 0.88) if dry else GOLD_SIDE if fruit else BERM_SIDE
    floor = DRY if dry else SOIL_WET
    inner = h - 0.075
    base = h - 0.13
    # Outer walls, flat berm top, inner slope, floor.
    corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]

    def ring(rad, y):
        return [(x * rad, y, z * rad) for x, z in corners]

    lo, top_out, top_in, floor_ring = ring(h, 0), ring(h, TILE_TOP), ring(inner, TILE_TOP), ring(base, SOIL_TOP)
    for i in range(4):
        j = (i + 1) % 4
        m.quad(berm_side, lo[i], lo[j], top_out[j], top_out[i])
        m.quad(berm_top, top_out[i], top_out[j], top_in[j], top_in[i])
        m.quad(shade(berm_top, 0.9), top_in[i], top_in[j], floor_ring[j], floor_ring[i])
    m.poly(floor, floor_ring[::-1])
    r = rng(11 if dry else 7)
    if dry:
        # Cracks: short dark zigzags on the pale floor.
        for c in range(7):
            p = np.array([r.uniform(-0.3, 0.3), SOIL_TOP + 0.002, r.uniform(-0.3, 0.3)])
            a = r.uniform(0, 2 * math.pi)
            for _ in range(3):
                a += r.uniform(-0.9, 0.9)
                q = p + np.array([math.cos(a), 0, math.sin(a)]) * r.uniform(0.06, 0.12)
                q[0] = np.clip(q[0], -base + 0.02, base - 0.02)
                q[2] = np.clip(q[2], -base + 0.02, base - 0.02)
                d = q - p
                s = np.cross(d, [0, 1, 0])
                s = s / (np.linalg.norm(s) + 1e-9) * 0.008
                m.quad(CRACK, p - s, q - s, q + s, p + s)
                p = q
    else:
        # Clods of earth and a ring of darker, watered soil.
        for _ in range(7):
            x, z = r.uniform(-base + 0.05, base - 0.05, 2)
            m.gem(shade(SOIL_WET, 1.15), r.uniform(0.014, 0.022), center=(x, SOIL_TOP, z), stretch=0.55,
                  rough=0.9, detail=0)
    return m


# -- Island -----------------------------------------------------------------------------------


def rounded_rect(x0, x1, z0, z1, radius, inset=0.0, steps=4):
    x0, x1, z0, z1 = x0 + inset, x1 - inset, z0 + inset, z1 - inset
    rad = max(0.02, radius - inset)
    pts = []
    for cx, cz, a0 in ((x1 - rad, z1 - rad, 0), (x0 + rad, z1 - rad, 90), (x0 + rad, z0 + rad, 180),
                       (x1 - rad, z0 + rad, 270)):
        for s in range(steps + 1):
            a = math.radians(a0 + 90 * s / steps)
            pts.append((cx + math.cos(a) * rad, cz + math.sin(a) * rad))
    return pts  # counter-clockwise seen from below (x right, z towards viewer) -> reverse for top faces


def island(rows: int) -> Mesh:
    """The floating island the farm sits on, sized like `FarmScene` does for `rows` rows of plots."""
    m = Mesh()
    last = (rows - 1 - 2) * 1.08 + 0.5
    front = last + 1.1
    back = -4.55
    x0, x1 = -4.3, 4.3
    layers = [  # (y, inset, colour of the band above)
        (0.0, 0.0, None),
        (-0.07, -0.05, shade(SAND, 0.97)),
        (-0.32, 0.0, 0xD9BE8E),
        (-0.36, 0.05, 0xC9A878),
        (-0.6, 0.12, 0xBF9466),
        (-0.66, 0.2, 0xA77B52),
        (-0.95, 0.55, 0x8F6646),
        (-1.15, 1.25, 0x7A5539),
    ]
    rings = [rounded_rect(x0, x1, back, front, 0.6, inset) for _, inset, _ in layers]
    top = rings[0][::-1]
    m.poly(SAND, [(x, 0.0, z) for x, z in top])
    for (ya, _, _), (yb, _, color), ra, rb in zip(layers, layers[1:], rings, rings[1:]):
        n = len(ra)
        for i in range(n):
            j = (i + 1) % n
            m.quad(color, (ra[j][0], ya, ra[j][1]), (ra[i][0], ya, ra[i][1]), (rb[i][0], yb, rb[i][1]),
                   (rb[j][0], yb, rb[j][1]))
    m.poly(0x6E4B33, [(x, layers[-1][0], z) for x, z in rings[-1]])

    r = rng(rows)
    # Wind-swept sand patches to break up the flat top.
    for _ in range(14):
        cx, cz = r.uniform(x0 + 0.5, x1 - 0.5), r.uniform(back + 0.3, front - 0.3)
        if abs(cx) < 3.75 and -2.2 < cz < front - 0.65:
            continue
        rad = r.uniform(0.18, 0.4)
        pts = [(cx + math.cos(a) * rad * r.uniform(0.7, 1.2), 0.002, cz + math.sin(a) * rad * 0.6)
               for a in np.linspace(2 * math.pi, 0, 8, endpoint=False)]
        m.poly(shade(SAND, 0.96), pts)

    # An irrigation channel (ساقية) along the front of the plots.
    cz = last + 0.48 + 0.3
    m.box(0xB89068, (7.4, 0.035, 0.26), (0, 0.0175, cz), top=0xC39A6E)
    m.box(WATER, (7.3, 0.04, 0.13), (0, 0.02, cz), rough=0.2)
    for x in (-3.72, 3.72):
        m.box(0xB89068, (0.06, 0.05, 0.26), (x, 0.025, cz))

    # Shrubs and stones in the free spots: the front corners, the side margins and the back edge.
    spots = [(-4.0, front - 0.25), (4.0, front - 0.3), (3.98, 1.2), (4.02, -0.6), (-4.02, -1.9),
             (-2.82, -4.25), (-0.5, -4.3), (2.15, -4.25), (2.2, -2.85), (-0.45, -2.75), (-4.05, 2.3)]
    for k, (x, z) in enumerate(spots):
        if k % 3 == 2:
            m.gem(STONE[k % 3], 0.07, center=(x, 0.02, z), stretch=0.6, rough=0.95)
            m.gem(STONE[(k + 1) % 3], 0.045, center=(x + 0.08, 0.01, z + 0.05), stretch=0.6, rough=0.95)
        else:
            green = [0x8A9A57, 0x7C8E4E, 0x99A563][k % 3]
            m.blob(green, 0.12, center=(x, 0, z), flat=0.75, seed=k)
            m.blob(shade(green, 1.08), 0.08, center=(x + 0.09, 0, z + 0.05), flat=0.8, seed=k + 20)
    return m


# -- Buildings --------------------------------------------------------------------------------


def merlons(m: Mesh, color, x0, x1, z, y, count=None, size=0.07, axis="x"):
    """Najdi stepped merlons (شرفات) along an edge."""
    length = abs(x1 - x0)
    count = count or max(2, int(length / (size * 2.1)))
    for i in range(count):
        t = (i + 0.5) / count
        c = x0 + (x1 - x0) * t
        pos = (c, z) if axis == "x" else (z, c)
        m.frustum(color, 4, size * 0.72, size * 0.5, size * 0.9, y0=y, phase=math.pi / 4, center=pos)
        m.frustum(color, 4, size * 0.42, 0.0, size * 0.8, y0=y + size * 0.9, phase=math.pi / 4, center=pos,
                  cap=False, bottom=False)


def vents(m: Mesh, x0, x1, y, z, size=0.06, count=None, color=SHADOW, facing=1):
    """A row of small triangular openings, typical of Najdi walls."""
    count = count or max(1, int(abs(x1 - x0) / (size * 1.8)))
    for i in range(count):
        c = x0 + (x1 - x0) * (i + 0.5) / count
        a, b, t = (c - size / 2, y, z), (c + size / 2, y, z), (c, y + size * 0.9, z)
        if facing > 0:
            m.tri(color, a, b, t)
        else:
            m.tri(color, b, a, t)


def najdi_door(m: Mesh, width, height, z, x=0.0, y=0.0, double=False):
    """A painted Najdi wooden door: a plank door with coloured geometric bands."""
    m.box(WOOD, (width + 0.05, height + 0.04, 0.03), (x, y + height / 2 + 0.01, z), top=shade(WOOD, 0.9))
    m.box(0x8C5A33, (width, height, 0.04), (x, y + height / 2, z + 0.01))
    zf = z + 0.032
    for k, (color, frac) in enumerate(((DOOR_RED, 0.82), (DOOR_YELLOW, 0.62), (DOOR_GREEN, 0.42),
                                       (DOOR_YELLOW, 0.22))):
        yy = y + height * frac
        m.quad(color, (x - width * 0.42, yy, zf), (x + width * 0.42, yy, zf),
               (x + width * 0.42, yy + height * 0.06, zf), (x - width * 0.42, yy + height * 0.06, zf))
        if k % 2 == 0:
            for s in range(4):
                cx = x - width * 0.3 + s * width * 0.2
                m.tri(DOOR_GREEN if k == 0 else DOOR_RED, (cx - 0.02, yy - 0.04, zf), (cx + 0.02, yy - 0.04, zf),
                      (cx, yy - 0.005, zf))
    if double:
        m.quad(SHADOW, (x - 0.006, y, zf + 0.001), (x + 0.006, y, zf + 0.001),
               (x + 0.006, y + height, zf + 0.001), (x - 0.006, y + height, zf + 0.001))


def window(m: Mesh, x, y, z, w=0.13, h=0.15, facing=1):
    m.box(WOOD_LIGHT, (w + 0.04, h + 0.04, 0.02), (x, y, z), top=WOOD_LIGHT)
    m.box(SHADOW, (w, h, 0.02), (x, y, z + 0.006 * facing))
    m.box(WOOD, (0.012, h, 0.022), (x, y, z + 0.008 * facing))


def mud_block(m: Mesh, w, d, h, x=0.0, z=0.0, y=0.0, taper=0.04, color=MUD, top=MUD_LIGHT):
    m.frustum(color, 4, (w / 2) * math.sqrt(2), (w / 2 - taper) * math.sqrt(2), h, y0=y, center=(x, z),
              phase=math.pi / 4, top=top, r0z=(d / 2) * math.sqrt(2), r1z=(d / 2 - taper) * math.sqrt(2))


def well() -> Mesh:
    m = Mesh()
    r = rng(3)
    # A round curb of stone courses.
    sides = 12
    for course in range(3):
        y0 = course * 0.1
        for i in range(sides):
            a0 = 2 * math.pi * (i + 0.5 * (course % 2)) / sides
            a1 = a0 + 2 * math.pi / sides
            color = STONE[int(r.integers(0, 3))]
            ro, ri = 0.36 - course * 0.012, 0.25
            p = lambda a, rad, y: (math.cos(a) * rad, y, math.sin(a) * rad)
            m.quad(color, p(a1, ro, y0), p(a0, ro, y0), p(a0, ro, y0 + 0.1), p(a1, ro, y0 + 0.1))
            m.quad(shade(color, 0.8), p(a0, ri, y0), p(a1, ri, y0), p(a1, ri, y0 + 0.1), p(a0, ri, y0 + 0.1))
            if course == 2:
                m.quad(shade(color, 1.05), p(a1, ro, 0.3), p(a0, ro, 0.3), p(a0, ri, 0.3), p(a1, ri, 0.3))
    m.poly(0x2F5F66, [(math.cos(a) * 0.25, 0.16, math.sin(a) * 0.25) for a in np.linspace(2 * math.pi, 0, 12,
                                                                                            endpoint=False)],
           rough=0.15)
    # Two posts, a beam, the pulley wheel (محالة), a rope and a leather bucket.
    for x in (-0.38, 0.38):
        m.frustum(WOOD, 5, 0.045, 0.035, 0.95, center=(x, 0), phase=0.3)
        m.frustum(STONE[1], 6, 0.08, 0.07, 0.08, center=(x, 0), phase=0.1)
    m.box(WOOD_LIGHT, (0.92, 0.06, 0.07), (0, 0.95, 0), top=shade(WOOD_LIGHT, 1.1))
    with m.at((0, 0.86, 0), rot_x(math.pi / 2)):
        m.frustum(0xA77B4D, 10, 0.075, 0.075, 0.035, y0=-0.0175, top=0xB98B5A)
    m.box(0xD9C9A0, (0.012, 0.42, 0.012), (0.07, 0.6, 0))
    m.frustum(0x6B4228, 7, 0.045, 0.06, 0.08, y0=0.32, center=(0.07, 0), top=0x2F5F66)
    # A stone trough beside the well.
    m.box(STONE[0], (0.36, 0.1, 0.16), (0.5, 0.05, 0.28))
    m.box(WATER, (0.3, 0.02, 0.1), (0.5, 0.095, 0.28), rough=0.2)
    return m


def farmhouse() -> Mesh:
    """A Najdi mud-brick farmhouse: tapered walls, a white band, stepped merlons, triangular vents, a
    painted door, small shuttered windows, wooden water spouts and an upper room."""
    m = Mesh()
    w, d, h = 1.9, 1.05, 0.78
    mud_block(m, w, d, h)
    m.box(PLASTER, (w - 0.07, 0.035, d - 0.07), (0, h - 0.02, 0))
    m.box(MUD, (w - 0.07, 0.1, d - 0.07), (0, h + 0.05, 0), top=MUD_DARK)
    m.box(MUD_DARK, (w - 0.25, 0.01, d - 0.25), (0, h + 0.1, 0))
    for z in (d / 2 - 0.06, -d / 2 + 0.06):
        merlons(m, MUD_LIGHT, -w / 2 + 0.06, w / 2 - 0.06, z, h + 0.1, count=12)
    for x in (w / 2 - 0.06, -w / 2 + 0.06):
        merlons(m, MUD_LIGHT, -d / 2 + 0.16, d / 2 - 0.16, x, h + 0.1, count=5, axis="z")
    # An upper room on the left.
    mud_block(m, 0.72, 0.6, 0.42, x=-0.5, z=-0.1, y=h + 0.1, color=MUD_LIGHT, top=MUD)
    m.box(PLASTER, (0.66, 0.03, 0.54), (-0.5, h + 0.5, -0.1))
    merlons(m, MUD_LIGHT, -0.8, -0.2, 0.17, h + 0.52, count=5, size=0.06)
    vents(m, -0.75, -0.25, h + 0.3, 0.2 - 0.005, size=0.055, count=5)
    # Facade.
    zf = d / 2 - 0.035
    najdi_door(m, 0.3, 0.5, zf, x=0.15)
    for x in (-0.55, 0.65):
        window(m, x, 0.48, zf)
    vents(m, -0.85, 0.85, h - 0.14, zf + 0.004, size=0.055, count=13)
    for x in (-0.35, 0.45):
        m.box(WOOD, (0.05, 0.05, 0.22), (x, h + 0.02, d / 2 + 0.06))
    # A mud bench (دكة) by the door and a few pots.
    m.box(MUD_DARK, (0.46, 0.14, 0.16), (0.62, 0.07, d / 2 + 0.06), top=MUD_LIGHT)
    for k, x in enumerate((-0.25, -0.12)):
        m.frustum(0xB5653A, 7, 0.04, 0.06, 0.1, center=(x, d / 2 + 0.08), phase=k, top=0x5B3420)
    return m


def courtyard() -> Mesh:
    """A walled courtyard with a tiled floor, an eight-sided fountain and two shading palms."""
    m = Mesh()
    s = 1.45
    half = s / 2
    # Floor of pale tiles.
    n = 5
    step = (s - 0.12) / n
    for i in range(n):
        for j in range(n):
            x = -half + 0.06 + step * (i + 0.5)
            z = -half + 0.06 + step * (j + 0.5)
            m.box(0xEADBBE if (i + j) % 2 else 0xDCC6A0, (step, 0.025, step), (x, 0.0125, z))
    # Walls with an opening at the front.
    wall_h = 0.32
    for x0, x1, z, axis in ((-half, half, -half + 0.05, "x"), (-half, -0.18, half - 0.05, "x"),
                            (0.18, half, half - 0.05, "x"), (-half + 0.05, half - 0.05, -half + 0.05, "z"),
                            (-half + 0.05, half - 0.05, half - 0.05, "z")):
        if axis == "x":
            m.box(MUD, (x1 - x0, wall_h, 0.1), ((x0 + x1) / 2, wall_h / 2, z), top=MUD_LIGHT)
            merlons(m, MUD_LIGHT, x0 + 0.05, x1 - 0.05, z, wall_h, size=0.055)
        else:
            m.box(MUD, (0.1, wall_h, x1 - x0), (z, wall_h / 2, (x0 + x1) / 2), top=MUD_LIGHT)
            merlons(m, MUD_LIGHT, x0 + 0.08, x1 - 0.08, z, wall_h, size=0.055, axis="z")
    for x in (-0.18, 0.18):
        m.box(PLASTER, (0.1, wall_h + 0.1, 0.12), (x, (wall_h + 0.1) / 2, half - 0.05))
    # The fountain.
    m.frustum(0xCDBB9C, 8, 0.36, 0.34, 0.14, y0=0.02, phase=math.pi / 8, top=0xDCCBAE)
    m.frustum(WATER, 8, 0.29, 0.29, 0.001, y0=0.155, phase=math.pi / 8, rough=0.15, bottom=False)
    m.frustum(0xDCCBAE, 6, 0.05, 0.04, 0.24, y0=0.15, phase=0.2)
    m.frustum(0xCDBB9C, 8, 0.06, 0.13, 0.06, y0=0.36, phase=math.pi / 8, top=WATER)
    # Two palms in the back corners.
    for x, z, seed in ((-0.42, -0.42, 2), (0.42, -0.42, 5)):
        p = palm(4)
        with m.at((x, 0.02, z), rot_y(seed), scale=0.95):
            for (color, rough), tris in p.groups.items():
                for t in tris:
                    m.tri(color, *t, rough=rough)
    return m


def gate() -> Mesh:
    """An arched Najdi gate between two tapered towers, with low walls either side. It runs along z and
    faces -x, so it can stand at the left edge of the farm."""
    m = Mesh()
    with m.at(rotation=rot_y(-math.pi / 2)):
        for x in (-0.45, 0.45):
            mud_block(m, 0.36, 0.36, 1.05, x=x, taper=0.05)
            m.box(PLASTER, (0.27, 0.03, 0.27), (x, 1.0, 0))
            merlons(m, MUD_LIGHT, x - 0.1, x + 0.1, 0.11, 1.05, count=2, size=0.06)
            merlons(m, MUD_LIGHT, x - 0.1, x + 0.1, -0.11, 1.05, count=2, size=0.06)
            vents(m, x - 0.08, x + 0.08, 0.78, 0.15, size=0.05, count=2)
        m.box(MUD, (0.6, 0.9, 0.24), (0, 0.45, 0), top=MUD_LIGHT)
        m.box(PLASTER, (0.62, 0.03, 0.25), (0, 0.86, 0))
        merlons(m, MUD_LIGHT, -0.22, 0.22, 0, 0.9, count=3, size=0.06)
        # A pointed arch around the doors, on both faces.
        for face in (1, -1):
            zf = face * 0.125
            arch = [(-0.2, 0.0), (0.2, 0.0), (0.2, 0.5), (0.14, 0.63), (0.0, 0.72), (-0.14, 0.63), (-0.2, 0.5)]
            pts = [(x, y, zf) for x, y in arch]
            m.poly(PLASTER, pts if face > 0 else pts[::-1])
            inner = [(x * 0.82, y * 0.93 + 0.0, zf + face * 0.002) for x, y in arch]
            m.poly(0x8C5A33, inner if face > 0 else inner[::-1])
            m.quad(SHADOW, (-0.006, 0, zf + face * 0.004), (0.006, 0, zf + face * 0.004),
                   (0.006, 0.66, zf + face * 0.004), (-0.006, 0.66, zf + face * 0.004))
            for y, color in ((0.45, DOOR_YELLOW), (0.25, DOOR_RED)):
                a = [(-0.15, y, zf + face * 0.003), (0.15, y, zf + face * 0.003), (0.15, y + 0.04, zf + face * 0.003),
                     (-0.15, y + 0.04, zf + face * 0.003)]
                m.poly(color, a if face > 0 else a[::-1])
        for side in (-1, 1):
            x0, x1 = side * 0.63, side * 1.45
            m.box(MUD, (abs(x1 - x0), 0.42, 0.14), ((x0 + x1) / 2, 0.21, 0), top=MUD_LIGHT)
            merlons(m, MUD_LIGHT, min(x0, x1) + 0.04, max(x0, x1) - 0.04, 0, 0.42, size=0.055)
    return m


def mosque() -> Mesh:
    """A small Najdi mosque: a mud prayer hall with an arcade, a mihrab bump, and a tapered square minaret
    with openings, a gallery and a finial."""
    m = Mesh()
    w, d, h = 1.35, 1.0, 0.6
    mud_block(m, w, d, h, color=0xE3CDAA, top=0xEADBC0)
    m.box(PLASTER, (w - 0.06, 0.035, d - 0.06), (0, h - 0.02, 0))
    m.box(0xE3CDAA, (w - 0.06, 0.08, d - 0.06), (0, h + 0.04, 0), top=0xD7BC92)
    for z in (d / 2 - 0.05, -d / 2 + 0.05):
        merlons(m, PLASTER, -w / 2 + 0.06, w / 2 - 0.06, z, h + 0.08, count=9, size=0.065)
    for x in (w / 2 - 0.05, -w / 2 + 0.05):
        merlons(m, PLASTER, -d / 2 + 0.15, d / 2 - 0.15, x, h + 0.08, count=5, size=0.065, axis="z")
    # Mihrab bump at the back.
    mud_block(m, 0.34, 0.2, 0.46, z=-d / 2 - 0.08, color=0xE3CDAA, top=PLASTER, taper=0.02)
    # Arcade (رواق) along the front: pointed arches in shadow, with plastered piers.
    zf = d / 2 - 0.02
    for k in range(4):
        x = -0.45 + k * 0.3
        arch = [(-0.1, 0.0), (0.1, 0.0), (0.1, 0.3), (0.06, 0.38), (0.0, 0.42), (-0.06, 0.38), (-0.1, 0.3)]
        m.poly(0xF2E9D8, [(x + ax * 1.25, ay * 1.08 - 0.01, zf + 0.002) for ax, ay in arch])
        m.poly(0x5A4130 if k != 1 else 0x8C5A33, [(x + ax, ay, zf + 0.004) for ax, ay in arch])
    vents(m, -0.55, 0.55, h - 0.13, zf + 0.004, size=0.05, count=10, color=0xB89B76)
    # Minaret at the front right.
    mx, mz = w / 2 + 0.02, d / 2 - 0.1
    mud_block(m, 0.38, 0.38, 1.45, x=mx, z=mz, taper=0.08, color=0xE3CDAA, top=0xEADBC0)
    for y in (0.75, 1.05):
        m.box(SHADOW, (0.05, 0.12, 0.02), (mx, y, mz + 0.19 - (y - 0.0) * 0.055))
    m.box(PLASTER, (0.34, 0.04, 0.34), (mx, 1.45, mz))
    m.box(0xE3CDAA, (0.3, 0.16, 0.3), (mx, 1.55, mz), top=0xEADBC0)
    for side in ((0, 0.151), (0, -0.151)):
        vents(m, mx - 0.1, mx + 0.1, 1.5, mz + side[1], size=0.05, count=2, color=SHADOW,
              facing=1 if side[1] > 0 else -1)
    merlons(m, PLASTER, mx - 0.12, mx + 0.12, mz + 0.12, 1.63, count=3, size=0.05)
    merlons(m, PLASTER, mx - 0.12, mx + 0.12, mz - 0.12, 1.63, count=3, size=0.05)
    m.frustum(0xEADBC0, 4, 0.1, 0.02, 0.2, y0=1.63, center=(mx, mz), phase=math.pi / 4)
    m.frustum(0xC9A13B, 6, 0.008, 0.008, 0.12, y0=1.82, center=(mx, mz))
    m.gem(0xD6A73C, 0.03, center=(mx, 1.95, mz), rough=0.3)
    return m


# -- Everything -------------------------------------------------------------------------------


def all_assets() -> dict[str, Mesh]:
    assets: dict[str, Mesh] = {}
    for stage in range(1, 6):
        assets[f"palm.stage{stage}"] = palm(stage)
        if stage < 5:
            assets[f"palm.stage{stage}.wilted"] = palm(stage, wilted=True)
    assets["palm.stage5.fruit"] = palm(5, fruit=True)
    assets["building.well"] = well()
    assets["building.farmhouse"] = farmhouse()
    assets["building.courtyard"] = courtyard()
    assets["building.gate"] = gate()
    assets["building.mosque"] = mosque()
    for kind in ("soil", "fruit", "dry", "unused"):
        assets[f"tile.{kind}"] = tile(kind)
    for rows in (5, 6):
        assets[f"ground.rows{rows}"] = island(rows)
    return assets
