extends SceneTree

# What the land features drawer (FeatureDressing) adds, room by room, for choosing the rooms to show and for saying what was
# drawn there before it: every world room the feature catalogue gives dressing is built once with the drawer on, and the
# report lists per room its terrain, the Feature_* pieces by kind (each with the entry's quote and source), how many pieces the
# terrain's own scatter (Terrain_*) and the room's props stand there, and whether a face kind (overhang, arch, cave mouth) was
# drawn. Headless; nothing is drawn.
#
#   ./run.sh --headless --script tools/feature_dressing_report.gd -- --map=/path/to/adra.xml --out=report.json [--limit=N]
#
# The JSON: {"rooms": [{"id", "name", "terrain", "area", "feature_pieces", "terrain_pieces", "props", "kinds": {kind: pieces},
# "entries": [{"kind", "side", "trust", "source", "quote", "pieces"}]}...]}, most feature pieces first.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var path: String = HeadlessWorld.require()
	var out: String = HeadlessWorld.argument("out", "")
	var limit: int = int(HeadlessWorld.argument("limit", "0"))
	if path.is_empty() or out.is_empty():
		push_error("Give --map= and --out=")
		quit(1)
		return
	OS.set_environment(FeatureDressing.ENV, "1")
	# Laid out as the game lays it (LayoutPipeline): on the land, so the face kinds find their faces.
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(path, HeadlessWorld.layers())
	if laid.catalogue == null or laid.overlay == null:
		push_error("The map did not lay out: " + laid.error)
		quit(1)
		return
	LayoutPipeline.commit(laid)
	var catalogue: MapCatalogue = laid.catalogue
	var overlay: MapOverlay = laid.overlay
	print("feature_dressing_report: land %s" % ("on" if catalogue.layout.ground.has_land() else "MISSING"))
	var layer: FeatureLayer = FeatureLayer.of(catalogue)
	var by_key: Dictionary = {}
	for key: Variant in layer.rooms:
		for entry: Variant in layer.entries_of(str(key)):
			if entry is Dictionary and str((entry as Dictionary).get("layer", "")) == "dressing" \
					and str((entry as Dictionary).get("kind", "")) in FeatureDressing.KINDS:
				by_key[str(key)] = true
				break
	var rows: Array[Dictionary] = []
	var started: int = Time.get_ticks_msec()
	for id: String in catalogue.rooms:
		if limit > 0 and rows.size() >= limit:
			break
		if catalogue.layout.frame_of(id) != MapLayout.WORLD or not by_key.has(OverlayKeys.stable_key(catalogue, id)):
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		var kinds: Dictionary = {}
		var feature_pieces: int = 0
		var terrain_pieces: int = 0
		for node: Node in view.find_children("*", "MultiMeshInstance3D", true, false):
			var name: String = str(node.name)
			var count: int = BatchPoses.of(node).size()
			if name.begins_with(FeatureDressing.BATCH_PREFIX):
				feature_pieces += count
			elif name.begins_with("Terrain_"):
				terrain_pieces += count
		var entries: Array = []
		for record: Dictionary in view.get_meta(FeatureDressing.DRAWN, []):
			entries.append(record)
			kinds[str(record["kind"])] = int(kinds.get(str(record["kind"]), 0)) + int(record["pieces"])
		var props: int = overlay.room_props(catalogue, id).size()
		rows.append({"id": id, "name": str(catalogue.rooms[id].get("name", "")), "terrain": view.terrain,
			"area": str(catalogue.rooms[id].get("area", "")), "feature_pieces": feature_pieces, "terrain_pieces": terrain_pieces,
			"props": props, "kinds": kinds, "entries": entries})
		view.free()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["feature_pieces"]) > int(b["feature_pieces"]))
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify({"rooms": rows}, "\t"))
	file.close()
	print("feature_dressing_report: %d rooms in %d s -> %s" % [rows.size(), (Time.get_ticks_msec() - started) / 1000, out])
	quit(0)
