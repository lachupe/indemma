# tier: map
extends "res://tests/test_support.gd"

const SideFillFixture = preload("res://tests/side_fill_fixture.gd")
const TOUR := "res://tools/perf_tour.json"
const LYING: PackedStringArray = ["The corpse of an orc is lying here.", "A wooden chest stands in the corner.",
	"A long sword lies here.", "athelas"]

var failed: bool = false

var _warm := ShaderWarmup.new()
var _held: Dictionary[String, bool] = {}
var _missing: Dictionary[String, String] = {}
var _formed: Dictionary[String, bool] = {}

func look_at(piece: GeometryInstance3D, place: String) -> void:
	for kind: Dictionary in _warm.kinds_of(piece):
		var id: String = ShaderWarmup.kind_id(kind)
		_formed[id] = true
		if not _held.has(id) and not _missing.has(id):
			_missing[id] = "%s, format %d, primitive %d, moved %d, on %s (%s) at %s" % [
				kind["m"], int(kind["f"]), int(kind["p"]), 1 if bool(kind["i"]) else 0,
				piece.name, script_of(piece), place]

func script_of(node: Node) -> String:
	while node != null:
		var script := node.get_script() as Script
		if script != null:
			return script.resource_path
		node = node.get_parent()
	return "no script"

func look_under(node: Node, place: String, see_through: bool) -> void:
	for child: Node in node.find_children("*", "GeometryInstance3D", true, false):
		var piece := child as GeometryInstance3D
		look_at(piece, place)
		if not see_through:
			continue
		var opaque: Material = Chamber.opaque_of(piece)
		if opaque == null:
			continue
		var before: Material = piece.material_override
		piece.material_override = PieceSurfaces.translucent_copy(opaque)
		look_at(piece, place + ", see-through")
		piece.material_override = before

func side_pieces(catalogue: MapCatalogue) -> void:
	var draw: SideDraw = SideFillFixture.filled(catalogue, SidePieces.of(BakedEdges.of(catalogue)))
	check(draw != null, "the baked side pieces fill")
	if draw == null:
		return
	root.add_child(draw)
	draw.follow_origin(Vector3i.ZERO)
	for tile: Vector4i in draw.fill().posed:
		draw.upload(tile)
		if draw.built.has(tile):
			look_under(draw.built[tile], "side tile %s" % tile, false)
			draw.release(tile)
	draw.queue_free()

func tour_rooms(catalogue: MapCatalogue) -> Array[String]:
	var rooms: Array[String] = []
	var tour: Dictionary = JsonFile.read(TOUR)
	var legs: Array = []
	for value: Variant in tour.values():
		if value is Array:
			legs.append_array(value as Array)
	for leg: Variant in legs:
		if not leg is Dictionary or not (leg as Dictionary).has("start"):
			continue
		var start: String = str((leg as Dictionary)["start"])
		if not catalogue.room_table.has(start):
			continue
		var near: Array[String] = [start]
		var at: int = 0
		while at < near.size() and near.size() < int((leg as Dictionary).get("rooms", 6)) * 2:
			for side: int in range(4):
				for other: String in catalogue.room_table.rooms_at(catalogue.room_table.coordinate(near[at]) + Grid.OFFSETS[side]):
					if not near.has(other):
						near.append(other)
			at += 1
		for id: String in near:
			if not rooms.has(id):
				rooms.append(id)
	return rooms

func room_pieces(catalogue: MapCatalogue, overlay: MapOverlay) -> int:
	var rooms: Array[String] = tour_rooms(catalogue)
	for id: String in rooms:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		RoomMaterials.dress(view, catalogue, overlay)
		MapProps.build(view, catalogue, overlay)
		look_under(view, "room %s" % id, true)
		root.remove_child(view)
		view.free()
	return rooms.size()

func ground_pieces() -> int:
	var view := GroundItemsView.new()
	view.loot = LootRows.new(SessionReaders.new().classifier())
	root.add_child(view)
	view.show_items(LYING)
	var icons: int = view.icons().size()
	look_under(view, "what lies on the ground", false)
	root.remove_child(view)
	view.free()
	return icons

func run() -> void:
	var path: String = real_map_path()
	if path.is_empty():
		end_test(1)
		return
	var laid: BakedMapLoad.Loaded = open_baked_map(path)
	_warm.read_kinds()
	for kind: Dictionary in _warm.drawn_kinds():
		_held[ShaderWarmup.kind_id(kind)] = true
	check(ground_pieces() > 0, "what lies on the ground shows its pictures and names")
	var lying: int = _formed.size()
	side_pieces(laid.catalogue)
	var sides: int = _formed.size() - lying
	var rooms: int = room_pieces(laid.catalogue, laid.overlay)
	print("kinds formed: %d by what lies on the ground, %d by the side pieces, %d with %d rooms of the tour, %d held" % [lying, sides, _formed.size(), rooms, _held.size()])
	check(sides > 0 and rooms > 0, "both the side pieces and rooms of the tour were looked at")
	for id: String in _missing:
		check(false, "drawn but not held: " + _missing[id])
	_warm.free()
	end_test(1 if failed else 0)
