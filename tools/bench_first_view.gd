extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const PlaceCover = preload("res://src/runtime/world/place_cover.gd")
const MADE_LEAVES: Array[String] = ["field_gate", "timber_gate", "palisade_gate", "cloth", "curtain"]

func _initialize() -> void:
	var loaded: BakedMapLoad.Loaded = HeadlessWorld.load(HeadlessWorld.argument("map"), HeadlessWorld.layers())
	if not loaded.error.is_empty():
		push_error(loaded.error)
		quit(1)
		return
	var catalogue: MapCatalogue = loaded.catalogue
	var overlay: MapOverlay = loaded.overlay
	var rows: Dictionary = WayRecords.sides(catalogue)
	for turn: int in 2:
		var from: int = Time.get_ticks_usec()
		var kept: Array[Dictionary] = []
		for row: Variant in rows.values():
			if row is Dictionary and makes(row as Dictionary):
				kept.append(row as Dictionary)
		var filtered: int = Time.get_ticks_usec() - from
		from = Time.get_ticks_usec()
		var faces: int = 0
		for row: Dictionary in kept:
			var stood: Dictionary = WayObject.placed(catalogue, row)
			for f: String in TypedRead.dict(stood, "faces"):
				if WayObject.draws_face(stood, f) and WayObject.refusal(stood, f).is_empty():
					faces += 1
		var kept_us: int = Time.get_ticks_usec() - from
		from = Time.get_ticks_usec()
		var all: int = WayObject.prepare(catalogue).size()
		print("BENCH ways rows=%d kept=%d filter_ms=%.1f kept_faces=%d kept_ms=%.1f | now: pieces=%d ms=%.1f" % [rows.size(), kept.size(), filtered / 1000.0, faces, kept_us / 1000.0, all, (Time.get_ticks_usec() - from) / 1000.0])
	var from: int = Time.get_ticks_usec()
	var areas: PackedStringArray = catalogue.room_table.column("area")
	print("BENCH area column %d ms=%.1f" % [areas.size(), (Time.get_ticks_usec() - from) / 1000.0])
	from = Time.get_ticks_usec()
	var all_regions: Dictionary = overlay.regions()
	var leaning: PackedStringArray = []
	for region: String in all_regions:
		if not RegionTint.sameness(TypedRead.dict(all_regions, region), region).is_empty():
			leaning.append(region)
	print("BENCH regions=%d leaning=%s ms=%.1f" % [all_regions.size(), str(leaning), (Time.get_ticks_usec() - from) / 1000.0])
	from = Time.get_ticks_usec()
	var rooms: int = 0
	for id: String in catalogue.room_table.ids():
		if overlay.region_of(catalogue, id) in leaning:
			rooms += 1
	print("BENCH rooms in leaning regions=%d of %d ms=%.1f overlay rooms=%d" % [rooms, catalogue.room_table.size(), (Time.get_ticks_usec() - from) / 1000.0, overlay.rooms().size()])
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var table: SidePieces = SidePieces.of(ways)
	from = Time.get_ticks_usec()
	var found: int = 0
	for at: int in table.edges.size():
		if not SideDraw.room_of_edge(catalogue.room_table, table.edges[at], table.room_a[at], table.room_b[at]).is_empty():
			found += 1
	print("BENCH edges=%d with a room=%d ms=%.1f" % [table.edges.size(), found, (Time.get_ticks_usec() - from) / 1000.0])
	for turn: int in 2:
		from = Time.get_ticks_usec()
		var cover: int = PlaceCover.entries_of(catalogue, overlay).size()
		print("BENCH cover entries=%d ms=%.1f" % [cover, (Time.get_ticks_usec() - from) / 1000.0])
	quit(0)

func makes(row: Dictionary) -> bool:
	var leaf: Dictionary = TypedRead.dict(row, "leaf")
	if leaf.has("hung") or TypedRead.text(leaf, "kind") in MADE_LEAVES:
		return true
	for seat: Variant in TypedRead.dict(leaf, "per_face").values():
		if TypedRead.text(TypedRead.dict_of(seat), "kind") in MADE_LEAVES:
			return true
	for face: Variant in TypedRead.dict(row, "faces").values():
		if TypedRead.dict_of(face).get("cover") is Dictionary:
			return true
	return false
