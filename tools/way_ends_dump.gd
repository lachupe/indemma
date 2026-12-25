extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")


func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = BakeLoad.map_argument()
	var out: String = BakeLoad.argument("out")
	if map_path.is_empty() or out.is_empty():
		push_error("way_ends_dump: --map= and --out= are needed")
		quit(2)
		return
	var rules: bool = HeadlessWorld.flag("rules")
	var catalogue: MapCatalogue
	var overlay: MapOverlay
	if HeadlessWorld.flag("game"):
		WayRules.use_rules(rules)
		var app: MapExplorer = HeadlessWorld.open_world(self, "way_ends_dump")
		if app == null:
			return
		app.auto_load = false
		app.persist_settings = false
		root.add_child(app)
		current_scene = app
		app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
		while app.loading:
			await process_frame
		catalogue = app.catalogue
		overlay = app.overlay
	else:
		var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, true, "", rules)
		if not laid.error.is_empty():
			push_error(laid.error)
			quit(1)
			return
		catalogue = laid.catalogue
		overlay = laid.overlay
	var only: Array[String] = []
	only.assign(HeadlessWorld.values("room"))
	var ends: Dictionary = dump(catalogue, overlay, only)
	if AtomicFile.write_text(out, JSON.stringify({"schema": 2, "tool": "tools/way_ends_dump.gd", "source": "records" if WayRules.records_apply(catalogue) else "rules", "ends": ends}, "", true)) != OK:
		push_error("way_ends_dump: cannot write %s" % out)
		quit(1)
		return
	print("way_ends_dump: %d ends -> %s" % [ends.size(), out])
	quit(0)

static func dump(catalogue: MapCatalogue, overlay: MapOverlay, only: Array[String]) -> Dictionary:
	var cache: Dictionary = {}
	var result: Dictionary = {}
	var records: Dictionary = WayRecords.of(catalogue).rooms if WayRules.records_apply(catalogue) else {}
	var ids: Array = catalogue.room_table.ids() if only.is_empty() else only
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	for key: Variant in ids:
		var id: String = str(key)
		if not catalogue.room_table.has(id):
			continue
		var exits: Dictionary = catalogue.exits_of(id)
		var vertical: Array[String] = []
		for direction: String in ["up", "down"]:
			if MapPresentation.visible_exit(exits.get(direction, {})):
				vertical.append(direction)
		if vertical.is_empty():
			continue
		var places: Dictionary = RoomLayout.resolve(catalogue, overlay, id, vertical, cache)
		for direction: String in vertical:
			var anchor: Dictionary = places.get("exit:" + direction, {})
			if not anchor.is_empty():
				var out: Dictionary = row(direction, anchor, channelled(catalogue, id))
				var seat: Dictionary = seating(records, id, direction)
				if not seat.is_empty():
					out["bake"] = seat
				result["%s:%s" % [id, direction]] = out
	return result

static func seating(records: Dictionary, id: String, direction: String) -> Dictionary:
	var own: Dictionary = TypedRead.dict(TypedRead.dict(records, id), direction)
	if own.is_empty():
		return {}
	var far: Dictionary = TypedRead.dict(TypedRead.dict(records, str(own.get("far", ""))), "down" if direction == "up" else "up")
	var out: Dictionary = {}
	for pair: Array in [["seated_by", own], ["far_seated_by", far]]:
		var record: Dictionary = pair[1]
		if record.has("seated_by"):
			out[pair[0]] = record["seated_by"]
	var up: Dictionary = own if direction == "up" else far
	if str(up.get("seated_by", "")) == "shell" and up.has(WayShape.FLOOR_RISE):
		out["shell_rise"] = up[WayShape.FLOOR_RISE]
	var place: Variant = JSON.to_native(own.get("place", {}))
	if place is Dictionary and (place as Dictionary).has("at"):
		var at: Array = (place as Dictionary)["at"]
		out["unseated_at"] = [snappedf(float(at[0]), 0.01), snappedf(float(at[1]), 0.01)]
	return out

static func rect(r: Rect2) -> Array:
	return [snappedf(r.position.x, 0.01), snappedf(r.position.y, 0.01), snappedf(r.end.x, 0.01), snappedf(r.end.y, 0.01)]

static func channelled(catalogue: MapCatalogue, id: String) -> bool:
	var layout: MapLayout = catalogue.layout
	if layout == null or layout.ground == null or layout.ground.land.surface == null:
		return false
	var entry: Variant = layout.ground.land.surface.plates.get(id)
	return entry is Dictionary and bool((entry as Dictionary).get("channel"))

static func row(direction: String, anchor: Dictionary, channel: bool = false) -> Dictionary:
	var at: Array = anchor.get("at", [0.0, 0.0])
	var size: Vector2 = WayShape.size_of(anchor)
	var out: Dictionary = {
		"way": str(anchor.get("way", "")),
		"at": [snappedf(float(at[0]), 0.01), snappedf(float(at[1]), 0.01)],
		"facing": snappedf(fposmod(float(anchor.get("facing", 0.0)), 360.0), 0.1),
		"size": [snappedf(size.x, 0.01), snappedf(size.y, 0.01)],
		"footprint": rect(WayShape.stairwell_rect(direction, anchor)),
		"placed_by": str(anchor.get("placed_by", "")),
		"facing_way": str(anchor.get("facing_way", "")),
		"drawn_here": bool(anchor.get("drawn_here", true)),
		"reach": snappedf(float(anchor.get("reach", -1.0)), 0.01),
	}
	if at.size() > 2:
		out["h"] = snappedf(float(at[2]), 0.01)
	out["branch"] = str(anchor.get("branch", anchor.get("placed_by", "")))
	var support: Variant = anchor.get("support")
	if support is Dictionary and not (support as Dictionary).is_empty():
		out["support"] = support
	if anchor.has("plate_fit"):
		out["plate_fit"] = str(anchor["plate_fit"])
	if channel:
		out["plate_channel"] = true
	if bool(anchor.get("no_opening", false)):
		out["no_opening"] = true
	if direction == "down" and anchor.has("way"):
		out["opening"] = rect(RoomSpots.hole_rect(anchor))
	var ground: Variant = anchor.get("ground_way")
	if ground is Dictionary:
		out["ground"] = {"piece": str((ground as Dictionary).get("piece", "")), "builder": str((ground as Dictionary).get("builder", ""))}
	for flag: String in ["beside_deck", "beneath", "well", "stepped", "by_hand"]:
		if anchor.has(flag):
			out[flag] = anchor[flag]
	return out
