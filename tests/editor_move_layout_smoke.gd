# tier: fast
extends "res://tests/test_support.gd"

# A relayout samples land at most once a room (none since the height field), including a map with no local spaces or moves.
# Worker-prepared stairs accept an unchanged snapshot and refuse snapshots whose inputs changed.
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map := MapCatalogue.new()
	for i: int in range(3):
		map.index_room({"room_id": str(i), "server_id": "", "name": "Plain field", "exits": {},
			"map_position_enu": [i, 0, 0], "fields": {"terrain": ["FIELD"], "description": ["Grass."], "sundeath": ["SUNDEATH"]}})
	var sampled: Array[int] = [0]
	var land: Callable = func(x: int, _y: int) -> float:
		sampled[0] += 1
		return 5.0 + x
	LayoutLand.set_land(map.layout, land)
	sampled[0] = 0
	var opts := LayoutPipeline.Options.new()
	opts.use_found = false
	opts.check_edits = false
	var overlay := MapOverlay.new()
	opts.rules = SpaceRules.new(map, overlay)
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.relayout(map, overlay, opts)
	LayoutPipeline.commit(result)
	# Since the height field (2b, 2298274c1) the world's rooms stand on GroundHeight, read when asked: the relayout itself
	# need not sample the land at all, and must not sample it more than once a room.
	check(sampled[0] <= 3, "a three-room relayout samples the land at most once per room, not twice: %d" % sampled[0])
	for i: int in range(3):
		check(is_equal_approx(result.layout.ground.room_floor(str(i)), 5.0 + i), "a map without spaces retains its land heights")
	var copy: MapOverlay = overlay.snapshot()
	var prepared: Dictionary = Storeys.prepare_vertical(map, copy)
	check(Storeys.rebind_prepared(prepared, copy, overlay), "an unchanged worker snapshot can supply prepared stairways")
	check(Storeys.prepared_holds(map.layout, map, overlay, prepared, []), "the rebound ways still pass all layout guards")
	var changed: MapOverlay = overlay.snapshot()
	prepared = Storeys.prepare_vertical(map, changed)
	overlay.data["rooms"]["0"] = {"position": {"at": [4, 0, 0]}}
	check(not Storeys.rebind_prepared(prepared, changed, overlay), "a changed live overlay refuses the worker's prepared ways")
	overlay.data["rooms"].clear()
	prepared = Storeys.prepare_vertical(map, overlay)
	overlay.data["rooms"]["0"] = {"position": {"at": [4, 0, 0]}}
	check(not Storeys.rebind_prepared(prepared, overlay, overlay), "in-place changes invalidate preparation even with the same overlay instance")
	print("Editor move layout smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
