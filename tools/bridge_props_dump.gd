extends SceneTree

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const PlacedDump = preload("res://tools/props_placed_dump.gd")

const SCHEMA: int = 1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var loaded: Dictionary = MapReportTool.load_map(HeadlessWorld.require(), HeadlessWorld.layers())
	if loaded.has("error"):
		push_error("The map does not load: %s" % loaded["error"])
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	overlay.seeding = RoomSeeding.seeded_items
	var every: Array = catalogue.room_table.ids()
	every.sort()
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	var rooms: Dictionary = {}
	var began: int = Time.get_ticks_msec()
	for id: Variant in every:
		var room: String = str(id)
		if not catalogue.drawn(room) or not BakedRooms.flag(catalogue, room, "bridge"):
			continue
		var view := MapRoomView.new()
		view.miniature = catalogue.layout.realised(room)
		root.add_child(view)
		view.build_map_room(catalogue, overlay, room, buildings)
		RoomMaterials.dress(view, catalogue, overlay)
		MapProps.build(view, catalogue, overlay)
		rooms[room] = {"key": OverlayKeys.stable_key(catalogue, room), "rows": PlacedDump.rows_of(view, overlay.room_items(catalogue, room, false))}
		view.free()
	var table: Dictionary = {"schema": SCHEMA, "rooms": rooms}
	var out: String = HeadlessWorld.argument("out", "bridge_props.json")
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s" % out)
		quit(1)
		return
	file.store_string(JSON.stringify(table, "", true))
	file.close()
	print("bridge_props_dump: %d bridge rooms in %d ms -> %s" % [rooms.size(), Time.get_ticks_msec() - began, out])
	quit(0)
