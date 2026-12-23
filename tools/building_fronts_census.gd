extends SceneTree

# The census of the ways into buildings drawn as a model (FEAT.224 tower entrances, 2026-11-12; the user at End of the Worn Trail 87: "the
# tower is exactly this room's east exit, so its entrance must stand at the room's east side line"): for every space of the world drawn at
# its main way by a model whose portal piece is a building (a tower, a dark tower, a house, a hut, a chapel, a gate),
# built as the window builds it (LocalSpaceRoot, ModelFooting.seat()), where the model's front stands against the side line of the
# room it is entered from: `off` units past the line (negative: inside the room), `aside` units along it from the side's middle, the
# facing error in degrees (its door, -Z, against the way into the room), the foot of rock raised under it and its base over the room's
# floor (`inside`: the bake stood it inside its room, its back on the line, where no seat beyond held). Headless; writes --out.
#
#   ./run.sh --headless --script tools/building_fronts_census.gd -- --map=MAP.xml --out=FILE
#
# tests/building_fronts_smoke.gd holds the counts (tests/building_fronts_ratchet.json): off the line, turned away, raised on a spike.

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

## The portal pieces measured (bake/planes/building_fronts.py PIECES).
const PIECES: Array[String] = ["tower", "dark_tower", "house", "hut", "chapel", "gate"]
## A front further than this off the side line (units), or turned more than FACING_MOST degrees, is off its line.
const OFF_MOST: float = 1.0
const FACING_MOST: float = 20.0
## A foot of rock, or a base over the room's floor, higher than this (units) is a spike (bake/planes/building_fronts.py FILL_MOST: the face).
const SPIKE_MOST: float = 3.1
## Land under a model's box (its inner 5 x 5 samples) higher than this over its base stands IN the model: a front the bake MOVED (no seat
## laid, ADR 0216) is never drawn inside the land (FIX.797, 7816 E: the Ruined_Cabin's body in a face 13 over its floor; the bake's
## building_fronts.FACE_KEEP 1.0, and half a unit for the samples at the box's edge).
const BURIED_MOST: float = 1.5
## Each model's own way in (tools/model_doors.py); one whose foot is under OWN_WAY_LEAST (units of the file) over the base is a door on the ground.
const MODEL_DOORS: String = "res://data/model_doors.json"
const OWN_WAY_LEAST: float = 1.0

func _initialize() -> void:
	var map_path: String = HeadlessWorld.require()
	var out: String = HeadlessWorld.argument("out", "")
	if map_path.is_empty() or out.is_empty():
		push_error("building_fronts_census: --map= and --out= are needed")
		quit(2)
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(OS.get_cmdline_user_args())))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var census: Dictionary = measure(self, loaded["catalogue"], loaded["overlay"])
	var file: FileAccess = FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify(census, "\t", true) + "\n")
	file.close()
	print("building_fronts_census: %s" % JSON.stringify(census["counts"], "", true))
	quit(0)

