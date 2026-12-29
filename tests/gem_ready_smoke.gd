# tier: map
extends "res://tests/bridge_deck_checks.gd"
## FIX.1705: the room ladder stands a drawn gem room without doing all its cold work in one piece: no call of it makes more than one
## model's mesh or reads more than one surface's mean colour.

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const GEMS_STAGE: String = "room.gems"

func _initialize() -> void: call_deferred("run")

func run() -> void:
	if not await boot(real_map_path()):
		return
	app.window.ladder.settle()
	var surface: WorldSurfaceScript = app.catalogue.layout.ground.land.surface
	var carriers: int = 0
	var cold: int = 0
	for row: Dictionary in surface.sockets:
		var id: String = GemStand.carrier(row)
		if not GemStand.pictured(row) or not app.catalogue.room_table.has(id):
			continue
		carriers += 1
		cold += stand_one(row, id)
	check(carriers > 0, "the world has a drawn gem room")
	check(cold > 0, "at least one gem room was built from cold (%d units)" % cold)
	end_test(1 if failed else 0)

func stand_one(row: Dictionary, id: String) -> int:
	var pieces: Array[String] = [GemStand.piece_of(row)]
	for part: Variant in (row.get("parts", []) as Array) + (row.get("plug", []) as Array) + (row.get("leaves", []) as Array):
		pieces.append(str((part as Dictionary).get("piece", "")))
	var view: MapRoomView = app.window.make_view(id, app.catalogue.layout.frame_of(id))
	view.id = id
	var key: int = view.get_instance_id()
	var ladder: RoomLadder = app.window.ladder
	var stage: int = ladder.PROP_STAGES.find(StringName(GEMS_STAGE))
	ladder.add_props(view)
	ladder._props_step[key] = stage
	var before: Dictionary[String, bool] = made(pieces)
	var total: int = 0
	var most: int = 0
	var calls: int = 0
	var longest: int = 0
	while ladder._props_step.get(key, -1) == stage and calls < 200:
		var started: int = Time.get_ticks_usec()
		ladder._props_of(view)
		longest = maxi(longest, Time.get_ticks_usec() - started)
		calls += 1
		var after: Dictionary[String, bool] = made(pieces)
		var fresh: int = after.size() - before.size()
		most = maxi(most, fresh)
		total += fresh
		before = after
	print("gem %s room %s: %d calls, %d cold units, %d at most in one call, longest call %.1f ms" % [row.get("id", ""), id, calls, total, most, longest / 1000.0])
	check(most <= 1, "gem %s: one call does one cold unit (%d in one)" % [row.get("id", ""), most])
	check(ladder._props_step.get(key, -1) != stage, "gem %s: the stage ends" % row.get("id", ""))
	if view.get_node_or_null(GemStand.NODE_NAME) == null:
		print("gem %s: no Gem node" % row.get("id", ""))
	ladder._props.erase(key)
	ladder._props_step.erase(key)
	view.queue_free()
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
