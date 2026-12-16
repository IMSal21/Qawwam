"""A tiny low-poly mesh builder for the farm art.

Every shape is a soup of flat-shaded triangles grouped by colour. The app computes one normal per
triangle, so the art keeps its faceted look. Coordinates: y up, z towards the viewer, metres-ish units
that match `FarmScene` (a plot tile is 0.96 wide).
"""

from __future__ import annotations

import math
import struct
from contextlib import contextmanager

import numpy as np

MAGIC = b"FAM1"


def hexrgb(value: int) -> tuple[float, float, float]:
    return ((value >> 16) & 0xFF) / 255, ((value >> 8) & 0xFF) / 255, (value & 0xFF) / 255


def shade(value: int, factor: float) -> int:
    """Lighter (factor > 1) or darker (< 1) version of a colour."""
    r, g, b = (value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF
    if factor >= 1:
        r, g, b = (int(c + (255 - c) * (factor - 1)) for c in (r, g, b))
    else:
        r, g, b = (int(c * factor) for c in (r, g, b))
    return (min(r, 255) << 16) | (min(g, 255) << 8) | min(b, 255)


def mix(a: int, b: int, t: float) -> int:
    ca, cb = hexrgb(a), hexrgb(b)
    c = [int(round((x + (y - x) * t) * 255)) for x, y in zip(ca, cb)]
    return (c[0] << 16) | (c[1] << 8) | c[2]


def rot_x(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def rot_y(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def rot_z(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


class Mesh:
    def __init__(self):
        # colour -> (roughness, list of triangles as 3x3 arrays)
        self.groups: dict[tuple[int, float], list[np.ndarray]] = {}
        self._stack = [(np.eye(3), np.zeros(3))]

    # -- transforms ---------------------------------------------------------------------------

    @contextmanager
    def at(self, offset=(0, 0, 0), rotation=None, scale=1.0):
        """Everything added inside is rotated, scaled, then moved by `offset`, in the current frame."""
        m, t = self._stack[-1]
        r = np.eye(3) if rotation is None else np.asarray(rotation, dtype=float)
        r = r * scale
        self._stack.append((m @ r, m @ np.asarray(offset, dtype=float) + t))
        try:
            yield
        finally:
            self._stack.pop()

    def _apply(self, points):
        m, t = self._stack[-1]
        return np.asarray(points, dtype=float) @ m.T + t

    # -- primitives ---------------------------------------------------------------------------

    def tri(self, color: int, a, b, c, rough: float = 0.9, both: bool = False):
        pts = self._apply([a, b, c])
        if np.linalg.norm(np.cross(pts[1] - pts[0], pts[2] - pts[0])) < 1e-9:
            return
        # Every triangle is drawn from both sides (the app adds the back face), so winding doesn't matter.
        self.groups.setdefault((color, rough), []).append(pts)

    def quad(self, color, a, b, c, d, rough=0.9, both=False):
        """a, b, c, d counter-clockwise when seen from the front."""
        self.tri(color, a, b, c, rough, both)
        self.tri(color, a, c, d, rough, both)

    def poly(self, color, points, rough=0.9, both=False):
        """A convex polygon, counter-clockwise from the front."""
        for i in range(1, len(points) - 1):
            self.tri(color, points[0], points[i], points[i + 1], rough, both)

    def box(self, color, size, center=(0, 0, 0), top=None, side=None, rough=0.9):
        sx, sy, sz = (s / 2 for s in size)
        cx, cy, cz = center
        v = [
            (cx + x * sx, cy + y * sy, cz + z * sz)
            for x, y, z in [(-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1),
                            (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]
        ]
        s = color if side is None else side
        self.quad(s, v[4], v[5], v[6], v[7], rough)  # front
        self.quad(s, v[1], v[0], v[3], v[2], rough)  # back
        self.quad(s, v[5], v[1], v[2], v[6], rough)  # right
        self.quad(s, v[0], v[4], v[7], v[3], rough)  # left
        self.quad(color if top is None else top, v[7], v[6], v[2], v[3], rough)  # top
        self.quad(s, v[0], v[1], v[5], v[4], rough)  # bottom

    def frustum(self, color, sides, r0, r1, h, y0=0.0, phase=0.0, top=None, bottom=True,
                center=(0, 0), r1z=None, r0z=None, rough=0.9, cap=True, top_shift=(0, 0)):
        """A tapered prism standing on y0: `sides` faces, radius r0 at the bottom and r1 at the top."""
        cx, cz = center
        r0z = r0 if r0z is None else r0z
        r1z = r1 if r1z is None else r1z
        lo, hi = [], []
        for i in range(sides):
            a = phase + 2 * math.pi * i / sides
            lo.append((cx + math.cos(a) * r0, y0, cz + math.sin(a) * r0z))
            hi.append((cx + top_shift[0] + math.cos(a) * r1, y0 + h, cz + top_shift[1] + math.sin(a) * r1z))
        for i in range(sides):
            j = (i + 1) % sides
            self.quad(color, lo[j], lo[i], hi[i], hi[j], rough)
        if cap and r1 > 1e-6:
            self.poly(color if top is None else top, hi[::-1], rough)
        if bottom and r0 > 1e-6:
            self.poly(color, lo, rough)
        return lo, hi

    def cone(self, color, sides, r, h, y0=0.0, phase=0.0, center=(0, 0), rough=0.9):
        cx, cz = center
        tip = (cx, y0 + h, cz)
        ring = [(cx + math.cos(phase + 2 * math.pi * i / sides) * r, y0,
                 cz + math.sin(phase + 2 * math.pi * i / sides) * r) for i in range(sides)]
        for i in range(sides):
            self.tri(color, ring[(i + 1) % sides], ring[i], tip, rough)
        self.poly(color, ring, rough)

    def gem(self, color, r, center=(0, 0, 0), stretch=1.0, rough=0.5, detail=1):
        """A small faceted ball (an octahedron split once): good for dates and pebbles."""
        verts = [np.array(v, float) for v in [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]]
        faces = [(4, 0, 2), (0, 5, 2), (5, 1, 2), (1, 4, 2), (0, 4, 3), (5, 0, 3), (1, 5, 3), (4, 1, 3)]
        tris = []
        if detail == 0:
            tris = [(verts[a], verts[b], verts[c]) for a, b, c in faces]
            faces = []
        for a, b, c in faces:
            va, vb, vc = verts[a], verts[b], verts[c]
            ab = (va + vb); ab /= np.linalg.norm(ab)
            bc = (vb + vc); bc /= np.linalg.norm(bc)
            ca = (vc + va); ca /= np.linalg.norm(ca)
            tris += [(va, ab, ca), (ab, vb, bc), (ca, bc, vc), (ab, bc, ca)]
        c = np.asarray(center, float)
        for t in tris:
            pts = [c + np.array([p[0] * r, p[1] * r * stretch, p[2] * r]) for p in t]
            self.tri(color, *pts, rough=rough)

    def blob(self, color, r, center=(0, 0, 0), flat=0.6, sides=7, rough=0.95, seed=0):
        """A low rounded lump: a squashed, slightly irregular two-ring dome (shrubs, rocks, mounds)."""
        rng = np.random.default_rng(seed)
        cx, cy, cz = center
        rings = [(0.0, 1.0), (0.45, 0.82), (0.8, 0.42)]
        pts = []
        for y, k in rings:
            ring = []
            for i in range(sides):
                a = 2 * math.pi * (i + 0.5 * (y > 0.4)) / sides
                j = 1 + rng.uniform(-0.12, 0.12)
                ring.append((cx + math.cos(a) * r * k * j, cy + y * r * flat, cz + math.sin(a) * r * k * j))
            pts.append(ring)
        top = (cx, cy + r * flat, cz)
        for lo, hi in zip(pts, pts[1:]):
            for i in range(sides):
                j = (i + 1) % sides
                self.quad(color, lo[j], lo[i], hi[i], hi[j], rough)
        for i in range(sides):
            self.tri(color, pts[-1][(i + 1) % sides], pts[-1][i], top, rough)

    # -- output -------------------------------------------------------------------------------

    def triangle_count(self) -> int:
        return sum(len(t) for t in self.groups.values())

    def bounds(self):
        allp = np.concatenate([np.stack(t).reshape(-1, 3) for t in self.groups.values()])
        return allp.min(axis=0), allp.max(axis=0)

    def write(self, path: str):
        """FAM1 format, little-endian: magic, group count, then per group: colour as 3 float32,
        roughness float32, vertex count uint32, and that many float32 xyz positions (3 per triangle)."""
        with open(path, "wb") as f:
            f.write(MAGIC)
            f.write(struct.pack("<I", len(self.groups)))
            for (color, rough), tris in sorted(self.groups.items()):
                arr = np.stack(tris).astype("<f4").reshape(-1, 3)
                f.write(struct.pack("<3f", *hexrgb(color)))
                f.write(struct.pack("<f", rough))
                f.write(struct.pack("<I", len(arr)))
                f.write(arr.tobytes())
