extends SceneTree

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var loaded: Dictionary = MapReportTool.load_map(HeadlessWorld.require(), HeadlessWorld.layers(""))
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	for id: String in HeadlessWorld.argument("rooms").split(",", false):
		if not catalogue.drawn(id):
			continue
		for turn: int in range(3):
			var view := MapRoomView.new()
			view.miniature = catalogue.layout.realised(id)
			root.add_child(view)
			view.build_map_room(catalogue, overlay, id, buildings)
			RoomMaterials.dress(view, catalogue, overlay)
			var from: int = Time.get_ticks_usec()
			MapProps.build(view, catalogue, overlay)
			var took: float = (Time.get_ticks_usec() - from) / 1000.0
			var words: PackedStringArray = []
			for lap: Array in MapProps.laps:
				if int(lap[1]) > 700:
					words.append("%s=%.1f" % [lap[0], int(lap[1]) / 1000.0])
			print("ROOM %s turn=%d ms=%.1f laps=%d | %s" % [id, turn, took, MapProps.laps.size(), " ; ".join(words)])
			view.free()
	quit(0)
