"""What the planes stage's tiles are given beside the surface's inputs (ARCH.11 S2), filled once by the stage (planes_faces_stage.run_in) before the
first fork and passed down (planes_region.run(pc, ...) -> RegionContext.pc). The workers fork: nothing is pickled."""
from __future__ import annotations

from dataclasses import dataclass, field


@dataclass
class PlanesContext:
    world: str
    mapxml: str
    sea: object = None
    aprons: list = field(default_factory=list)
    hold: set = field(default_factory=set)
    regions: dict = field(default_factory=dict)
    rock_edges: dict = field(default_factory=dict)
    level_floor: set = field(default_factory=set)
    bed_half: dict = field(default_factory=dict)
    side_facts: dict = field(default_factory=dict)
    land_shapes: dict = field(default_factory=dict)
    footprint_cells: set = field(default_factory=set)
    vacated_cells: set = field(default_factory=set)
    deck_cells: set = field(default_factory=set)
    settled_cells: set = field(default_factory=set)
    waded: set = field(default_factory=set)
    abrupt_faces: dict = field(default_factory=dict)
    hill_exclusions: dict = field(default_factory=dict)
    hand_slopes: dict = field(default_factory=dict)
    rim_sides: dict = field(default_factory=dict)
    canyons: list = field(default_factory=list)
    crests: list = field(default_factory=list)
    saddles: list = field(default_factory=list)
    global_planes: dict = field(default_factory=dict)
    front_stairs: dict = field(default_factory=dict)
    front_stairs_at_face: dict = field(default_factory=dict)
    waterways: list = field(default_factory=list)
    laid_ground: dict = field(default_factory=dict)
