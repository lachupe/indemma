extends "res://bake/steps/bake_step.gd"

const LedgeInput = preload("res://bake/steps/ledge_input.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = BakeLoad.map_argument()
	var out: String = BakeLoad.argument("out")
	var ledges: String = BakeLoad.argument("ledges")
	var seat: bool = BakeLoad.argument("seat") == "ground"
	var emit: String = BakeLoad.argument("emit")
	if map_path.is_empty() or (seat and out.is_empty()) or (not seat and emit.is_empty()):
		push_error("bake_ways: --map= and either --seat=ground --out= or --emit= are needed")
		done(2)
		return
	var started: int = Time.get_ticks_msec()
	if seat and not ledges.is_empty():
		push_error("bake_ways: --seat=ground reads the folder's shipped ledges; --ledges plans them, not both")
		done(2)
		return
	if ledges.is_empty() and not give_shell():
		done(1)
		return
	if not FileAccess.file_exists(BakeFolder.baking(FrontStairsRead.NAME)):
		push_error("bake_ways: %s has no %s (the layout step's, copied in by the land bake)" % [BakeFolder.folder(), FrontStairsRead.NAME])
		done(1)
		return
	var table: Dictionary = BakeLoad.edge_table()
	if table.is_empty():
		done(1)
		return
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, true, not ledges.is_empty(), "", true, [], table)
	if not laid.error.is_empty():
		push_error(laid.error)
		done(1)
		return
	if not ledges.is_empty():
		if not LedgeInput.write(laid.catalogue, laid.overlay, map_path, ledges) or not give_shell():
			done(1)
			return
		laid.catalogue.layout.plan_ledges = false
	if not emit.is_empty():
		var refused: String = LayoutEmit.write(laid.catalogue, emit)
		if not refused.is_empty():
			push_error("bake_ways: %s" % refused)
			done(1)
			return
	if seat:
		done(seat_ground(laid.catalogue, laid.overlay, out, started))
		return
	print("bake_ways: the land's layout of %d rooms -> %s (%.1f s)" % [laid.catalogue.rooms.size(), emit, (Time.get_ticks_msec() - started) / 1000.0])
	done(0)

static func file_of(catalogue: MapCatalogue, overlay: MapOverlay, table: Dictionary, counts: Dictionary) -> Dictionary:
	var ends: Dictionary = records(catalogue, overlay, counts)
	WayHeights.put(ends, WayHeights.of_records(catalogue, ends))
	return {"schema": WayRecords.SCHEMA, "tool": "bake/steps/bake_ways.gd", "ends": ends, "sides": _sides(table, counts)}

