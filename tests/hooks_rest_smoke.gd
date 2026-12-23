# tier: fast
extends "res://tests/test_support.gd"

const CoverClutterScript = preload("res://src/runtime/world/cover_clutter.gd")
const BARE: StringName = &"space:bare-smoke"

func add_room(map: MapCatalogue, id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FOREST"]}, "exits": {}})

func run() -> void:
	sides_rest()
	clutter_rests()
	await window_rests()
	end_test(0)

func sides_rest() -> void:
	var draw := SideDraw.new()
	var tile := Vector4i.ZERO
	draw.fill().posed[tile] = SideDraw.EMPTY_POSED
	draw.follow_ring(Vector2.ZERO, FrameBudget.new())
	check(not draw.building(), "the walls rest in a place with none of its own in the table")
	draw._wanted.append(tile)
	draw.follow_frame(-1, [0])
	check(draw.building(), "a change of place gives the walls work")
	draw.follow_ring(Vector2.ZERO, FrameBudget.new())
	check(not draw.building(), "the walls rest in a place the table does not name, also with work left from the place before")
	draw.free()

func clutter_rests() -> void:
	var clutter: WindowHook = CoverClutterScript.new()
	var jobs: JobQueue = clutter.get("_jobs")
	clutter.set("_source_asked", true)
	jobs.run(CoverClutterScript.SOURCE, jobs.stamp(CoverClutterScript.SOURCE), func() -> Variant: return null, func(_made: Variant) -> void: pass)
	check(clutter.building(), "the cover is at work while its source is read")
	jobs.drain()
	jobs.poll(1)
	check(not clutter.building(), "the cover rests when the land has no source for it")
	clutter.free()

func window_rests() -> void:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	var regions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/overlays/regions.json"))
	overlay.data["regions"] = regions["regions"]
	for y: int in range(5):
		for x: int in range(5):
			var id: String = str(1 + x + y * 5)
			add_room(map, id, Vector3i(x, y, 0))
			overlay.set_room_entry(id, {"region": "lorien"})
	var window := MapWindow.new()
	root.add_child(window)
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	window.configure(map, overlay, "13")
	var filler: Node = window.map_filler
	await await_frames_until(func() -> bool:
		return window.drawn_whole() and not (filler.get("_by_chunk") as Dictionary).is_empty() and not window.hooks_building(), 60.0)
	check(window.busy_hooks().is_empty(), "every hook rests on the land: %s" % window.busy_hooks())
	var chunks: Dictionary = filler.get("_by_chunk")
	check(not chunks.is_empty(), "the wood has trees to pose")
	if chunks.is_empty():
		window.free()
		return
	filler.call("ask_chunk", chunks.keys()[0], filler.call("detail_now"))
	check(window.busy_hooks().has(str(filler.name)), "a hook at work is named: %s" % window.busy_hooks())
	window.set_process(false)
	window.active_frame = BARE
	await await_frames_until(func() -> bool: return not window.hooks_building(), 20.0)
	check(window.busy_hooks().is_empty(), "every hook rests in a place that has nothing for it: %s" % window.busy_hooks())
	window.active_frame = MapLayout.WORLD
	await await_frames_until(func() -> bool: return not window.hooks_building() and (filler.get("_asked") as Dictionary).is_empty(), 20.0)
	check((filler.get("_asked") as Dictionary).is_empty(), "work left waiting is taken up on the return")
	window.free()
