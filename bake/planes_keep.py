#!/usr/bin/env python3
"""The planes tiles' outcomes kept, and replayed where a hand height edit touches nothing (FEAT.163 step 3).

A release's planes stage (tools/planes_faces_stage.py) solves its tiles in order, each on the land the tiles before it left, and
commits each outcome (planes_region.run_region()'s report and result) into the world. An outcome names its reaches and steps by its
own numbers; the commit gives them their ids in water.json (planes_faces._write_world(): `base + n`), so an outcome committed again
on a world whose earlier tiles added more or fewer reaches is numbered as it would be there.

With `keep` the stage writes every solved tile's outcome to KEEP/tile_X0_X1_Y0_Y1.pkl (by its cells, not its index). With `source`
(the previous bake's KEEP, checked by world_bake.py against that bake's heights.json, basis.json) and `touched` (the area the hand's
height edit touched, the rectangles bake/touched.py makes, written by the surface: --touched FILE), a tile whose cells meet no
touched rectangle is not solved: its kept outcome is committed in its place, in tile order. Everything after the tiles (the massifs,
the word cliffs, the join, the contract, the face kinds) runs again on the world so made.
"""
from __future__ import annotations

import json
import os
import pickle


PLANES_FILE = "room_planes.json"       # {room: [h, gx, gy]}: room_planes.solve()'s planes of the bake that kept the tiles


def _name(cells):
    return "tile_%d_%d_%d_%d.pkl" % tuple(int(v) for v in cells)


class Keep:
    """The stage's keep: `cells` the tiles' cells in tile order; `box` world.json's box. replay(k) the kept outcome of tile k or None
    (solve it); save(k, outcome) after a tile is solved."""

    def __init__(self, keep, source, touched_file, cells, box, say=print, planes=None, cores=None):
        self.keep, self.source, self.cells = keep, source, [tuple(c) for c in cells]
        self.replayed = set()
        self.land_moved = set()          # tiles outside the touched area whose land moved: solved again (replay())
        self.reuse = set()
        old_planes = self._read_planes(source) if source else None
        if keep:
            os.makedirs(keep, exist_ok=True)
            if planes is not None:
                self._write_planes(planes)
        if not (keep and source and touched_file and os.path.exists(touched_file)):
            if keep:
                say("planes and faces: every tile solved, each kept in %s" % keep)
            return
        from bake import touched
        with open(touched_file) as handle:
            doc = json.load(handle)
        rects = [tuple(r) for r in doc["rects"]]
        if planes is not None:
            # FEAT.223 J5: a tile under a room plane that moved is solved again (its pc.global_planes are not the kept tile's)
            if old_planes is None:
                say("planes and faces: no kept room planes in %s; every tile is solved" % source)
                return
            moved = touched.moved_planes(old_planes, self._plain(planes))
            extra, missing = touched.plane_rects(moved, cores or {})
            if missing:
                say("planes and faces: %d rooms with a moved plane have no core (%s...); every tile is solved" % (len(missing), missing[0]))
                return
            if extra:
                rects += extra
                doc["rects"] = [list(r) for r in rects]
                tmp = touched_file + ".part"
                with open(tmp, "w") as handle:
                    json.dump(doc, handle)
                os.replace(tmp, touched_file)
            say("planes and faces: %d room planes moved by 1e-4 or more, in the touched area" % len(moved))
        hit = set(touched.planes_tiles(rects, self.cells, box))
        self.reuse = {k for k in range(len(self.cells)) if k not in hit and os.path.exists(os.path.join(source, _name(self.cells[k])))}
        say("planes and faces: %d of %d tiles meet the area the hand's height edit touched (%d rectangles) and are solved again; %d "
            "replayed from the previous bake" % (len(self.cells) - len(self.reuse), len(self.cells), len(rects), len(self.reuse)))

    @staticmethod
    def _plain(planes):
        return {str(k): [float(v) for v in p] for k, p in planes.items()}

    @staticmethod
    def _read_planes(folder):
        try:
            with open(os.path.join(folder, PLANES_FILE)) as handle:
                return json.load(handle)
        except (OSError, ValueError):
            return None

    def _write_planes(self, planes):
        """The room planes of this solve, kept beside the tiles (sealed with them: basis.json of the folder) for the next bake to tell which moved."""
        path = os.path.join(self.keep, PLANES_FILE)
        with open(path + ".part", "w") as handle:
            json.dump(self._plain(planes), handle)
        os.replace(path + ".part", path)

    def replay(self, k, land=None):
        """The kept outcome of tile k, or None (solve it). `land` (bake-speed 4a): the key of the land the tile's window reads as the world
        stands now (planes_faces_stage land_key()); a kept outcome is replayed only where it was solved on the same land, so a change that
        reaches past the touched rectangles (a ridge's chain, a river's course) is solved again, never replayed onto other land."""
        if k not in self.reuse:
            return None
        try:
            with open(os.path.join(self.source, _name(self.cells[k])), "rb") as handle:
                kept = pickle.load(handle)
        except (OSError, EOFError, pickle.UnpicklingError, ValueError):
            return None
        kind, rep, res = kept[:3]
        if land is not None and (len(kept) < 4 or kept[3] != land):
            self.land_moved.add(k)
            return None
        self.replayed.add(k)
        if os.path.realpath(self.source) != os.path.realpath(self.keep):
            self._write(k, kind, rep, res, land)
        return kind, rep, res, None

    def save(self, k, outcome, land=None):
        """Tile k solved here (`outcome` solve()'s, before its commit) on the land keyed `land`: kept for the next bake."""
        if self.keep and outcome[0] == "solved":
            self._write(k, outcome[0], outcome[1], outcome[2], land)

    def _write(self, k, kind, rep, res, land=None):
        path = os.path.join(self.keep, _name(self.cells[k]))
        with open(path + ".part", "wb") as handle:
            pickle.dump((kind, rep, res, land), handle, protocol=pickle.HIGHEST_PROTOCOL)
        os.replace(path + ".part", path)
