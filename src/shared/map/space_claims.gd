class_name SpaceClaims
extends RefCounted
const LapSpy_space_claims = preload("res://tools/lap_spy.gd")

# The cells and rectangles the spaces' footprints take, and what is worked out from how the spaces nest, as one state
# object (ARCH.16): MapLayout holds one (`claimed`) and SpaceNesting, LayoutPlacement and Storeys write it; the small
# questions that read it stay on MapLayout (covered(), cell_free(), nested_in() ...), and everyone else asks those.

## The cells of a frame a footprint has taken, so that two spaces never stand in one cell: {frame: {cell: space}}.
var cells: Dictionary[StringName, Dictionary] = {}
## Every space whose footprint takes a part of a cell of a frame, by cell: more than the one that claimed
## it where two footprints meet inside a cell -- a group grown half a cell into the cell of the East Road
## south of it, and the East Road drawn in the half left -- so that a click on either half finds its own
## room (spaces_over()).
var touching: Dictionary[StringName, Dictionary] = {}
## The rectangles the footprints drawn in each frame take (claim()), in the order they were claimed, each
## {"space", "rect" (in cells of the frame, round the cells' middles), "level" (the storey)}: one per footprint,
## one whole cell each for a space in its own rooms' cells. `cells` and `touching` are the cells they take
## (R5b P3, docs/current/map-layout.md, "Rooms as rectangles").
var rects: Dictionary[StringName, Array] = {}
## Each space's cells over or under its front room, where one entered by a way up or down stands, kept
## apart from `cells`: a space there is not drawn on its front room's level, and nothing of that level
## counts it as a building.
var vertical: Dictionary[StringName, Dictionary] = {}
## The holes of each frame, worked out the first time they are asked for.
var holes: Dictionary[StringName, Array] = {}

## The spaces each space holds (their `parent`), hidden ones too, in space_ids()' order, by the space; worked out
## once per layout of the spaces (`version`, and the count of spaces, which apply_spaces() changes after it bumps
## the version). What a walk down a space's nesting reads (nested_in()): LocalSpaceRoot.stands_on_land() asked
## space_ids() -- every space, sorted afresh -- for each space it went down, which made the land's mask 780 ms of
## an 860 ms step between storeys of the world.
var nested: Dictionary[StringName, Array] = {}
var nested_version: int = -1
var nested_count: int = -1

## The spaces a window drawing a frame may stand, by the rooms it must hold for each (LocalSpaces.held_spaces()): the
## frame's spaces (spaces_in()) and, down through every miniature among them, the spaces nested in it, each under its
## front room and, for a miniature, under each of its rooms, since its rooms stand in the window while its front room may
## not. `order` is where a walk down that nesting, the frame's own spaces first, meets each space, which is the order
## the window builds them in. Worked out once per frame and layout of the spaces (apply_spaces() drops it, and so does
## a new `version`): LocalSpaces.sync_spaces() walked all 946 spaces of the world's frame on every step, about 2-4 ms.
## Discovery mode changes none of it, only which of them are drawn (DiscoveryPolicy.space_streamed()), which the
## window asks of the few a step holds. {"order": {space: int}, "by_room": {room: Array of spaces}}.
var held_by: Dictionary[StringName, Dictionary] = {}
var held_by_version: int = -1

## What apply_spaces() starts from: no footprint, no hole, no vertical claim, no held spaces.
func reset() -> void:
	LapSpy_space_claims.lap("space_claims:49")
	held_by.clear()
	LapSpy_space_claims.lap("space_claims:50")
	cells.clear()
	LapSpy_space_claims.lap("space_claims:51")
	touching.clear()
	LapSpy_space_claims.lap("space_claims:52")
	rects.clear()
	LapSpy_space_claims.lap("space_claims:53")
	vertical.clear()
	LapSpy_space_claims.lap("space_claims:54")
	holes.clear()
