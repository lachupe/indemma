# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const ReadonlyWorld = preload("res://tests/readonly_world.gd")
const MapSource = preload("res://tests/map_source.gd")

const CASES: Array = [["12826", ["west"]], ["38154", ["south"]], ["12833", ["west", "east"]], ["98125", ["west", "east"]], ["96425", ["north", "south"]]]
const DIRS: Dictionary = {"west": Vector3(-1, 0, 0), "east": Vector3(1, 0, 0), "north": Vector3(0, 0, -1), "south": Vector3(0, 0, 1)}
const HEIGHTS: Array[float] = [0.1, 0.5, 0.95]
const ACROSS: Array[float] = [-1.0, -0.5, 0.0, 0.5, 1.0]

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var laid: BakedMapLoad.Loaded = ReadonlyWorld.laid(MapSource.require())
	check(laid.error.is_empty(), "The map is laid out: " + laid.error)
	var map: MapCatalogue = laid.catalogue
	var layout: MapLayout = map.layout
	for id: String in ["12832", "12833", "12834", "12826", "12637"]:
		if map.room_table.has(id):
			var frame: StringName = layout.frame_of(id)
			print("CENSUS floors %s frame %s floor_in_frame %.3f world_floor %.3f storey %s" % [id, frame, SpaceRead.floor_in_frame(layout, id, frame), SpaceRead.world_floor(layout, id), layout.storey_of(id)])
	for case: Array in CASES:
		var id: String = case[0]
		if map.room_table.has(id):
			one(map, laid.overlay, id, case[1])
	end_test(0)

func one(map: MapCatalogue, overlay: MapOverlay, id: String, sides: Array) -> void:
	var layout: MapLayout = map.layout
	var deck_room: String = BridgeFace.deck_room_over(map, id)
	print("CENSUS %s deck_room '%s'" % [id, deck_room])
	if deck_room.is_empty():
		return
	var frame: StringName = layout.frame_of(id)
	var sill: float = SpaceRead.floor_in_frame(layout, id, frame) - SpaceRead.floor_in_frame(layout, deck_room, frame)
	print("CENSUS %s floor_in_frame %.3f deck floor %.3f sill (player's floor over deck's) %.3f; deck room exits %s; waterfront_deck %s; deck_arch %.2f" % [id,
		SpaceRead.floor_in_frame(layout, id, frame), SpaceRead.floor_in_frame(layout, deck_room, frame), sill, map.room_table.exits(deck_room).keys(),
		BakedRooms.record(map, deck_room, "waterfront_deck"), layout.ground.deck_arch(deck_room)])
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, deck_room)
	var decks: Array[Node] = view.find_children("bridge*", "Node3D", true, false)
	var names: Array[String] = []
	for node: Node in decks:
		names.append(str(node.name))
	print("CENSUS %s drawn nodes named bridge*: %s; view.bridge %s" % [id, names, view.bridge])
	for node: Node in decks:
		var deck := node as Node3D
		var alongx: Vector3 = deck.global_transform.basis.x.normalized()
		print("CENSUS %s deck node %s at %s: its +X end is world '%s', -X end '%s'" % [id, deck.name, deck.global_transform.origin, name_of(alongx), name_of(-alongx)])
	var meshes: Array[MeshInstance3D] = []
	for node: Node in decks:
		for piece: Node in node.find_children("*", "MeshInstance3D", true, false):
			if (piece as MeshInstance3D).mesh != null:
				meshes.append(piece as MeshInstance3D)
	print("CENSUS %s drawn deck meshes: %d" % [id, meshes.size()])
	var centre: Vector3 = (decks[0] as Node3D).global_transform.origin if not decks.is_empty() else Vector3.ZERO
	var ends: Array[String] = ["north", "south", "east", "west"]
	for side: String in ends:
		var dir: Vector3 = DIRS[side]
		var perp := Vector3(dir.z, 0.0, dir.x)
		for h: float in HEIGHTS:
			var row: Array[String] = []
			var best: float = INF
			for across: float in ACROSS:
				var from: Vector3 = centre + Vector3(0.0, sill + h * 1.9, 0.0) + perp * across * 0.8
				var depth: float = closed_in(meshes, from, dir)
				best = minf(best, depth)
				row.append("%.2f" % depth)
			print("CENSUS %s side %s%s height %.2f over the player's floor: closed in from the room edge, across -0.8..0.8: %s; way closed %.2f" % [id, side, " (LISTED)" if side in sides else "", h * 1.9, row, best])
	view.free()

func closed_in(meshes: Array[MeshInstance3D], from: Vector3, dir: Vector3) -> float:
	var half: float = ObjectBridges.DECK_LENGTH * 0.5
	var found: float = 0.0
	for piece: MeshInstance3D in meshes:
		var into: Transform3D = piece.global_transform.affine_inverse()
		var hit: Dictionary = GpuReadback.triangles(piece.mesh).intersect_segment(into * from, into * (from + dir * half))
		if not hit.is_empty():
			var at: Vector3 = piece.global_transform * (hit["position"] as Vector3)
			found = maxf(found, half - (at - from).dot(dir))
	return found

static func name_of(v: Vector3) -> String:
	if absf(v.x) >= absf(v.z):
		return "east" if v.x > 0.0 else "west"
	return "south" if v.z > 0.0 else "north"
