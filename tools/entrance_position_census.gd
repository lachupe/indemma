extends SceneTree

# Where every way in's entrance piece stands against the room it is entered from (the user, 2026-11-15: "One of the most critical
# issues is the position of instance entrances - they were placed in the middle of the parent room, or even outside of parent room"):
# for every horizontal way from a room of the world into an instance (its front Portal and its side doors, look "model") the piece
# built as the window builds it (LocalSpaceRoot.configure() / configure_portal(), ModelFooting.seat()), and for every miniature the
# door of the room its main way comes to, measured against the side line of the room outside:
#   off          units from the side line to the piece's front (its door face, -Z), positive beyond the line, negative inside the room
#   aside, half  units along the line from the side's middle, and the side's half length
#   facing_error degrees between the piece's door and the way back into the room
# and one bucket a way:
#   edge      the front on the side line (within EDGE), between the side's ends, facing the room
#   shallow   the front inside the room by no more than DEEP (a facade, a door spot against the side)
#   middle    the front further inside the room than DEEP: the piece stands in the room
#   outside   the front beyond the line by more than EDGE (a gap between room and piece), or past the side's ends
#   wrong_side the piece turned more than TURNED from the way into the room
#   set_back  a seated cave mouth in the rock face the bake raised behind the side, its pocket laid from the line (up to SET_BACK past it)
#   against_side a miniature standing inside the room, its back on the way's side line and its door toward the room
#   undrawn   no piece is drawn at all: exactly the bake's `none` rows (fact wayin.drawn's drawn check: `undrawn_not_none`, `none_drawn`)
# Each row keeps what placed it (`by`, `footprint_by`, `inside`, the bake's `stood`, the game's `inset`, `sized`, `hand_at`), so a
# bucket is traced to its code. Headless; writes --out.
#
#   ./run.sh --headless --script tools/entrance_position_census.gd -- --map=MAP.xml --out=FILE
#
# tests/entrance_position_smoke.gd holds the counts (tests/entrance_position_ratchet.json): they only fall.

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

## A front within this of the side line (units) stands on it.
const EDGE: float = 1.0
## A front further inside the room than this stands in the room, not at its side (FIX.520, Fable 2026-11-14: a facade is at most 3 deep).
const DEEP: float = 3.0
## A piece turned further than this (degrees) from the way into the room faces another side.
const TURNED: float = 45.0
## A seated mouth this far past the line (units, a quarter of a cell and the frame's lip) is set back in its face, not outside.
const SET_BACK: float = 4.5
const BUCKETS: Array[String] = ["edge", "set_back", "against_side", "shallow", "middle", "outside", "wrong_side", "undrawn"]

func _initialize() -> void:
	var map_path: String = HeadlessWorld.require()
	var out: String = HeadlessWorld.argument("out", "")
	if map_path.is_empty() or out.is_empty():
		push_error("entrance_position_census: --map= and --out= are needed")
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
	print("entrance_position_census: %s" % JSON.stringify(census["counts"], "", true))
	quit(0)

