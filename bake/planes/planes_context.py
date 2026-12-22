"""The planes stage's world I/O (ARCH.11 S2): the paths, the kept world and the sea, built once by the stage (planes_faces_stage.run_in)
before the first fork and passed down (planes_region.run(pc, ...) -> RegionContext.pc, write_world(pc, ...)). The workers fork: nothing is pickled."""
from __future__ import annotations

import os
from dataclasses import dataclass, field


@dataclass
class WorldKeep:
    """The world's files the stage's tiles hand each other (B7), instead of writing the folder each time (planes_faces.flush_world() writes
    them once, as write_world() would have). `data` None: not keeping, the folder itself is read."""
    folder: str
    data: dict | None = None
    codec: dict = field(default_factory=dict)
    written: set = field(default_factory=set)

    def start(self):
        self.data = {}
        self.codec.clear()
        self.written.clear()

    def stop(self):
        self.data = None
        self.written.clear()


@dataclass
class PlanesContext:
    world: str
    world_out: str | None
    out: str
    mapxml: str
    keep: WorldKeep
    sea: object = None
    aprons: list = field(default_factory=list)
    hold: set = field(default_factory=set)
    regions: dict = field(default_factory=dict)
    rock_edges: dict = field(default_factory=dict)
    side_facts: dict = field(default_factory=dict)
    land_shapes: dict = field(default_factory=dict)
    footprint_cells: set = field(default_factory=set)
    vacated_cells: set = field(default_factory=set)
    waded: set = field(default_factory=set)
    abrupt_faces: dict = field(default_factory=dict)
    hill_exclusions: dict = field(default_factory=dict)
    hand_slopes: dict = field(default_factory=dict)
    canyons: list = field(default_factory=list)
    crests: list = field(default_factory=list)
    saddles: list = field(default_factory=list)
    global_planes: dict = field(default_factory=dict)
    front_stairs: dict = field(default_factory=dict)
    front_stairs_at_face: dict = field(default_factory=dict)
    waterways: list = field(default_factory=list)

    def start_keep(self):
        assert self.world_out is not None and os.path.realpath(self.world_out) == os.path.realpath(self.world)
        self.keep.start()
