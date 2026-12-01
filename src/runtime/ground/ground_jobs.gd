class_name GroundJobs
extends RefCounted

# The ground's jobs of level 0 kept off an engine race (godot#124010, CHANGELOG 2026-10-01): one lane for them, and
# their code run once on the main thread before the first of them starts.
#
# The race: GDScript caches an operator's evaluator the first time the operator runs where the compiler could not
# tell its operands' types (a Variant, an object against null, a value read out of an untyped Dictionary or Array;
# in an exported build an int divided by an int or taken modulo one, too). It writes the operands' types first and the
# function's pointer after, with no ordering, so a second thread reaching the same operator while the first is in its
# first run can read the types and call a pointer not yet written (signal 11), or take the result's type before it is
# written and get a null for an answer. Once an operator has run once, on any thread, it is never written again.
#
# The four jobs (the distant map's batch, GroundModel.batch(); the land's base, GroundRaster.build(); the mask's
# mipmaps, GroundRaster.mipmap_work(); the rooms by cell, GroundRaster.index_work()) are started together at a load,
# and a job dropped (JobQueue.bump()) runs on beside the one asked for after it. So:
#
# - guarded() wraps a job's work in the lane (in_lane()): a Mutex of this object, which the distant map makes
#   (MapHorizon.ground_jobs) and the land takes from it (WorldTerrain.configure()). No two jobs of one window run
#   GDScript at once, whatever they share and whatever branch one of them takes for the first time. Together they are
#   about 60 ms of a worker, and the distant map keeps its level until both the batch and the base are there, so one
#   after the other shows as nothing (tools/perf_probe.gd, distant_after_view_ms).
# - The lane does not reach the main thread, which runs some of the same functions while a job is at them (a base
#   worked out here, GroundRaster.Base brought up to a discovery, the index made at once, GroundModel.pose_of() for
#   another level's rooms). So guarded() runs warm() before the first job it wraps, on the main thread: every one of
#   those functions over a made-up level of a dozen rooms that takes each of their branches, so that each operator in
#   them has run before a worker and the main thread can meet in it. tests/ground_jobs_stress_smoke.gd holds both.
#
# What neither covers is said in the CHANGELOG entry: the layout's and the catalogue's own accessors, which the whole
# game shares, and a second window's lane.
#
# Threads: guarded() and warm() on the main thread; in_lane() on a worker. Nothing here keeps a static.

var _lane := Mutex.new()
## Whether warm() has run for this object's jobs.
var _warm: bool = false

## `work` as a ground job runs it: in the lane, after the ground's code has run once on this thread. Main thread.
func guarded(work: Callable) -> Callable:
	if not _warm:
		_warm = true
		GroundJobs.warm()
	return GroundJobs.in_lane.bind(_lane, work)

## The lane itself, for a test to hold (tests/ground_jobs_stress_smoke.gd).
func lane() -> Mutex:
	return _lane

## On a worker: `work` with `lane` held. No operator of its own: two jobs enter it together.
static func in_lane(lane: Mutex, work: Callable) -> Variant:
	lane.lock()
	var result: Variant = work.call()
	lane.unlock()
	return result

