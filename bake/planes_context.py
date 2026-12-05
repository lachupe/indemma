"""The planes stage's world I/O (ARCH.11 S2): the paths, the kept world and the sea, built once by the stage (planes_faces_stage.run_in)
before the first fork and passed down (run_region(pc, ...) -> RegionContext.pc, write_world(pc, ...)). The workers fork: nothing is pickled."""
from __future__ import annotations

import os
from dataclasses import dataclass, field


@dataclass
class WorldKeep:
    """The world's files the stage's tiles hand each other (B7), instead of writing the folder each time (planes_faces.flush_world() writes
    them once, as write_world() would have). `data` None: not keeping, the folder itself is read."""
    folder: str                                         # the world folder read (and, when flushed, written)
    data: dict | None = None                            # {file name: bytes (uncompressed), str (JSON text), ndarray or dict (live)}
    codec: dict = field(default_factory=dict)           # {file name: "zlib" | "zstd"}, how flush_world() compresses a kept binary file
    written: set = field(default_factory=set)           # the kept files written since start() (a live one read and never written stays on disk)

    def start(self):
        self.data = {}
        self.codec.clear()
        self.written.clear()

    def stop(self):
        self.data = None
        self.written.clear()


@dataclass
class PlanesContext:
    world: str                                          # the world folder the tiles read today's world from
    world_out: str | None                               # the folder write_world() rewrites in place (None: out/world_<name>)
    out: str                                            # the stage's scratch folder
    mapxml: str                                         # the map (world_bake.py --map)
    keep: WorldKeep
    sea: object = None                                  # the bake's sea mask (texels of classes.bin, 4 x 4 points each); (1, 1) when none
    aprons: list = field(default_factory=list)          # the open sides' aprons [(j0, j1, i0, i1, mask)]
    # the stage's facts (S3), built by run_in before the tiles fork; the sets stay plain `set`s (their iteration order reaches the bytes)
    hold: set = field(default_factory=set)              # rooms held at the bake's floor and tilt (the hand's height statements name them)
    regions: dict = field(default_factory=dict)         # the stage's tiles: "T000" -> {"cells": (x0, x1, y0, y1)}
    rock_edges: dict = field(default_factory=dict)      # room id -> {"sheer": compass word or "", "gentle": compass word or ""}
    side_facts: dict = field(default_factory=dict)      # room id -> {letter: fact}; empty changes nothing
    land_shapes: dict = field(default_factory=dict)     # the catalogue's trenches, ledges and corners: room id -> [shape]
    footprint_cells: set = field(default_factory=set)   # the world's cells (x, y) of the spaces' footprints, held at their laid level
    vacated_cells: set = field(default_factory=set)     # the cells (x, y) the rooms of the spaces left (FIX.442, heights.json `vacated`): plain land, held
    waded: set = field(default_factory=set)             # the rooms of open water waded, not swum (their bed carved WADE_DEPTH deep)
    abrupt_faces: dict = field(default_factory=dict)    # frozenset({a, b}) -> owner of every abrupt face (bake/abrupt_face.py faces_of())
    canyons: list = field(default_factory=list)         # the canyon bodies (landform_field.Land.canyons): bake/canyon_planes.py draws their walls
    crests: list = field(default_factory=list)          # the crests (landform_field.Land.crests): bake/crest_planes.py sharpens their sides
    saddles: list = field(default_factory=list)         # the pass tops (landform_field.Land.saddles): one crest crossing each
    global_planes: dict = field(default_factory=dict)   # rid -> (f, gx, gy) of the whole map's plane solve (tools/room_planes.py)
    front_stairs: dict = field(default_factory=dict)    # rid -> [(x0, y0, x1, y1)]: what its front stairs stand on (way_records.front_stair_boxes())

    def start_keep(self):
        assert self.world_out is not None and os.path.realpath(self.world_out) == os.path.realpath(self.world)
        self.keep.start()
