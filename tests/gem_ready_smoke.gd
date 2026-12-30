# tier: map
extends "res://tests/test_support.gd"
## FIX.1705: the room ladder stands a drawn gem room without doing all its cold work in one piece: no call of it makes more than one
## model's mesh or reads more than one surface's mean colour.

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const GEMS_STAGE: String = "room.gems"

var failed: bool = false
var window: MapWindow

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map: MapCatalogue = load_real_map()
	if map == null:
		return
	if map.layout == null:
		map.layout = MapLayout.new(map)
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	var document: Variant = WorldPack.read(MapBake.in_map(map, "surface.json"))
	surface.read_sockets((document as Dictionary).get("sockets") if document is Dictionary else null)
	map.layout.ground.land.surface = surface
	window = MapWindow.new()
	window.catalogue = map
	window.overlay = MapOverlay.new()
	var carriers: int = 0
	var cold: int = 0
	for row: Dictionary in surface.sockets:
		var id: String = GemStand.carrier(row)
		if not GemStand.pictured(row) or not map.room_table.has(id):
			continue
		carriers += 1
		cold += stand_one(row, id)
	check(carriers > 0, "the world has a drawn gem room")
	check(cold > 0, "at least one gem room was built from cold (%d units)" % cold)
	window.free()
	end_test(1 if failed else 0)

func stand_one(row: Dictionary, id: String) -> int:
	var pieces: Array[String] = [GemStand.piece_of(row)]
	for part: Variant in (row.get("parts", []) as Array) + (row.get("plug", []) as Array) + (row.get("leaves", []) as Array):
		pieces.append(str((part as Dictionary).get("piece", "")))
	var view: MapRoomView = window.make_view(id, window.catalogue.layout.frame_of(id))
	view.id = id
	window.remove_child(view)
	root.add_child(view)
	var ladder: RoomLadder = window.ladder
	window.set_rung(view, RoomRung.SHELL)
	ladder.add_props(view)
	var before: Dictionary[String, bool] = made(pieces)
	var total: int = 0
	var most: int = 0
	var calls: int = 0
	var longest_cold: int = 0
	var standing: int = 0
	while view.rung == RoomRung.SHELL and calls < 200:
		ladder.drain_faces()
		CaveWebSeats.finish_all(window.catalogue)
		window.plans.finish_all()
		var stood: bool = view.get_node_or_null(GemStand.NODE_NAME) != null
		var started: int = Time.get_ticks_usec()
		ladder.props_step(false)
		var spent: int = Time.get_ticks_usec() - started
		calls += 1
		var after: Dictionary[String, bool] = made(pieces)
		var fresh: int = after.size() - before.size()
		if fresh > 0:
			longest_cold = maxi(longest_cold, spent)
		if not stood and view.get_node_or_null(GemStand.NODE_NAME) != null:
			standing = spent
		most = maxi(most, fresh)
		total += fresh
		before = after
	print("gem %s room %s: %d calls, %d cold units, %d at most in one call, longest cold call %.1f ms, standing call %.1f ms" % [row.get("id", ""), id, calls, total, most, longest_cold / 1000.0, standing / 1000.0])
	check(most <= 1, "gem %s: one call does one cold unit (%d in one)" % [row.get("id", ""), most])
	check(view.rung == RoomRung.PROPS, "gem %s: the room gets its props" % row.get("id", ""))
	window.plans.forget(view)
	view.free()
	return total

func made(pieces: Array[String]) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	for piece: String in pieces:
		if piece.is_empty() or not NatureMeshes.cached(piece):
			continue
		found[piece] = true
		var mesh: Mesh = NatureMeshes.mesh(piece)
		for surface: int in range(mesh.get_surface_count()):
			if mesh.has_meta("mean_colour_%d" % surface):
				found["%s/%d" % [piece, surface]] = true
	return found