## Every front measured: {"rows": [...], "counts": {fronts, off_line, turned, spikes, by_piece: {piece: [fronts, off_line, spikes]}}}.
static func measure(tree: SceneTree, catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	var rows: Array[Dictionary] = []
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if str(record.get("display", "")) != "portal" or StringName(str(record.get("parent", ""))) != MapLayout.WORLD:
			continue
		var way: Dictionary = layout.front_way(id)
		var room: String = str(way.get("room", ""))
		var dir: String = str(way.get("dir", ""))
		if not dir in ["north", "south", "east", "west"] or not catalogue.rooms.has(room) or layout.frame_of(room) != MapLayout.WORLD:
			continue
		var portal: Dictionary = BakedEdges.portal_on(catalogue, room, dir, str(id))
		var piece: String = str(portal.get("piece", ""))
		if not piece in PIECES or str(portal.get("look", "")) != "model":
			continue
		var made := LocalSpaceRoot.new()
		tree.root.add_child(made)
		made.configure(catalogue, overlay, id, buildings, Vector3i.ZERO, MapLayout.WORLD)
		made.follow("")
		var shown: PortalIcon = made.icon
		var row: Dictionary = {"space": str(id), "room": room, "dir": dir, "piece": piece, "name": str(catalogue.rooms[room].get("name", "")),
			"model": str(made.icon.get_meta("model", made.icon.get_meta("entrance", ""))) if made.icon != null else ""}
		if shown == null or shown.pieces.is_empty():
			row["drawn"] = false
		else:
			row.merge(front_of(made, shown, layout, room, dir))
			if layout.ground.is_aloft(room):
				row["aloft"] = true
				var own: float = own_way(str(row["model"]), float(row["tall"]))
				if own > 0.0:
					row["way_over_deck"] = snappedf(own + float(row["base_over_floor"]) + float(row["rise"]), 0.01)
			var stood: Variant = shown.get_meta(&"front_stand", {})
			if stood is Dictionary and (stood as Dictionary).has("moved"):
				row["moved"] = true
			if stood is Dictionary and bool((stood as Dictionary).get("inside", false)):
				row["inside"] = true
				row["depth"] = float((stood as Dictionary)["depth"])
				row["back"] = float((stood as Dictionary).get("back", 0.0))
			elif stood is Dictionary and row.has("off"):
				# the bake's `gap`: the front stood that far past the line, off the water at the line (118836 E, by a bridge)
				row["gap"] = float((stood as Dictionary).get("gap", 0.0))
				row["off"] = float(row["off"]) - float(row["gap"])
		made.free()
		rows.append(row)
	var counts: Dictionary = {"fronts": rows.size(), "off_line": 0, "inside": 0, "turned": 0, "spikes": 0, "buried_moved": 0, "by_piece": {}}
	for row: Dictionary in rows:
		var by: Array = (counts["by_piece"] as Dictionary).get(row["piece"], [0, 0, 0])
		by[0] += 1
		# a front the bake stood inside its room (no seat beyond the line: its BACK `back` short of the line, FIX.539) is its own count, not off its line
		var inside: bool = bool(row.get("inside", false)) and absf(float(row.get("back_off", 0.0)) + float(row.get("back", 0.0))) <= OFF_MOST
		counts["inside"] += int(inside)
		var off: bool = not bool(row.get("drawn", true)) or absf(float(row.get("aside", 0.0))) > float(row.get("half", 8.0)) \
			or (not inside and absf(float(row.get("off", 0.0))) > OFF_MOST)
		var turned: bool = float(row.get("facing_error", 0.0)) > FACING_MOST
		var spike: bool = float(row.get("foot", 0.0)) > SPIKE_MOST or float(row.get("base_over_floor", 0.0)) > SPIKE_MOST
		row["off_line"] = off
		row["turned"] = turned
		row["spike"] = spike
		counts["off_line"] += int(off)
		counts["turned"] += int(turned)
		counts["spikes"] += int(spike)
		row["buried"] = float(row.get("land_over_base", 0.0)) > BURIED_MOST
		counts["buried_moved"] += int(bool(row["buried"]) and bool(row.get("moved", false)))
		by[1] += int(off or turned)
		by[2] += int(spike)
		counts["by_piece"][row["piece"]] = by
	return {"rows": rows, "counts": counts}

## How far over its base the foot of the way in stands that the model `file` has of its own, drawn `tall` units high; 0 where it has none up there.
static func own_way(file: String, tall: float) -> float:
	var models: Dictionary = (JsonFile.read(MODEL_DOORS) as Dictionary)["models"]
	var known: Dictionary = models.get(file.trim_prefix("res://assets/").trim_suffix(".glb"), {})
	var front: Dictionary = (known.get("faces", {}) as Dictionary).get("front", {})
	var sill: float = float((front.get("opening", {}) as Dictionary).get("sill", 0.0))
	return sill * tall / float((known["size"] as Array)[1]) if sill >= OWN_WAY_LEAST else 0.0

## Where `icon` (a model of root `made`) stands against side `dir` of `room`: off, aside, half (the side's half length), facing_error,
## foot, rise, base_over_floor (the floor its threshold stands at: the room's and the row's `rise`), base_over_land (over the lowest land
## under its box), tall (as drawn), top_over_floor (over the room's own floor).
static func front_of(made: LocalSpaceRoot, icon: PortalIcon, layout: MapLayout, room: String, dir: String) -> Dictionary:
	var placed_room: Transform3D = RectIndex.room_transform(layout, room, MapLayout.WORLD, Vector3i.ZERO)
	var half := Vector2(placed_room.basis.x.length(), placed_room.basis.z.length()) * Grid.SIZE * 0.5
	var normal: Vector3 = {"east": Vector3.RIGHT, "west": Vector3.LEFT, "north": Vector3.FORWARD, "south": Vector3.BACK}[dir]
	var tangent: Vector3 = Vector3.FORWARD if dir in ["east", "west"] else Vector3.RIGHT
	var reach: float = half.x if dir in ["east", "west"] else half.y
	var line: Vector3 = placed_room.origin + normal * reach
	var placed: Transform3D = made.global_transform * icon.transform if made.is_inside_tree() else made.transform * icon.transform
	var box: AABB = ModelFooting.bounds(icon)
	var front: Vector3 = placed * Vector3(box.get_center().x, box.position.y, box.position.z)
	var door: Vector3 = placed.basis * Vector3.FORWARD
	door.y = 0.0
	var bottom: float = INF
	var top: float = -INF
	for corner: int in range(8):
		bottom = minf(bottom, (placed * box.get_endpoint(corner)).y)
		top = maxf(top, (placed * box.get_endpoint(corner)).y)
	var footing: Dictionary = icon.get_meta("footing", {})
	var rise: float = BuildingFront.rise_of(icon.get_meta(BuildingFront.META, {}) as Dictionary)
	var back: Vector3 = placed * Vector3(box.get_center().x, box.position.y, box.end.z)
	# the land under the box's inner samples over its base: a model drawn inside a face (the window's frame is the world's, origin zero)
	var over_base: float = -INF
	var over_land: float = -INF
	for i: int in range(5):
		for k: int in range(5):
			var at: Vector3 = placed * Vector3(lerpf(box.position.x, box.end.x, 0.1 + 0.2 * i), box.position.y, lerpf(box.position.z, box.end.z, 0.1 + 0.2 * k))
			var land: float = layout.ground.at_local(Vector2(at.x, at.z), Vector3i.ZERO)
			over_base = maxf(over_base, land - bottom)
			over_land = maxf(over_land, bottom - land)
	return {"off": snappedf((front - line).dot(normal), 0.01), "back_off": snappedf((back - line).dot(normal), 0.01), "aside": snappedf((front - line).dot(tangent), 0.01),
		"half": snappedf(half.y if dir in ["east", "west"] else half.x, 0.01),
		"facing_error": snappedf(rad_to_deg(door.normalized().angle_to(-normal)), 0.1) if door.length() > 0.001 else 180.0,
		"foot": snappedf(float(footing.get("foot", 0.0)), 0.01), "land_over_base": snappedf(over_base, 0.01), "base_over_floor": snappedf(bottom - placed_room.origin.y - rise, 0.01), "rise": rise,
		"base_over_land": snappedf(over_land, 0.01), "tall": snappedf(top - bottom, 0.01), "top_over_floor": snappedf(top - placed_room.origin.y, 0.01),
		"size": [snappedf(box.size.x, 0.1), snappedf(box.size.y, 0.1), snappedf(box.size.z, 0.1)]}
