# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const ABOVE: int = 2

var app: Node
var failed: bool = false

func _initialize() -> void: call_deferred("run")

func cluster_rooms(catalogue: MapCatalogue) -> Dictionary[String, Array]:
	var found: Dictionary[String, Array] = {}
	var clusters: Dictionary = TypedRead.dict(catalogue.layout.buildings, "clusters")
	for key: String in clusters:
		var rooms: Array = TypedRead.arr(TypedRead.dict(clusters, key), "rooms")
		for room: Variant in rooms:
			found[str(room)] = rooms
	return found

func strip_of(rect: Rect2, side: int, depth: float) -> Rect2:
	var grown: Rect2 = rect.grow(depth)
	match side:
		0:
			return Rect2(grown.position, Vector2(depth, grown.size.y))
		1:
			return Rect2(Vector2(grown.position.x, rect.end.y), Vector2(grown.size.x, depth))
		2:
			return Rect2(Vector2(rect.end.x, grown.position.y), Vector2(depth, grown.size.y))
	return Rect2(grown.position, Vector2(grown.size.x, depth))

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(MapSource.require(), MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return
	var catalogue: MapCatalogue = app.catalogue
	check(catalogue != null, "The explorer loaded the map")
	if catalogue == null:
		end_test(1)
		return
	var layout: MapLayout = catalogue.layout
	var members: Dictionary[String, Array] = cluster_rooms(catalogue)
	var roof := MapRoof.new()
	var ids: Array = catalogue.room_table.ids()
	var asked: int = 0
	var closed: int = 0
	var inside: Array[String] = []
	for id: String in ids:
		var frame: StringName = layout.frame_of(id)
		if frame == MapLayout.WORLD or not layout.realised(id) or not members.has(id):
			continue
		var scale: float = layout.scale_of(id)
		var depth: float = MapRoof.EAVE * scale / Grid.SIZE
		roof.rooms.assign(members[id])
		var reach: Array = roof.drawn_eaves(catalogue, id, layout.cell_of(id), {})
		for side: int in range(4):
			asked += 1
			if not bool(reach[side]):
				closed += 1
				continue
			var strip: Rect2 = strip_of(layout.rect_of(id), side, depth)
			for other: String in ids:
				if other == id or members[id].has(other) or layout.frame_of(other) != frame or layout.storey_of(other) <= layout.storey_of(id):
					continue
				if layout.storey_of(other) <= layout.storey_of(id) + ABOVE and RectIndex.rects_overlap(strip, layout.rect_of(other)):
					inside.append("%s side %d under %s" % [id, side, other])
	roof.free()
	check(asked > 0, "The map has rooms drawn in a place: %d sides asked" % asked)
	check(closed > 0, "Some side of a roof is shut by a room standing over it: %d" % closed)
	check(inside.is_empty(), "No roof overhang reaches a room standing over the ground beside its house: %s" % [inside.slice(0, 8)])
	end_test(1 if failed else 0)
