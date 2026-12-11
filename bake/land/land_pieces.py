"""Pieces of a step of the land in the bake store (FEAT.517 round 2, worker G; bake/shared/dirty.py, bake/shared/store.py, bake/shared/surface_pieces.py's
piece format): a part read back where the hash of everything it reads is unchanged. A hash of the inputs, never a tolerance: a pass on a
primed store gives the bytes a pass on an empty one gives.

The user (2026-12-05): "Transformers shall be allowed to read inputs they need and write outputs they deem as changed." / "Ok, so we always
start clean, from clean inputs."

StepPieces(step) is surface_pieces.Pieces' interface (kept, live_key, put, done) for any step, its kinds `<step>.<name>`:
  - the coarse land stage (bake.land.land_stage): step `land.<stage>.<pass>` (stage: --tile-pieces; pass `real`, or `trial-a` /
    `trial-b` for the story's trial passes without and with the shifts of one before, so the passes never take each other's pieces
    away), kind `<step>.area`, key the relief area's name (relief_land.relief_land_kept()). The stage itself is computed in every
    pass and keeps no result (ADR 0289).
  - water_verdict.sheet_beds(pieces=StepPieces(...)): its tiles as kind `<step>.sheet` (a step of its own, as the planes join's).
"""
from __future__ import annotations

import sys

import numpy as np
import PIL

from bake.shared.step_rows import FIRST_TRIAL_PASS, LATER_TRIAL_PASS, REAL_PASS


def libraries():
    return {"python": "%d.%d" % tuple(sys.version_info[:2]), "numpy": np.__version__, "pillow": PIL.__version__}


def pass_of(args):
    """Which pass of a bake this is: `real`, or the story's trial pass without (`trial-a`) or with (`trial-b`) the shifts of one before.
    Every step that runs once a pass names its pieces by it (step_of() here, solve_regions.step_of())."""
    if getattr(args, "story_shifts_only", False):
        return LATER_TRIAL_PASS if getattr(args, "story_shifts", None) else FIRST_TRIAL_PASS
    return REAL_PASS


def step_of(args):
    """The coarse land stage's step for this pass, or None (no --tile-pieces: every part computed)."""
    stage = getattr(args, "tile_pieces", None)
    return "land.%s.%s" % (stage, pass_of(args)) if stage else None


class StepPieces:
    """The pieces of one step in one Dirty: kept() reads a kind, put() buffers, done() writes and removes the parts not met this run."""

    def __init__(self, step, store=None):
        from bake.shared.dirty import Dirty
        self.step = step
        self.d = Dirty(step, [], store=store, own_line=True)
        self.read, self.live, self.asked = {}, {}, {}
        self.counts = {"read": 0, "made": 0}

    def kind(self, name):
        return "%s.%s" % (self.step, name)

    def kept(self, kind):
        if kind not in self.read:
            self.read[kind] = self.d.kept_bytes(kind)
            self.live[kind] = set()
        return self.read[kind]

    def live_key(self, kind, key):
        self.kept(kind)
        self.live[kind].add(key)

    def put(self, kind, key, data):
        self.live_key(kind, key)
        if self.read[kind].get(key) != data:
            self.d.put(kind, key, data)

    def get(self, kind, key, digest):
        """The result's bytes of the piece `key` whose inputs hash is `digest`, else None (compute it, then put_result())."""
        from bake.shared.surface_pieces import unwrap
        self.live_key(kind, key)
        self.asked[(kind, key)] = digest
        got = unwrap(self.kept(kind).get(key), digest)
        self.counts["read" if got is not None else "made"] += 1
        return got

    def put_result(self, kind, key, digest, data):
        from bake.shared.surface_pieces import wrap
        self.put(kind, key, wrap(digest, data))

    def done(self, say=None, prune=True):
        """Writes the puts; with `prune`, removes the pieces of the kinds read that no part met this run."""
        for kind, keys in sorted(self.live.items()) if prune else ():
            for key in sorted(set(self.d.held(kind)) - keys):
                self.d.remove(kind, key)
        counts = self.d.done()
        self.d.close()
        if say:
            say("  %s %s" % (self.step, self.d.line(self.counts["read"], self.counts["made"])))
            say("  pieces of %s: %d parts read back, %d made; %d changed, %d removed" % (
                self.step, self.counts["read"], self.counts["made"], counts.get("changed", 0), counts.get("removed", 0)))
        return counts


def of(args, store=None):
    """The coarse land stage's StepPieces for this pass, or None."""
    step = step_of(args)
    return StepPieces(step, store) if step else None
