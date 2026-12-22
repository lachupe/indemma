extends SceneTree
# The contact census of the ways drawn over the land (fix10 round 4, the user's rule of 2026-10-19: "everything stands on the standing
# surface at its own point, never on a room's level"): every ladder's foot and top, every flight's and path's two ends and every ledge
# tread, against the land under it (GroundHeight.at()). A ladder's foot stands on the land at its own (leaned) point; its top at the
# rim; a ledge's tread LEDGE_OVER over the notched land, never under it. Off the land (a space's frame) nothing is counted.
# Headless; prints the counts and the worst rooms, writes --out (JSON) when given.
#
#   ./run.sh --headless --script tools/way_contact.gd -- --map=MAP.xml [--out=FILE] [--rooms=101929,115322]

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const TOLERANCE: float = 0.1

func _initialize() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var map_path: String = HeadlessWorld.require()
	var out: String = ""
	var named: PackedStringArray = []
	out = HeadlessWorld.argument("out", out)
	named = HeadlessWorld.list("rooms", named)
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(arguments)))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var report: Dictionary = census(loaded["catalogue"], loaded.get("overlay", null))
	var rows: Array = report["rows"]
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["worst"]) > float(b["worst"]))
	var counts: Dictionary = report["counts"]
	print("way_contact: %s" % JSON.stringify(counts))
	print("way_contact: worst ways (rooms, piece, worst |dy|, what):")
	for row: Dictionary in rows.slice(0, 25):
		print("  %s %s %.2f %s" % [row["rooms"], row["piece"], row["worst"], row["what"]])
	for id: String in named:
		for row: Dictionary in rows:
			if id in (row["rooms"] as Array):
				print("  named %s: %s %s %.2f %s" % [id, row["rooms"], row["piece"], row["worst"], row["what"]])
	if not out.is_empty():
		var file := FileAccess.open(out, FileAccess.WRITE)
		file.store_string(JSON.stringify({"tool": "tools/way_contact.gd", "tolerance": TOLERANCE, "counts": counts, "rows": rows}, " ", false))
		file.close()
	quit(0)

