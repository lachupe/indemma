class_name GroundJobs
extends RefCounted


var _lane := Mutex.new()
var _warm: bool = false

func guarded(work: Callable) -> Callable:
	if not _warm:
		_warm = true
		GroundJobs.warm()
	return GroundJobs.in_lane.bind(_lane, work)

func lane() -> Mutex:
	return _lane

static func in_lane(lane: Mutex, work: Callable) -> Variant:
	lane.lock()
	var result: Variant = work.call()
	lane.unlock()
	return result

static func warm() -> int:
	var table := GroundTable.new()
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
	var ground := GroundInput.new()
	var middle := PackedByteArray([RoadOffsets.OFFSET_ZERO, RoadOffsets.OFFSET_ZERO, RoadOffsets.OFFSET_ZERO, RoadOffsets.OFFSET_ZERO])
	var none := PackedByteArray()
	var crossing := Vector2(1.5, 0.2)
	var shot: Dictionary = {"id": "c", "rect": Rect2(1.5, -0.5, 1.0, 1.0), "dims": Vector2.ONE, "near": PackedStringArray(["c", "d"]),
		"sides": [
			{"next": PackedStringArray(["b"]), "targets": PackedStringArray(["b"]), "secret": false,
				"back": PackedByteArray([RoadOffsets.BACK_LEADS]), "crossing": PackedVector2Array([crossing])},
			{"next": PackedStringArray(), "targets": PackedStringArray(), "secret": false, "back": none,
				"crossing": PackedVector2Array()},
			{"next": PackedStringArray(["d"]), "targets": PackedStringArray(["d"]), "secret": true,
				"back": PackedByteArray([RoadOffsets.BACK_LEADS | RoadOffsets.BACK_SECRET]), "crossing": PackedVector2Array([Vector2(2.5, -0.2)])},
			{"next": PackedStringArray(["x"]), "targets": PackedStringArray(["y"]), "secret": false,
				"back": PackedByteArray([RoadOffsets.BACK_LEADS]), "crossing": PackedVector2Array([Vector2(NAN, NAN)])},
		]}
	for known: String in ["b", "d", "f", "h", "m"]:
		ground.offsets[known] = middle
	ground.offsets["c"] = RoadOffsets.offsets(shot)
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
	var found: Dictionary = GroundTable.batch(table, origin, true, visited, secrets)
	var whole: Dictionary = GroundTable.batch(table, origin, false, {}, {})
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
		chain["chain"], again["chain"], cells, RoadOffsets.offsets(shot, true, secrets), RoadOffsets.offsets(shot, true, {"d": {"west": true}}),
		table.rect(1)].hash()

static func no_offsets(_id: String, _cell: Vector2i, _widths: Color) -> PackedByteArray:
	return PackedByteArray([RoadOffsets.OFFSET_ZERO, RoadOffsets.OFFSET_ZERO, RoadOffsets.OFFSET_ZERO, RoadOffsets.OFFSET_ZERO])
