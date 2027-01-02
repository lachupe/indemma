"""The cave mouths' laid land read back and held (FEAT.224; split from bake/planes/mouth_land.py, which re-exports every name): each laid
mouth's footprint as mouth_seats.json `laid` gives it (laid_of(), laid_mask()), with the points at its rim (ring(), E21 rule 1), and the
guard that puts it back after every later land pass (Held)."""
from __future__ import annotations

import json
import os

import numpy as np

from bake.shared import land_mask


def ring(mask):
    """`mask` and its 4-neighbours (the points at its rim, outside it). Pure."""
    out = mask.copy()
    out[1:, :] |= mask[:-1, :]
    out[:-1, :] |= mask[1:, :]
    out[:, 1:] |= mask[:, :-1]
    out[:, :-1] |= mask[:, 1:]
    return out


def stored(land):
    """`land` as the world stores it (height_fine.bin: half floats, bake/shared/world_io.py), which --verify reads: the mouths' own checks (lay(),
    laid_check()) read the same, so a wall laid a hair over its need never rounds under it in the file (14934 N: 1.401 laid, 1.399 stored,
    the release verify of 2026-11-18). Pure."""
    return np.asarray(land).astype(np.float16)


def runs_of(mask, j0, i0):
    """A window's mask as runs [[j, i_from, i_to], ...] on the whole fine grid (i_to excluded): mouth_seats.json's `laid`."""
    out = []
    for j in range(mask.shape[0]):
        row = np.concatenate(([False], mask[j], [False]))
        d = np.diff(row.astype(np.int8))
        for a, b in zip(np.nonzero(d == 1)[0], np.nonzero(d == -1)[0]):
            out.append([int(j0 + j), int(i0 + a), int(i0 + b)])
    return out


def laid_of(path):
    """mouth_seats.json's `laid` at `path` as {(room, side letter): set of (j, i) fine points}, {} without the file (the side bake's read)."""
    from bake.planes.mouth_land import SIDES
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        doc = json.load(handle)
    out = {}
    for name, runs in (doc.get("laid") or {}).items():
        room, side = name.rsplit(":", 1)
        points = set()
        for run in runs.split():
            j, span = run.split(":")
            a, b = span.split("-")
            points.update((int(j), i) for i in range(int(a), int(b)))
        out[(room, SIDES.get(side, side))] = points
    return out


def laid_mask(world, shape):
    """Bool over the fine grid of `shape`: every laid mouth's footprint (mouth_seats.json `laid` of the world folder, a WorldFolder or its
    path): the land this stage owns, which the later passes that hold land at a floor (bake/edges/door_sites.py hold()) leave alone."""
    from bake.planes.mouth_land import SEATS
    from bake.shared.world_io import as_folder
    world = as_folder(world)
    mask = np.zeros(shape, bool)
    if not world.exists(SEATS):
        return mask
    for runs in (world.load(SEATS).get("laid") or {}).values():
        for run in runs.split():
            j, span = run.split(":")
            a, b = span.split("-")
            if 0 <= int(j) < shape[0]:
                mask[int(j), max(int(a), 0):min(int(b), shape[1])] = True
    return mask


class Held:
    """The mouths' land held through every land pass after this stage (one guard for all, FEAT.224 re-check): the laid footprints
    (laid_mask()) as they stood when made, put back after each pass (hold()), so a later pass (the closed sides' banks raised 14654 S,
    14976 S, 17693 S and 71268 W's pockets; the decks' clearance 116953 W's back wall) never undoes a mouth. The land under a deck is laid
    at the deck's clearance already (deck_ceiling()), so the decks find nothing to let down there. `restored`: {pass: points put back}. `still`:
    abrupt_face.Guard's."""

    def __init__(self, world, fine):
        self.mask = ring(laid_mask(world, fine.shape))
        self.values = fine[self.mask].copy()
        self.still = None
        self.restored = {}

    def roof(self, roof):
        """The decks' clearance as the join ends (deck_roof() of the final plates): the footprint is held under it (mouth_land.under_roof()), the
        decks' rule over a mouth's land under a bridge (116934, 118738 in the bake re-check)."""
        if self.values.size:
            from bake.planes.mouth_land import under_roof
            self.values = under_roof(self.values.astype(np.float64), roof[self.mask]).astype(self.values.dtype)

    def hold(self, fine, name):
        """Puts the footprint of `fine` (in place) back as it was made; returns and records the points a pass `name` had moved."""
        if not self.values.size:
            return 0
        moved = int((np.abs(fine[self.mask].astype(np.float64) - self.values.astype(np.float64)) > 0.01).sum())
        if moved:
            land_mask.hold_points(fine, *np.nonzero(self.mask), self.values, self.mask, self.still)
            self.restored[name] = self.restored.get(name, 0) + moved
        return moved