## Runs the code the ground's jobs share with each other and with the main thread, once, over a made-up level:
## GroundModel.batch(), GroundRaster.build() as a worker runs it (the load's offsets, Discovery mode on) and as the
## main thread does (offsets asked for, bare rows, no mipmaps), RoadFacts.offsets(), GroundRaster.mipmap_work() whole
## and by tile, and GroundRaster.index_cells(). The rooms are chosen to take each branch: of one whole cell, of a part
## of a cell, of several cells, with roads, with a road through a secret door found and not, with offsets the load
## knows, follows a secret door by, knows for another cell and does not know, outside the box, not discovered, an empty
## row; a footprint that blends and is painted, one that neither, one not drawn. Returns a hash of what was made, the
## same on every run. About 0.3 ms.
static func warm() -> int:
	var table := GroundModel.GroundTable.new()
	var rooms: Array[Array] = [
		["a", Rect2(-0.5, -0.5, 1.0, 1.0), Color(0, 0, 0, 0), 0, 0],
		["b", Rect2(0.5, -0.5, 1.0, 1.0), Color(0.3, 0, 0.3, 0), 0, 0],
		["c", Rect2(1.5, -0.5, 1.0, 1.0), Color(0.3, 0.2, 0.3, 0.2), 0, 0],
		["d", Rect2(2.5, -0.5, 1.0, 1.0), Color(0.3, 0.2, 0, 0), 1, 1],
		["e", Rect2(0.25, 0.75, 0.5, 0.5), Color(0, 0, 0, 0), 0, 0],
		["f", Rect2(-0.5, 1.5, 2.0, 2.0), Color(0, 0.3, 0, 0.3), 0, 0],
		["g", Rect2(3.5, -0.5, 1.0, 1.0), Color(0.3, 0, 0, 0), 0, 0],
		["h", Rect2(-0.5, 0.5, 1.0, 1.0), Color(0, 0.3, 0, 0), 0, 0],
		["i", Rect2(39.5, 39.5, 1.0, 1.0), Color(0, 0, 0.3, 0), 0, 0],
		["", Rect2(), Color(0, 0, 0, 0), 0, 0],
		["j", Rect2(4.5, -0.5, 1.0, 1.0), Color(0, 0, 0, 0), 0, 0],
		["k", Rect2(-0.5, -0.5, 1.0, 1.0), Color(0, 0, 0, 0), 0, 0],
		["l", Rect2(0.0, 0.5, 0.5, 0.5), Color(0, 0, 0, 0), 0, 0],
		["m", Rect2(2.5, 0.5, 1.0, 1.0), Color(0, 0, 0, 0.3), 1, 8],
	]
	var visited: Dictionary = {}
	for row: int in range(rooms.size()):
		var room: Array = rooms[row]
		var id: String = room[0]
		var rect: Rect2 = room[1]
		table.ids.append(id)
		table.rows[id] = row
		table.rects.append(rect.position)
		table.rects.append(rect.size)
		table.colours.append(Color(0.4, 0.45, 0.3 + 0.01 * row))
		table.kinds.append(row & 3)
		var road: Color = room[2]
		var secret: int = room[3]
		var secret_sides: int = room[4]
		table.roads.append(road)
		table.secret.append(secret)
		table.secret_sides.append(secret_sides)
		table.ranks.append(row)
		if id != "j":
			visited[id] = true
	table.rank_count = rooms.size()
	var secrets: Dictionary = {"m": {"south": true}, "c": {}}
	# The load's offsets: "b" known, "c" following a secret door (its snapshot), "h" known for another cell, "g" not.
	var ground := GroundModel.GroundInput.new()
	var middle := PackedByteArray([RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO])
	var none := PackedByteArray()
	var crossing := Vector2(1.5, 0.2)
	var shot: Dictionary = {"id": "c", "rect": Rect2(1.5, -0.5, 1.0, 1.0), "dims": Vector2.ONE, "near": PackedStringArray(["c", "d"]),
		"sides": [
			{"next": PackedStringArray(["b"]), "targets": PackedStringArray(["b"]), "secret": false,
				"back": PackedByteArray([RoadFacts.BACK_LEADS]), "crossing": PackedVector2Array([crossing])},
			{"next": PackedStringArray(), "targets": PackedStringArray(), "secret": false, "back": none,
				"crossing": PackedVector2Array()},
			{"next": PackedStringArray(["d"]), "targets": PackedStringArray(["d"]), "secret": true,
				"back": PackedByteArray([RoadFacts.BACK_LEADS | RoadFacts.BACK_SECRET]), "crossing": PackedVector2Array([Vector2(2.5, -0.2)])},
			{"next": PackedStringArray(["x"]), "targets": PackedStringArray(["y"]), "secret": false,
				"back": PackedByteArray([RoadFacts.BACK_LEADS]), "crossing": PackedVector2Array([Vector2(NAN, NAN)])},
		]}
	for known: String in ["b", "d", "f", "h", "m"]:
		ground.offsets[known] = middle
	ground.offsets["c"] = RoadFacts.offsets(shot)
	ground.cells["b"] = Vector2i(1, 0)
	ground.cells["c"] = Vector2i(2, 0)
	ground.cells["d"] = Vector2i(3, 0)
	ground.cells["f"] = Vector2i(1, 3)
	ground.cells["h"] = Vector2i(9, 9)
	ground.cells["m"] = Vector2i(3, 1)
	ground.sensitive["c"] = shot
	var input := GroundRaster.BaseInput.new()
	input.table = table
	input.west = -1
	input.north = 4
	input.width = 8
	input.height = 6
	input.enabled = true
	input.visited = visited
	input.secrets = secrets
	input.ground = ground
	input.feet.append({"space": &"warm_a", "cells": [Vector3i(1, 1, 0)], "rects": [Rect2(0.5, 0.5, 1.0, 1.0)], "blend": true,
		"roads": {Vector3i(1, 1, 0): Color(0.3, 0, 0, 0)},
		"drawn": true, "paint": true, "colour": Color(0.5, 0.5, 0.5), "kind": 2})
	input.feet.append({"space": &"warm_b", "cells": [Vector3i(0, 0, 0)], "rects": [Rect2(-0.5, -0.5, 0.75, 1.25)], "blend": false,
		"drawn": true, "paint": false, "colour": Color(0.5, 0.5, 0.5), "kind": 1})
	input.feet.append({"space": &"warm_c", "cells": [Vector3i(5, 0, 0)], "rects": [Rect2(4.5, -0.5, 1.0, 1.0)], "blend": false,
		"drawn": false, "paint": true, "colour": Color(0.5, 0.5, 0.5), "kind": 1})
	var built: Dictionary = GroundRaster.build(input)
	var base: GroundRaster.Base = built["base"]
	# As the main thread works a base out: the offsets asked for, some rows bare, the mode off, no mipmaps.
	var here := GroundRaster.BaseInput.new()
	here.table = table
	here.west = input.west
	here.north = input.north
	here.width = input.width
	here.height = input.height
	here.asked = GroundJobs.no_offsets
	here.mipmaps = false
	here.bare.resize(rooms.size())
	here.bare[0] = 1
	here.bare[3] = 1
	here.feet = input.feet
	var plain: GroundRaster.Base = GroundRaster.build(here)["base"]
	var origin := Vector3i(1, 0, 0)
	var found: Dictionary = GroundModel.batch(table, origin, true, visited, secrets)
	var whole: Dictionary = GroundModel.batch(table, origin, false, {}, {})
	var across: int = input.width * GroundRaster.MASK_TEXELS
	var down: int = input.height * GroundRaster.MASK_TEXELS
	var tiles: Array[Vector2i] = [Vector2i(0, 0)]
	var no_tiles: Array[Vector2i] = []
	var chain: Dictionary = GroundRaster.mipmap_work(base.mask.duplicate(), PackedByteArray(), across, down, no_tiles)
	var chain_bytes: PackedByteArray = chain["chain"]
	var again: Dictionary = GroundRaster.mipmap_work(plain.mask.duplicate(), chain_bytes, across, down, tiles)
	var cells: Array = []
	for room: Array in rooms:
		var footprint: Rect2 = room[1]
		cells.append(GroundRaster.index_cells(footprint))
	return [base.mask, base.grounds, base.roads, base.offsets, base.texels, base.left, base.sensitive, built["chain"],
		plain.mask, plain.grounds, plain.roads, plain.offsets, found["buffer"], found["digest"], found["fogged"], whole["buffer"],
		chain["chain"], again["chain"], cells, RoadFacts.offsets(shot, true, secrets), RoadFacts.offsets(shot, true, {"d": {"west": true}}),
		table.rect(1)].hash()

## warm()'s answer for a road's offsets where the main thread is asked (GroundRaster.BaseInput.asked): the middles.
static func no_offsets(_id: String, _cell: Vector2i, _widths: Color) -> PackedByteArray:
	return PackedByteArray([RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO, RoadFacts.OFFSET_ZERO])
