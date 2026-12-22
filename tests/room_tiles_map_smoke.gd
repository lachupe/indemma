# tier: map timeout=900
extends "res://tests/room_tiles_smoke.gd"

const MapSource = preload("res://tests/map_source.gd")
const WANTED: int = 2
const SCAN_MOST: int = 6000

var app: Node3D

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	app.window.set_process(false)
	catalogue = app.catalogue
	overlay = app.window.overlay
	catalogue.set_meta(RoomTiles.META, TileStore.new())
	var chosen: Dictionary = choose()
	check(chosen.size() >= 8, "rooms of every kind of ground are found: %s" % [chosen.values()])
	round_trip(chosen, "room_tiles_map")
	print("room_tiles_map_smoke: %d rooms: %s" % [chosen.size(), chosen])
	print("room_tiles_map_smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func begin_view(id: String) -> MapRoomView:
	var window: Variant = app.window
	var view: MapRoomView = window.make_view(id, catalogue.layout.frame_of(id))
	view.begin_build(window.catalogue, window.overlay, id, window.buildings)
	return view

func choose() -> Dictionary:
	var ids: Array = catalogue.room_table.ids()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	var counts: Dictionary = {}
	var chosen: Dictionary = {}
	var scanned: int = 0
	for id: Variant in ids:
		if scanned >= SCAN_MOST:
			break
		scanned += 1
		var kind: String = kind_of(ground_of(str(id)))
		if kind.is_empty() or int(counts.get(kind, 0)) >= WANTED:
			continue
		counts[kind] = int(counts.get(kind, 0)) + 1
		chosen[str(id)] = kind
		if counts.size() >= 6 and counts.values().all(func(n: int) -> bool: return n >= WANTED):
			break
	return chosen