static func census(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var ground: GroundHeight = layout.ground
	var cache: Dictionary = {}
	var seen: Dictionary = {}
	var rows: Array = []
	var counts: Dictionary = {"ways": 0, "ends": 0, "ends_off": 0, "ladder_ends": 0, "ladder_ends_off": 0, "treads": 0, "treads_off": 0,
		"ways_off": 0}
	var ids: Array = catalogue.room_table.ids()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	for id: Variant in ids:
		var room: String = str(id)
		var ways: Dictionary = RoomLayout.placed_ways(catalogue, overlay, room, [], cache)
		for direction: String in ["up", "down"]:
			var planned: Dictionary = (ways.get(direction, {}) as Dictionary).get("ground_way", {})
			if planned.is_empty():
				continue
			var pair: Array = [room, RoomWays.far_end(catalogue, room, direction)]
			pair.sort()
			var key: String = "|".join(PackedStringArray(pair))
			if seen.has(key):
				continue
			seen[key] = true
			var row: Dictionary = measure(ground, planned, pair, counts)
			if not row.is_empty():
				rows.append(row)
		for piece: Dictionary in PathClimbPieces.pieces(catalogue, overlay, room):
			var record: PathRecord = piece["record"] as PathRecord
			var pair: Array = [record.from, record.to] if record != null else [room, ""]
			pair.sort()
			var key: String = "path|" + "|".join(PackedStringArray(pair))
			if seen.has(key):
				continue
			seen[key] = true
			var row: Dictionary = measure(ground, piece["way"], pair, counts)
			if not row.is_empty():
				rows.append(row)
	return {"counts": counts, "rows": rows}

## One way's contacts: {"rooms", "piece", "worst", "what"}, or {} off the land.
static func measure(ground: GroundHeight, way: Dictionary, pair: Array, counts: Dictionary) -> Dictionary:
	if not bool(way.get("land", false)) or not ground.has_land():
		return {}
	var piece: String = str(way.get("piece", ""))
	if piece in ["arrow", "model", "rope", ""]:
		return {}
	var profile: PackedVector3Array = way.get("profile", PackedVector3Array())
	if profile.size() < 2:
		return {}
	counts["ways"] += 1
	var worst: float = 0.0
	var what: String = ""
	var check := func(p: Vector3, kind: String, over: float) -> float:
		var land: float = ground.at(p.x, p.z)
		var dy: float = maxf(p.y - land - over, land - p.y) if over > 0.0 else absf(p.y - land)
		return dy
	for end: Vector3 in [profile[0], profile[profile.size() - 1]]:
		var dy: float = check.call(end, "end", 0.0)
		counts["ends"] += 1
		if dy > TOLERANCE:
			counts["ends_off"] += 1
		if dy > worst:
			worst = dy
			what = "end"
	if piece == "ledge" and (way.get("course", PackedVector3Array()) as PackedVector3Array).size() >= 4:
		var course: PackedVector3Array = way["course"]
		# A lane's stretch steeper than a lane may be (GroundLedges.LEDGE_STRETCH_MOST a unit) is a broken zigzag.
		for i: int in range(1, course.size() - 2):
			var run: float = Vector2(course[i + 1].x - course[i].x, course[i + 1].z - course[i].z).length()
			counts["lane_stretches"] = int(counts.get("lane_stretches", 0)) + 1
			if absf(course[i + 1].y - course[i].y) > GroundLedges.LEDGE_STRETCH_MOST * maxf(run, 0.05):
				counts["lane_stretches_steep"] = int(counts.get("lane_stretches_steep", 0)) + 1
		for i: int in range(1, course.size() - 1):
			var dy: float = check.call(course[i], "tread", GroundLedges.LEDGE_OVER)
			counts["treads"] += 1
			if dy > TOLERANCE:
				counts["treads_off"] += 1
			if dy > worst:
				worst = dy
				what = "tread %d" % i
	elif piece == "ladder" and not (way.get("stages", []) as Array).is_empty():
		# The ladder on the land (GroundWays.land_stages()): its first foot and its last top on the ground at their points, and the top at
		# the upper room's floor (the real rim) within GroundWays.FLAT.
		var stages: Array = way["stages"]
		var ends: Array[Vector3] = [stages[0][0], stages[stages.size() - 1][1]]
		for k: int in range(2):
			var dy: float = check.call(ends[k], "ladder", 0.0)
			counts["ladder_ends"] += 1
			if dy > TOLERANCE:
				counts["ladder_ends_off"] += 1
			if dy > worst:
				worst = dy
				what = "ladder %s" % ["foot", "top"][k]
		if way.has("lo") and way.has("hi"):
			var upper: float = maxf(ground.stand_height(str(way["lo"])), ground.stand_height(str(way["hi"])))
			if absf(ends[1].y - upper) > GroundWays.FLAT:
				counts["no_rim"] = int(counts.get("no_rim", 0)) + 1
				(counts.get_or_add("no_rim_rooms", []) as Array).append("%s %.2f" % [pair, ends[1].y - upper])
	elif piece in ["ladder", "ledge"]:
		for part: Array in GroundWayBuilder.parts(profile, way.get("faces", [])):
			if str(part[0]) != "climb":
				continue
			for stage: Array in GroundWayBuilder.climb_stages(profile, int(part[1]), int(part[2])):
				for k: int in range(2):
					var dy: float = check.call(stage[k] as Vector3, "ladder", 0.0)
					counts["ladder_ends"] += 1
					if dy > TOLERANCE:
						counts["ladder_ends_off"] += 1
					if dy > worst:
						worst = dy
						what = "ladder %s" % ["foot", "top"][k]
	if worst > TOLERANCE:
		counts["ways_off"] += 1
	if OS.get_environment("WAY_CONTACT_DEBUG") in pair:
		print("debug %s %s ends %s / %s land %.2f / %.2f faces %s" % [pair, piece, profile[0], profile[profile.size() - 1],
			ground.at(profile[0].x, profile[0].z), ground.at(profile[profile.size() - 1].x, profile[profile.size() - 1].z), way.get("faces", [])])
		for i: int in range(profile.size()):
			print("   p%d %s land %.2f" % [i, profile[i], ground.at(profile[i].x, profile[i].z)])
		for part: Array in GroundWayBuilder.parts(profile, way.get("faces", [])):
			if str(part[0]) == "climb":
				for stage: Array in GroundWayBuilder.climb_stages(profile, int(part[1]), int(part[2])):
					print("   stage foot %s land %.2f top %s land %.2f" % [stage[0], ground.at(stage[0].x, stage[0].z), stage[1], ground.at(stage[1].x, stage[1].z)])
	return {"rooms": pair, "piece": piece, "worst": snappedf(worst, 0.01), "what": what}
