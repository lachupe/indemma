# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const APART: float = 0.02
const HOUSES_TRIED: int = 12

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return
	var starts: Array[String] = start_rooms()
	check(starts.size() == 3, "The map has start rooms at storey 0, above it and below it: %s" % [starts])
	if starts.size() == 3:
		var houses: Array[String] = foundation_rooms()
		var level: Dictionary[String, PackedFloat32Array] = await drawn_from(starts[0], houses)
		for kind: String in ["knob", "water", "ring", "house", "shaft"]:
			check(level.keys().any(func(key: String) -> bool: return key.begins_with(kind + " ")), "Something of the kind '%s' is drawn" % kind)
		for start: String in [starts[1], starts[2]]:
			compare(level, await drawn_from(start, houses), app.catalogue.room_table.coordinate(start).z)
	if not failed:
		print("PASS: entrances, houses and shafts stand at the same heights whatever storey the start room has")
	end_test(1 if failed else 0)

func start_rooms() -> Array[String]:
	var layout: MapLayout = app.catalogue.layout
	var found: Dictionary[int, String] = {}
	var off_level: int = 0
	var placed: int = 0
	for id: String in app.catalogue.room_table.ids():
		if not app.catalogue.placed(id):
			continue
		var storey: int = app.catalogue.room_table.coordinate(id).z
		placed += 1
		off_level += int(storey != 0)
		if layout.frame_of(id) == MapLayout.WORLD and not found.has(storey):
			found[storey] = id
	print("Start rooms off storey 0: %d of %d" % [off_level, placed])
	var chosen: Array[String] = []
	for wanted: Array in [[0], [2, 1], [-2, -1]]:
		for storey: int in wanted:
			if found.has(storey):
				chosen.append(found[storey])
				break
	return chosen

func foundation_rooms() -> Array[String]:
	var rooms: Array[String] = []
	var clusters: Dictionary = TypedRead.dict(app.catalogue.layout.buildings, "clusters")
	for key: String in clusters:
		var cluster: Dictionary = app.window.buildings.building(key)
		if TypedRead.flag(TypedRead.dict(TypedRead.dict(cluster, "roof"), "house"), "masonry_foundation"):
			var inside: Array = TypedRead.arr(cluster, "rooms")
			if inside.size() == 1 and app.catalogue.placed(str(inside[0])) and app.catalogue.layout.frame_of(str(inside[0])) == MapLayout.WORLD:
				rooms.append(str(inside[0]))
	print("Houses of one room with a masonry foundation: %d" % rooms.size())
	return rooms

func drawn_from(start: String, houses: Array[String]) -> Dictionary[String, PackedFloat32Array]:
	app.window.configure(app.catalogue, app.overlay, start)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	var drawn: Dictionary[String, PackedFloat32Array] = {}
	entrances(drawn)
	shafts(drawn)
	for room: String in houses.slice(0, HOUSES_TRIED):
		app.navigator.request_room(room, true)
		await await_frames_until(func() -> bool: return app.window.drawn_whole())
		var key: String = app.window.buildings.key_held(room)
		var roof := app.window.roofing.roofs.get(key) as MapRoof
		if roof != null:
			drawn["house %s" % room] = heights(roof.pieces)
	return drawn

func entrances(drawn: Dictionary[String, PackedFloat32Array]) -> void:
	for space: StringName in RectIndex.spaces_in(app.catalogue.layout, MapLayout.WORLD):
		var model := LocalSpaceRoot.new()
		app.window.add_child(model)
		model.configure(app.catalogue, app.window.overlay, space, app.window.buildings, app.window.origin, MapLayout.WORLD)
		var icon: PortalIcon = model.icon
		if icon != null and not icon.pieces.is_empty():
			var kind: String = "other"
			if icon.has_meta(StoneRing.META):
				kind = "ring"
			elif icon.has_meta(CaveMouth.WATER):
				kind = "water"
			elif icon.has_meta(CaveMouth.KNOB):
				kind = "knob"
			drawn["%s %s" % [kind, space]] = heights(icon.pieces)
		app.window.remove_child(model)
		model.free()

func shafts(drawn: Dictionary[String, PackedFloat32Array]) -> void:
	var layout: MapLayout = app.catalogue.layout
	var frames: Array[StringName] = [MapLayout.WORLD]
	frames.append_array(RectIndex.spaces_in(layout, MapLayout.WORLD))
	for frame: StringName in frames:
		var ends: Dictionary[Vector2i, Vector2] = ShaftBottom.shaft_ends(layout, frame)
		if ends.is_empty():
			continue
		var bottom := ShaftBottom.new()
		app.window.add_child(bottom)
		bottom.build(layout, frame, ends, app.window.origin)
		var made: Array[MeshInstance3D] = []
		made.assign(bottom.get_children())
		drawn["shaft %s" % frame] = heights(made)
		app.window.remove_child(bottom)
		bottom.free()

static func heights(pieces: Array[MeshInstance3D]) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	for piece: MeshInstance3D in pieces:
		var box: AABB = piece.global_transform * piece.get_aabb()
		found.append(box.position.y)
		found.append(box.end.y)
	return found

func compare(level: Dictionary[String, PackedFloat32Array], other: Dictionary[String, PackedFloat32Array], storey: int) -> void:
	var seen: Dictionary[String, int] = {}
	var apart: Dictionary[String, int] = {}
	var worst: Dictionary[String, Array] = {}
	for key: String in level:
		var kind: String = key.get_slice(" ", 0)
		seen[kind] = seen.get(kind, 0) + 1
		var here: PackedFloat32Array = level[key]
		var there: PackedFloat32Array = other.get(key, PackedFloat32Array())
		var off: float = INF if here.size() != there.size() else 0.0
		for i: int in range(mini(here.size(), there.size())):
			if absf(there[i] - here[i]) > absf(off):
				off = there[i] - here[i]
		if absf(off) <= APART:
			continue
		apart[kind] = apart.get(kind, 0) + 1
		if not worst.has(kind) or absf(off) > absf(float(worst[kind][1])):
			worst[kind] = [key, off, here, there]
	for kind: String in seen:
		var example: Array = worst.get(kind, [])
		if not example.is_empty():
			print("Storey %d, %s: from storey 0 %s, from this start %s" % [storey, example[0], example[2].slice(0, 4), example[3].slice(0, 4)])
		check(apart.get(kind, 0) == 0, "Started at storey %d, the %d of the kind '%s' stand as from storey 0: %d apart, the worst by %.2f" % [
			storey, seen[kind], kind, apart.get(kind, 0), float(example[1]) if not example.is_empty() else 0.0])
