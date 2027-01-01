"""A roof of one shape mended in a second material: where the patches lie and how the slope is cut for them."""
from __future__ import annotations

from tools.house_lab import hull as H
from tools.house_lab import parts as P

MAINS = ("shingle", "slate", "tile")
MENDS = {name: P.COVERINGS[name].material for name in MAINS} | {"brick": "red_brick", "plank": "plank"}
SHARES = ((0.08, 0.30, 0.45, 0.75), (0.42, 0.60, 0.12, 0.36), (0.70, 0.90, 0.50, 0.80))
LEAST = 1e-4


class MendedRoof:
    """Every slope has three patches at fixed shares of its length and of its way down from the ridge, the far slope mirrored, and the materials take turns.
    So a house is mended alike in the room and on the land, whatever its size. The ends of a hipped roof have none."""

    def __init__(self, roof, mends: tuple[str, ...]) -> None:
        self.roof = roof
        self.materials = tuple(MENDS[name] for name in mends)
        self.ranges = {r.key: r for r in roof.ranges}

    def patches(self, source: dict) -> list[tuple[list, str]]:
        if "side" not in source:
            return []
        r, side = self.ranges[source["range"]], source["side"]
        low, high = self.roof.extent(r)
        ridge = self.roof.slopes[r.key][0]
        down = abs(float(r.v1 if side > 0 else r.v0) - ridge) + self.roof.eaves(r)[side]
        found = []
        for i, (a, b, near, far) in enumerate(SHARES):
            us = sorted(low + (high - low) * (share if side < 0 else 1 - share) for share in (a, b))
            vs = sorted(ridge + side * down * share for share in (near, far))
            found.append((H.rect(*us, *vs), self.materials[(i + len(SHARES) * (side > 0)) % len(self.materials)]))
        return found

    def cut(self, source: dict, poly: list) -> list[tuple[list, str]]:
        """The piece of a slope as pieces that share their edges: the covering with an empty material, the patches with their own."""
        left, made = [[self.roof.frame.uv(x, z) for x, z in poly]], []
        for patch, material in self.patches(source):
            made += [(held, material) for part in left if solid(held := H.intersect(part, patch))]
            left = [piece for part in left for piece in around(part, patch)]
        return [([self.roof.frame.xz(u, v) for u, v in part], material) for part, material in [*((part, "") for part in left), *made]]


def around(part: list, patch: list) -> list[list]:
    if not solid(H.intersect(part, patch)):
        return [part]
    (u0, v0), (u1, v1) = patch[0], patch[2]
    band = H.clip(H.clip(part, 0.0, -1.0, v0), 0.0, 1.0, -v1)
    return [piece for piece in (H.clip(part, 0.0, 1.0, -v0), H.clip(part, 0.0, -1.0, v1), H.clip(band, 1.0, 0.0, -u0), H.clip(band, -1.0, 0.0, u1)) if solid(piece)]


def solid(poly: list) -> bool:
    return len(poly) > 2 and abs(H.area(poly)) > LEAST