## Every way measured: {"rows": [...], "counts": {ways, <bucket>: n ..., "skipped": {why: n}, "by": {"<kind>/<bucket>": n}}}.
static func measure(tree: SceneTree, catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	var rows: Array[Dictionary] = []
	var skipped: Dictionary = {}
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		var display: String = str(record.get("display", ""))
		if layout.miniature_space(id):
			var row: Dictionary = miniature_row(layout, catalogue, id)
			if row.has("skip"):
				skipped[row["skip"]] = int(skipped.get(row["skip"], 0)) + 1
			else:
				rows.append(row)
			continue
		if display != "portal":
			continue
		for portal: Dictionary in layout.portals_of(id):
			var room: String = str(portal["room"])
			var dir: String = str(portal["dir"])
			var why: String = ""
			if str(portal["look"]) != "model":
				why = "look_" + str(portal["look"])
			elif not dir in MapLayout.HORIZONTAL:
				why = "vertical"
			elif not catalogue.rooms.has(room):
				why = "from_inside_a_space"
			if not why.is_empty():
				skipped[why] = int(skipped.get(why, 0)) + 1
				continue
			var made := LocalSpaceRoot.new()
			tree.root.add_child(made)
			if bool(portal["front"]):
				made.configure(catalogue, overlay, id, buildings, Vector3i.ZERO, layout.frame_of(room))
				made.follow("")
			else:
				made.configure_portal(catalogue, overlay, portal, buildings, Vector3i.ZERO, layout.frame_of(room))
			var edge: Dictionary = EdgeWays.portal_on(catalogue, overlay, room, dir, null, str(id))
			var piece: String = str(edge.get("piece", ""))
			var shown: PortalIcon = made.icon
			if piece == "town" and made.get_node_or_null("CityGate") is PortalIcon:
				shown = made.get_node_or_null("CityGate") as PortalIcon
			var row: Dictionary = {"key": "%s %s" % [room, dir], "space": str(id), "room": room, "dir": dir, "kind": "front" if bool(portal["front"]) else "side",
				"name": str(catalogue.rooms[room].get("name", "")), "by": str(portal.get("by", "")), "piece": piece, "mouth": str(edge.get("mouth", "")),
				"footprint_by": str(record.get("footprint_by", "")) if bool(portal["front"]) else "", "inside": bool(record.get("inside", false)) if bool(portal["front"]) else bool(portal.get("inside", false)),
				"sized": portal.has("sized"), "hand_at": portal.has("hand_at"), "frame": str(layout.frame_of(room))}
			row["drawn"] = str(CaveMouth.drawn_of(catalogue, record, portal).get("drawn", ""))   # the bake's word (fact wayin.drawn)
			row["elsewhere"] = drawn_elsewhere(catalogue, str(row["drawn"]), "%s:%s" % [room, dir])
			if shown == null or shown.pieces.is_empty():
				row["bucket"] = "undrawn"
			else:
				row["icon"] = str(shown.kind)
				var door_at := Vector2(NAN, NAN)
				if shown.has_meta("mouth_front"):
					door_at = Vector2(float(shown.get_meta(CaveMouth.MIDDLE, 0.0)), float(shown.get_meta("mouth_front")))
				row.merge(against(made.transform * shown.transform, ModelFooting.bounds(shown), layout, room, dir, door_at))
				var stood: Variant = shown.get_meta(&"front_stand") if shown.has_meta(&"front_stand") else null
				if stood is Dictionary:
					row["stood"] = "inside" if bool((stood as Dictionary).get("inside", false)) else "beyond"
					# the bake's `gap`: a front stood that far past the line on purpose, off the water at the line
					row["off"] = snappedf(float(row["off"]) - float((stood as Dictionary).get("gap", 0.0)), 0.01)
				if shown.has_meta("inset"):
					row["inset"] = snappedf(float(shown.get_meta("inset")), 0.01)
				row["bucket"] = bucket_of(row)
				# A seated mouth stands in the face the bake raised behind the side, its pocket of floor laid from the line to it
				# (bake/planes/mouth_land.py: the seat's `out`): set back, not outside, up to SET_BACK past the line.
				if row["bucket"] == "outside" and row.has("inset") and float(row["off"]) <= SET_BACK and absf(float(row["aside"])) <= float(row["half"]):
					row["bucket"] = "set_back"
			made.free()
			rows.append(row)
	var counts: Dictionary = {"ways": rows.size(), "skipped": skipped, "by": {}}
	for name: String in BUCKETS:
		counts[name] = 0
	# the drawn check of fact wayin.drawn: the ways that draw nothing are exactly the bake's `none` rows (a way the bake gave another word
	# that drew nothing, or a `none` that drew something, is listed; a way another draws, drawn_elsewhere(), is neither)
	counts["undrawn_not_none"] = []
	counts["none_drawn"] = []
	for row: Dictionary in rows:
		counts[row["bucket"]] += 1
		if row.has("drawn") and not bool(row.get("elsewhere", false)) and (row["bucket"] == "undrawn") != (str(row["drawn"]) == "none"):
			(counts["undrawn_not_none" if row["bucket"] == "undrawn" else "none_drawn"] as Array).append("%s %s" % [row["key"], row["drawn"]])
		var key: String = "%s/%s" % [row["kind"], row["bucket"]]
		counts["by"][key] = int((counts["by"] as Dictionary).get(key, 0)) + 1
	return {"rows": rows, "counts": counts}

## Whether the way "room:side" `key` whose bake's word is `word` is drawn by another than its own icon: the waterfall's opening
## (`fall_opening`: Waterfalls), or one house's model standing at its other front (`front` with the building row's `with`, ADR 0163).
static func drawn_elsewhere(catalogue: MapCatalogue, word: String, key: String) -> bool:
	if word == "fall_opening":
		return true
	var seats: Variant = KeptClear.mouth_seats(catalogue)
	var row: Variant = ((seats as Dictionary).get("buildings", {}) as Dictionary).get(key) if seats is Dictionary else null
	return word == "front" and row is Dictionary and (row as Dictionary).has("with")

## The bucket of a measured row (off, aside, half, facing_error).
static func bucket_of(row: Dictionary) -> String:
	if float(row["facing_error"]) > TURNED:
		return "wrong_side"
	if float(row["off"]) > EDGE or absf(float(row["aside"])) > float(row["half"]):
		return "outside"
	if float(row["off"]) < -DEEP:
		return "middle"
	if float(row["off"]) < -EDGE:
		return "shallow"
	return "edge"

## Where a box `box` placed by `placed` (its door -Z) stands against side `dir` of the world's room `room`: off, aside, half,
## facing_error, and how far it reaches into the room (`reach_in`, units inside the line of its deepest corner).
## `door_at`: the piece's own opening in its frame (x across, z its front) where it is not the box's front face (a dressed cave's mouth
## behind its apron), NAN for the box's.
static func against(placed: Transform3D, box: AABB, layout: MapLayout, room: String, dir: String, door_at: Vector2 = Vector2(NAN, NAN)) -> Dictionary:
	var front: Vector3 = placed * Vector3(box.get_center().x if is_nan(door_at.x) else door_at.x, box.position.y, box.position.z if is_nan(door_at.y) else door_at.y)
	var door: Vector3 = placed.basis * Vector3.FORWARD
	var found: Dictionary = point_against(front, door, layout, room, dir)
	var line: Dictionary = side_line(layout, room, dir)
	var deepest: float = INF
	for corner: int in range(8):
		deepest = minf(deepest, ((placed * box.get_endpoint(corner)) - (line["at"] as Vector3)).dot(line["normal"]))
	found["reach_in"] = snappedf(maxf(-deepest, 0.0), 0.01)
	found["size"] = [snappedf(box.size.x, 0.1), snappedf(box.size.z, 0.1)]
	return found

## The side `dir` of the world's room `room`: {"at": its middle, "normal", "tangent", "half": half its length}.
static func side_line(layout: MapLayout, room: String, dir: String) -> Dictionary:
	var placed_room: Transform3D = RectIndex.room_transform(layout, room, layout.frame_of(room), Vector3i.ZERO)   # the room in its own frame (a way from inside a miniature: the body in it)
	var half := Vector2(placed_room.basis.x.length(), placed_room.basis.z.length()) * Grid.SIZE * 0.5
	var normal: Vector3 = {"east": Vector3.RIGHT, "west": Vector3.LEFT, "north": Vector3.FORWARD, "south": Vector3.BACK}[dir]
	var across: bool = dir in ["east", "west"]
	return {"at": placed_room.origin + normal * (half.x if across else half.y), "normal": normal,
		"tangent": Vector3.FORWARD if across else Vector3.RIGHT, "half": half.y if across else half.x}

## A point `front` whose door looks along `door`, against side `dir` of `room`: off, aside, half, facing_error.
static func point_against(front: Vector3, door: Vector3, layout: MapLayout, room: String, dir: String) -> Dictionary:
	var line: Dictionary = side_line(layout, room, dir)
	var normal: Vector3 = line["normal"]
	door.y = 0.0
	return {"off": snappedf((front - (line["at"] as Vector3)).dot(normal), 0.01), "aside": snappedf((front - (line["at"] as Vector3)).dot(line["tangent"]), 0.01),
		"half": snappedf(float(line["half"]), 0.01),
		"facing_error": snappedf(rad_to_deg(door.normalized().angle_to(-normal)), 0.1) if door.length() > 0.001 else 180.0}

## A miniature's main way: the door of the room the way comes to (its side back to the room outside), drawn in the world, against
## the side of the room outside the way leaves by. {"skip": why} where it has no horizontal way from a room of the world.
static func miniature_row(layout: MapLayout, catalogue: MapCatalogue, id: StringName) -> Dictionary:
	var way: Dictionary = layout.front_way(id)
	var room: String = str(way.get("room", ""))
	var dir: String = str(way.get("dir", ""))
	var to: String = str(way.get("to", ""))
	if room.is_empty() or not catalogue.rooms.has(room) or not catalogue.rooms.has(to):
		return {"skip": "miniature_no_way"}
	if not dir in MapLayout.HORIZONTAL:
		return {"skip": "miniature_vertical"}
	if layout.frame_of(room) != MapLayout.WORLD or layout.drawn_frame(id) != MapLayout.WORLD:
		return {"skip": "miniature_nested"}
	var side: int = MapLayout.HORIZONTAL.find(dir)
	var arrive: int = int(way.get("door", -1))
	if arrive < 0:
		arrive = (side + 2) % 4
	var there: Transform3D = RectIndex.room_transform(layout, to, MapLayout.WORLD, Vector3i.ZERO)
	var enter: Vector3 = there * RectIndex.door_local(layout, to, arrive)
	var record: Dictionary = layout.space(id)
	var row: Dictionary = {"key": "%s %s" % [room, dir], "space": str(id), "room": room, "dir": dir, "kind": "miniature",
		"name": str(catalogue.rooms[room].get("name", "")), "by": "front", "piece": "window", "mouth": "",
		"footprint_by": str(record.get("footprint_by", "")), "inside": bool(record.get("inside", false)), "sized": false, "hand_at": false}
	row.merge(point_against(enter, there.basis * RectIndex.side_normal(arrive), layout, room, dir))
	# Its body: the footprint (cells of the world, x east, y north) against the side line, `body` [nearest, furthest] units past it.
	var fit: Dictionary = record.get("front_fit", {})
	if fit.get("at") is Vector2 and fit.get("size") is Vector2:
		var normal := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
		var line: float = layout.centre_of(room).dot(normal) + absf(layout.dims_of(room).dot(normal)) * 0.5
		var middle: float = (fit["at"] as Vector2).dot(normal)
		var deep: float = absf((fit["size"] as Vector2).dot(normal.abs())) * 0.5
		row["body"] = [snappedf((middle - deep - line) * Grid.SIZE, 0.01), snappedf((middle + deep - line) * Grid.SIZE, 0.01)]
	row["bucket"] = bucket_of(row)
	# A miniature standing in the room it is entered from, its back on the way's side line, its door facing the room: the place itself
	# stands against its side (decided by Fable, 2026-11-15: a miniature is the place, walked into; its body is what stands at the side).
	if row["bucket"] in ["middle", "shallow"] and row.has("body") and absf(float(row["body"][1])) <= EDGE:
		row["bucket"] = "against_side"
	return row