static func write_gzip(out: String, doc: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var written := FileAccess.open(out, FileAccess.WRITE)
	if written == null:
		push_error("bake_ways: cannot write %s" % out)
		return false
	written.store_buffer(JSON.stringify(doc, "", false).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	written.close()
	return true

static func seat_ground(catalogue: MapCatalogue, overlay: MapOverlay, out: String, started: int) -> int:
	var surface: GroundHeight.WorldSurfaceScript = catalogue.layout.ground.land.surface
	if surface == null or not surface.ledges_shipped:
		push_error("bake_ways: --seat=ground needs the folder's ledges.json, the world bake's after the notch: %s" % BakeFolder.folder())
		return 1
	var ground: Dictionary = {}
	var ways: Dictionary = {}
	var ends: Dictionary = records(catalogue, overlay, {})
	for id: String in ends:
		for direction: String in ends[id]:
			var row: Dictionary = ends[id][direction]
			if not bool(row.get("ground", false)):
				continue
			if not ground.has(id):
				ground[id] = {}
			ground[id][direction] = row
			ways[str(row.get("way", ""))] = int(ways.get(str(row.get("way", "")), 0)) + 1
	var records: String = BakeLoad.argument("records")
	if records.is_empty():
		push_error("bake_ways: --seat=ground needs --records=FILE, the way records through the cave shell (python3 -m bake.ways.way_export hand)")
		return 2
	var laid: Dictionary = WayRecords.read(records).rooms.duplicate(true)
	for id: String in ground:
		if not laid.has(id):
			laid[id] = {}
		for direction: String in ground[id]:
			laid[id][direction] = ground[id][direction]
	var heights: Dictionary = WayHeights.of_records(catalogue, laid)
	if not write_gzip(out, {"schema": WayRecords.SCHEMA, "tool": "bake/steps/bake_ways.gd --seat=ground", "ends": ground, "heights": heights}):
		return 1
	var keys: Array = ways.keys()
	keys.sort()
	var by: PackedStringArray = []
	for key: Variant in keys:
		by.append("%s %d" % [key, ways[key]])
	print("bake_ways: the ground ways seated on %s: %d rooms' ends over the ground (%s), %d courses shipped -> %s (%.1f s)" % [
		BakeFolder.folder(), ground.size(), ", ".join(by), surface.ledges.size(), out, (Time.get_ticks_msec() - started) / 1000.0])
	return 0

static func give_shell() -> bool:
	var shell: String = BakeLoad.argument("shell-rooms")
	if shell.is_empty():
		return true
	var record: Variant = JSON.parse_string(FileAccess.get_file_as_string(shell))
	if not record is Dictionary or not (record as Dictionary).get("rooms") is Array:
		push_error("bake_ways: %s holds no list of rooms under \"rooms\"" % shell)
		return false
	WayRules.shell_given = true
	for id: Variant in ((record as Dictionary)["rooms"] as Array):
		WayRules.shell_rooms[str(id)] = true
	return true

static func _sides(table: Dictionary, counts: Dictionary) -> Dictionary:
	var sides: Dictionary = (table["sides"] as Dictionary).duplicate()
	var rows: Dictionary = {}
	for key: Variant in (sides.get("rows", {}) as Dictionary):
		var row: Dictionary = (sides["rows"][key] as Dictionary).duplicate()
		for prose: String in PROSE:
			row.erase(prose)
		rows[key] = row
		var kind: String = "side " + str(row.get("kind", ""))
		counts[kind] = int(counts.get(kind, 0)) + 1
	sides["rows"] = rows
	return sides

const PROSE: Array[String] = ["by", "disagree"]

static func records(catalogue: MapCatalogue, overlay: MapOverlay, counts: Dictionary) -> Dictionary:
	var cache: Dictionary = {}
	var result: Dictionary = {}
	var ids: Array = catalogue.rooms.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	for key: Variant in ids:
		var id: String = str(key)
		var front: Dictionary = FrontStairsRead.records_of(catalogue, id)
		var own: Dictionary = front.duplicate(true)
		for direction: String in front:
			var named: String = str((front[direction] as Dictionary).get("placed_by", ""))
			counts[named] = int(counts.get(named, 0)) + 1
		var exits: Dictionary = catalogue.exits_of(id)
		var shown: Dictionary = WayRules.placed_ways(catalogue, overlay, id, [], cache)
		var anchors: Dictionary = {}
		for direction: String in ["up", "down"]:
			if not exits.has(direction):
				continue
			var anchor: Dictionary = WayRecords.decode(front[direction], direction) if front.has(direction) else shown.get(direction, {})
			if anchor.is_empty():
				anchor = (WayRules.placed_ways(catalogue, overlay, id, [direction], cache) as Dictionary).get(direction, {})
			if not anchor.is_empty():
				anchors[direction] = anchor
		var kept: Array[Rect2] = WayRecords.kept_of(anchors)
		for direction: String in anchors:
			if front.has(direction):
				continue
			var anchor: Dictionary = anchors[direction]
			own[direction] = WayRecords.encode(direction, anchor, kept)
			own[direction]["room_name"] = str(catalogue.rooms[id].get("name", ""))
			var far: String = RoomWays.far_end(catalogue, id, direction)
			own[direction]["far"] = far
			if WayRules.into_hand_space(catalogue.layout, id, far):
				own[direction]["keep_spot"] = true
			var by: String = str(anchor.get("placed_by", ""))
			counts[by] = int(counts.get(by, 0)) + 1
		if not own.is_empty():
			result[id] = own
	return result
