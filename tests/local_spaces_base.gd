extends "res://tests/test_support.gd"

# What the two halves of the local spaces' test share (tests/local_spaces_synthetic_smoke.gd, on made-up maps, and
# tests/local_spaces_smoke.gd, on the real map; one test until 2026-10-15, FEAT.37): the check, the old formulas of the
# grid the layout must agree with where no space is defined, the identity over a list of rooms, the waits, and a lap
# timer printing each phase's seconds ("  <phase>: N s") so that the slow parts show. Never run itself.

var failed: bool = false
var app: Node3D
## Files the test wrote, removed at the end.
var scratch: Array[String] = []

func _initialize() -> void: call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failed = true
		push_error(message)

## Whether the window built none of the rooms of the space `root` draws (a portal: its model alone). R5b removed
## LocalSpaceRoot.views, which these checks read and which was always empty.
func none_built(window: MapWindow, root: LocalSpaceRoot) -> bool:
	return SpaceRead.members_of(window.catalogue.layout, root.space).all(func(id: String) -> bool: return not window.views.has(id))

func add_room(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary = {}) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FIELD"]}, "exits": built})

## Where MapWindow.center() put a room before the layout: its cell less the window's origin, a
## room's size to a cell and a level's height to a level.
static func old_center(map: MapCatalogue, id: String, origin: Vector3i) -> Vector3:
	var cell: Vector3i = map.coordinate(id) - origin
	return Vector3(cell.x * Grid.SIZE, cell.z * Grid.LEVEL_HEIGHT, -cell.y * Grid.SIZE)

## What the explorer's room_at_screen() made of a point on the floor before the layout: the cell
## under it on the level given, and the current room first among rooms sharing that cell.
static func old_pick(map: MapCatalogue, hit: Vector3, origin: Vector3i, level: int, current: String) -> String:
	var cell := Vector3i(floori(hit.x / Grid.SIZE + 0.5) + origin.x, floori(-hit.z / Grid.SIZE + 0.5) + origin.y, level)
	var candidates: Array = map.room_table.rooms_at(cell)
	if current in candidates: return current
	return str(candidates[0]) if not candidates.is_empty() else ""

## The explorer's can_animate() before the layout.
static func old_can_animate(map: MapCatalogue, from: String, to: String) -> bool:
	for side: int in range(4):
		var direction: String = Grid.SIDES[side]
		if not to in map.room_table.leads(from, direction): continue
		var flags: Array = map.room_table.exit_of(from, direction)["flags"]
		if "SPECIAL" in flags or "RANDOM" in flags or "FALL" in flags: return false
		if map.coordinate(to) - map.coordinate(from) == Grid.OFFSETS[side]:
			return true
	return false

