# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map := MapCatalogue.new()
	BakedFixture.bake_input(map)
	for i: int in range(3):
		map.index_room({"room_id": str(i), "server_id": "", "name": "Plain field", "exits": {},
			"map_position_enu": [i, 0, 0], "fields": {"terrain": ["FIELD"], "description": ["Grass."], "sundeath": ["SUNDEATH"]}})
	var sampled: Dictionary = {}
	var live: Array[bool] = [false]
	var land: Callable = func(x: int, y: int) -> float:
		if live[0]:
			sampled[Vector2i(x, y)] = true
		return 5.0 + x
	BakedFixture.land(map.layout, land)
	live[0] = true
	var opts := LayoutPipeline.Options.new()
	opts.use_found = false
	opts.check_edits = false
	var overlay := MapOverlay.new()
	opts.rules = SpaceRules.new(map, overlay)
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.relayout(map, overlay, opts)
	LayoutPipeline.commit(result)
	live[0] = false
	var far: Array[Vector2i] = []
	for cell: Vector2i in sampled:
		var near: bool = false
		for i: int in range(3):
			near = near or (absi(cell.x - i) <= 1 and absi(cell.y) <= 1)
		if not near:
			far.append(cell)
	check(not sampled.is_empty() and far.is_empty(), "a relayout reads the land only at its rooms' cells and the ring beside them: %s" % str(far))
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
