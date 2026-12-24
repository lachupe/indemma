# tier: map
extends "res://tests/test_support.gd"

# What lies on a room's floor lies on the floor as it is drawn (FIX.829, the user 2026-12-03: "loot in the room was floating
# above the ground"). The heap and the herb patch (GroundItemsView) are stood on the ground by the room's people's own query
# (GroundField.stand_y(), the fact lying_thing.height): their base, the markers' origin, within Probe.THRESHOLD of the drawn
# floor under them (tools/figures_ground_probe.gd's drawn_ground(): the TerrainSurface meshes' triangles, the land for a room
# the land holds, a deck where nearer; a cave's shell in a cave's room), in rooms of every kind the map has: fields and woods (the land's), hills (relief),
# streets, rooms indoors and caves. Rooms are picked by their terrain, spread over the map, not by name.
#
#   ./run.sh --headless --script tests/ground_items_ground_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")
const Probe = preload("res://tools/figures_ground_probe.gd")

## The kinds of floor, by the terrains that make them, and how many rooms of each.
const KINDS: Dictionary = {
	"flat land": ["FIELD"],
	"wood": ["FOREST"],
	"hills": ["HILLS", "MOUNTAINS"],
	"street": ["CITY"],
	"indoors": ["INDOORS"],
	"cave": ["CAVERN", "TUNNEL"],
}
const PER_KIND: int = 3
const ITEMS: PackedStringArray = ["a long sword", "a wooden shield", "a loaf of bread", "athelas"]

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.link.attached = false
	app.link.driving = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return
	var measured: int = 0
	for kind: String in KINDS:
		var rooms: Array[String] = rooms_of(KINDS[kind])
		check(not rooms.is_empty(), "the map has rooms of %s" % kind)
		for id: String in rooms:
			app.navigator.request_room(id, true)
			await Probe.settle(self, app)
			app.objects_view.show_items(ITEMS)
			# Twice: once as the items are shown, once more after the ground settled under them.
			for pass_index: int in range(2):
				await process_frame
			measured += measure(kind, id)
	print("ground items ground smoke: %d markers measured %s" % [measured, "FAILED" if failed else "OK"])
	check(measured >= KINDS.size() * 2, "markers were measured in every kind of room: %d" % measured)
	end_test(1 if failed else 0)

## Up to PER_KIND rooms with one of `terrains`, drawn, mapped and no deathtrap, spread over the map's rooms by id.
func rooms_of(terrains: Array) -> Array[String]:
	var catalogue: MapCatalogue = app.catalogue
	var all: Array = []
	for id: String in catalogue.rooms:
		if catalogue.field(id, "terrain", "") in terrains and catalogue.drawn(id) and catalogue.mapped(id) \
				and not MapPresentation.is_deathtrap(catalogue, id):
			all.append(id)
	all.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	var picked: Array[String] = []
	var step: int = maxi(1, all.size() / PER_KIND)
	for k: int in range(step / 2, all.size(), step):
		if picked.size() >= PER_KIND:
			break
		picked.append(all[k])
	return picked

## Both markers' bases against the drawn ground under them; the count measured.
func measure(kind: String, id: String) -> int:
	var view: GroundItemsView = app.objects_view
	var cache: Dictionary = {}
	var room: MapRoomView = app.window.view_of(id)
	var solids: Dictionary = Probe.solid_triangles(room) if room != null else {}
	var count: int = 0
	for marker: Node3D in [view.pile, view.herbs]:
		var base: Vector3 = marker.global_position
		# A cave's room: its shell is the floor drawn (FEAT.212), it has no TerrainSurface node.
		var drawn: Dictionary = shell_floor(base, cache) if room != null and CaveRoomField.of(room) != null \
			else Probe.drawn_ground(app, base, cache, solids)
		var ground: float = float(drawn["height"])
		if is_nan(ground):
			print("ground items ground smoke: %s %s (%s): %s has no drawn ground under it, not measured" % [kind, id, app.catalogue.rooms[id].get("name", ""), marker.name])
			continue
		count += 1
		var off: float = base.y - ground
		print("ground items ground smoke: %s %s (%s): %s %+.3f off the drawn ground" % [kind, id, app.catalogue.rooms[id].get("name", ""), marker.name, off])
		check(absf(off) <= Probe.THRESHOLD, "%s in %s %s (%s) lies %+.3f off the drawn ground (%s)" % [marker.name, kind, id,
			app.catalogue.rooms[id].get("name", ""), off, drawn["room"]])
	return count

## The cave shell's floor under `point` (x, z in the world): of the visible shell meshes' triangles over it (CaveShellDraw, under the
## window), the nearest the point's height from SHELL_BELOW under it to SHELL_ABOVE over it -- a ceiling stands further over.
const SHELL_BELOW: float = 2.0
const SHELL_ABOVE: float = 1.0
func shell_floor(point: Vector3, cache: Dictionary) -> Dictionary:
	var best: float = NAN
	for found: Node in app.window.find_children("*", "MeshInstance3D", true, false):
		var shown := found as MeshInstance3D
		if shown.mesh == null or not shown.is_visible_in_tree() or not "CaveShellDraw" in str(shown.get_path()):
			continue
		var key: int = shown.get_instance_id()
		if not cache.has(key):
			cache[key] = Probe.buckets(shown)
		var tris: PackedVector3Array = (cache[key] as Dictionary).get(Vector2i(floori(point.x), floori(point.z)), PackedVector3Array())
		for i: int in range(0, tris.size() - 2, 3):
			var h: float = Probe.height_in(tris[i], tris[i + 1], tris[i + 2], Vector2(point.x, point.z))
			if is_nan(h) or h < point.y - SHELL_BELOW or h > point.y + SHELL_ABOVE:
				continue
			if is_nan(best) or absf(h - point.y) < absf(best - point.y):
				best = h
	return {"height": best, "room": "cave shell"}