## Every identity the layout promises, for these rooms of `map`. A mismatch is reported once per
## kind, with how many rooms it hit and the first of them, so a whole map does not report one line
## per room.
func identity(map: MapCatalogue, ids: Array, label: String) -> void:
	var layout: MapLayout = map.layout
	var wrong: Dictionary[String, int] = {}
	var first: Dictionary[String, String] = {}
	var note := func(kind: String, id: String) -> void:
		wrong[kind] = int(wrong.get(kind, 0)) + 1
		if not first.has(kind): first[kind] = id
	for id: String in ids:
		var cell: Vector3i = map.coordinate(id)
		if layout.frame_of(id) != MapLayout.WORLD: note.call("frame_of", id)
		if layout.cell_of(id) != cell: note.call("cell_of", id)
		if layout.local_position(id) != Vector3(cell): note.call("local_position", id)
		if RectIndex.level_of(layout, id) != cell.z: note.call("level_of", id)
		for side: int in range(4):
			var grid: Array = map.room_table.rooms_at(cell + Grid.OFFSETS[side])
			var found: Array = layout.beside(id, side)
			if found != grid or (not grid.is_empty() and not is_same(found, grid)): note.call("beside", id)
		if RectIndex.above(layout, id) != map.room_table.rooms_at(cell + Vector3i(0, 0, 1)): note.call("above", id)
		if RectIndex.below(layout, id) != map.room_table.rooms_at(cell + Vector3i(0, 0, -1)): note.call("below", id)
		if layout.rooms_at(MapLayout.WORLD, cell) != map.room_table.rooms_at(cell): note.call("rooms_at", id)
		if not layout.rooms_at(&"elsewhere", cell).is_empty(): note.call("rooms_at another frame", id)
		for origin: Vector3i in [Vector3i.ZERO, cell, Vector3i(-7, 12, 1)]:
			if RectIndex.room_transform(layout, id, MapLayout.WORLD, origin) != Transform3D(Basis.IDENTITY, old_center(map, id, origin)):
				note.call("room_transform", id)
		if RectIndex.room_transform(layout, id) != Transform3D(Basis.IDENTITY, old_center(map, id, Vector3i.ZERO)):
			note.call("room_transform from the grid's zero", id)
		# Every exit, walked or not, and every side against every room it leads to.
		for direction: String in map.room_table.exits(id):
			for to: String in map.room_table.leads(id, direction):
				if not RectIndex.crossing(layout, id, to).is_empty(): note.call("crossing", id)
				for side: int in range(4):
					if RectIndex.adjacent(layout, id, to, side) != (map.coordinate(to) - cell == Grid.OFFSETS[side]):
						note.call("adjacent", id)
	for kind: String in wrong:
		check(false, "%s: %s differs from the grid for %d rooms, first %s" % [label, kind, wrong[kind], first[kind]])
	check(layout.frame_transform(MapLayout.WORLD) == Transform3D.IDENTITY, label + ": the world is placed at identity")
	check(RectIndex.spaces_in(layout, MapLayout.WORLD).is_empty(), label + ": no local spaces stand in the world")

## Points all over a room's cell and just past its edges, on the floor of its level with the small
## error a camera ray leaves, picked through the layout and by the old formula.
func pick_agrees(map: MapCatalogue, id: String, origin: Vector3i, prefer: String) -> bool:
	var centre: Vector3 = old_center(map, id, origin)
	var level: int = map.coordinate(id).z
	for dx: float in [-8.2, -8.0, -7.9, -3.0, 0.0, 2.5, 7.99, 8.0, 8.3, 23.9]:
		for dz: float in [-8.1, -8.0, -5.0, 0.0, 4.0, 7.95, 8.0, 8.2]:
			for error: float in [0.0, 0.0004, -0.0003]:
				var hit: Vector3 = centre + Vector3(dx, error, dz)
				if RectIndex.pick(map.layout, MapLayout.WORLD, hit, origin, prefer) != old_pick(map, hit, origin, level, prefer):
					return false
	return true

func settle_scene() -> void:
	if await await_frames_until(func() -> bool: return app.window.drawn_whole()):
		return
	check(false, "The window settled")

## Waits for the body to finish the step it is walking.
func walked() -> void:
	for wait: int in range(100):
		if not app.actor.moving(): return
		await create_timer(0.05).timeout
	check(false, "The body finished its step")

## The seconds since the last lap (or the start), printed as "  <phase>: N s".
var lap_at: int = Time.get_ticks_msec()
func lap(phase: String) -> void:
	var now: int = Time.get_ticks_msec()
	print("  %s: %.1f s" % [phase, (now - lap_at) / 1000.0])
	lap_at = now

## How many lines two texts differ in, counted over the longer.
static func differing_lines(a: String, b: String) -> int:
	var first: PackedStringArray = a.split("\n")
	var second: PackedStringArray = b.split("\n")
	var count: int = 0
	var i: int = 0
	var j: int = 0
	# Lines are only ever added, removed or changed one at a time here: walk both, skipping one.
	while i < first.size() or j < second.size():
		if i < first.size() and j < second.size() and first[i] == second[j]:
			i += 1
			j += 1
			continue
		count += 1
		if first.size() - i > second.size() - j:
			i += 1
		elif second.size() - j > first.size() - i:
			j += 1
		else:
			i += 1
			j += 1
	return count

