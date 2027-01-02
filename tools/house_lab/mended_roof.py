"""A roof of one shape mended in a second material: where the patches lie and how the slope is cut for them."""
from __future__ import annotations

from typing import NamedTuple

from tools.house_lab import hull as H
from tools.house_lab import parts as P

MAINS = ("shingle", "slate", "tile")
MENDS = {name: P.COVERINGS[name].material for name in MAINS} | {"brick": "red_brick", "plank": "plank", "light_shingle": "weathered_shingle"}
SHARES = ((0.08, 0.30, 0.45, 0.75), (0.42, 0.60, 0.12, 0.36), (0.70, 0.90, 0.50, 0.80))
SECTION = (0.24, 0.58, 0.06, 0.94)
LEAST = 1e-4
JOINT, JOINT_DEEP, JOINT_MATERIAL = 0.05, 0.04, "timber"


class Piece(NamedTuple):
    poly: list
    material: str = ""
    sunk: float = 0.0


class MendedRoof:
    """Every slope has three patches at fixed shares of its length and of its way down from the ridge, the far slope mirrored, and the materials take turns.
    With `on`, the side a slope falls to, that slope alone has one wide section laid anew, from the ridge nearly to the eave. A sunk joint runs round each patch. So a house is mended alike in the room and on the land, whatever its size. The ends of a hipped roof have none."""

    def __init__(self, roof, mends: tuple[str, ...], on: str = "") -> None:
        self.roof = roof
        self.only = roof.frame.side(on) if on else None
        if self.only and self.only[0] == "u":
            raise ValueError(f"no slope of this roof falls to the {on}")
        self.materials = tuple(MENDS[name] for name in mends)
        self.ranges = {r.key: r for r in roof.ranges}

    def patches(self, source: dict) -> list[tuple[list, str]]:
        if "side" not in source:
            return []
        r, side = self.ranges[source["range"]], source["side"]
        if self.only and side != self.only[1]:
            return []
        low, high = self.roof.extent(r)
        ridge = self.roof.slopes[r.key][0]
        down = abs(float(r.v1 if side > 0 else r.v0) - ridge) + self.roof.eaves(r)[side]
        found = []
        for i, (a, b, near, far) in enumerate((SECTION,) if self.only else SHARES):
            us = sorted(low + (high - low) * (share if side < 0 else 1 - share) for share in (a, b))
            vs = sorted(ridge + side * down * share for share in (near, far))
            found.append((H.rect(*us, *vs), self.materials[(i + len(SHARES) * (side > 0)) % len(self.materials)]))
        return found

    def cut(self, source: dict, poly: list) -> list[Piece]:
        """The piece of a slope as pieces that share their edges: the covering with an empty material, the patches and their joints with their own."""
        left, made = [[self.roof.frame.uv(x, z) for x, z in poly]], []
        for patch, material in self.patches(source):
            (u0, v0), (u1, v1) = patch[0], patch[2]
            within = H.rect(u0 + JOINT, u1 - JOINT, v0 + JOINT, v1 - JOINT)
            for held in (held for part in left if solid(held := H.intersect(part, patch))):
                made += [Piece(piece, JOINT_MATERIAL, JOINT_DEEP) for piece in around(held, within)]
                made += [Piece(piece, material) for piece in [H.intersect(held, within)] if solid(piece)]
            left = [piece for part in left for piece in around(part, patch)]
        return [piece._replace(poly=[self.roof.frame.xz(u, v) for u, v in piece.poly]) for piece in [*map(Piece, left), *made]]


def around(part: list, patch: list) -> list[list]:
    if not solid(H.intersect(part, patch)):
        return [part]
    (u0, v0), (u1, v1) = patch[0], patch[2]
    band = H.clip(H.clip(part, 0.0, -1.0, v0), 0.0, 1.0, -v1)
    return [piece for piece in (H.clip(part, 0.0, 1.0, -v0), H.clip(part, 0.0, -1.0, v1), H.clip(band, 1.0, 0.0, -u0), H.clip(band, -1.0, 0.0, u1)) if solid(piece)]


def solid(poly: list) -> bool:
    return len(poly) > 2 and abs(H.area(poly)) > LEAST
