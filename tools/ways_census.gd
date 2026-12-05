extends SceneTree

# A census of the ways up and down (worker ways5, 2026-10-18, review points 21, E3, E13, E15, E17): over every room of the map,
#   twice   pairs of exits (A up B, B down A) drawn by both ends (each end builds a piece);
#   gaps    ladders over the ground whose climb leaves face bare, ladders not meeting or short of the face (ladder_fault());
#   edge    ways up or down of a room the land holds whose place stands within EDGE of its room's rectangle;
# and, for the rooms named by --room=ID (repeatable), what each of its ways is and where it stands. Headless, writes nothing.
#
#   ./run.sh --headless --script tools/ways_census.gd -- --map=/path/to/adra.xml [--room=113182 ...] [--list] [--doors] [--looks]
#
# --looks: the looks of the ways over the ground (FEAT.103, GroundWayBuilder.looks()): over all and in the mountains, how each is
# chosen (words, seed, hand, the piece's one look), and per area with 20 ways or more its looks and the largest share.
#
# --doors: every way up or down with a door, its room built: how far the door's object (Hatch_<way>) stands from the way's
# piece -- the ring of stones round its mouth in the land, or a way over the ground's end in the room -- over 0.5 counted.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const EDGE: float = 1.5

func _initialize() -> void:
	call_deferred("run")

## The --looks table (FEAT.103).
static func look_census(rows: Array[Dictionary]) -> void:
	for scope: String in ["all", "mountain"]:
		var looks: Dictionary = {}
		var by: Dictionary = {}
		var total: int = 0
		for row: Dictionary in rows:
			if scope == "mountain" and not bool(row["mountain"]):
				continue
			total += 1
			looks[row["look"]] = int(looks.get(row["look"], 0)) + 1
			by[row["look_by"]] = int(by.get(row["look_by"], 0)) + 1
		print("LOOKS %s: %d ways over the ground; looks %s; chosen by %s" % [scope, total, shares(looks, total), shares(by, total)])
	# A few mountain pairs of each look, to look at.
	var samples: Dictionary = {}
	for row: Dictionary in rows:
		if bool(row["mountain"]) and (samples.get(row["look"], []) as Array).size() < 6:
			if not samples.has(row["look"]):
				samples[row["look"]] = []
			(samples[row["look"]] as Array).append("%s (%s, %s)" % [row["pair"], row["area"], row["look_by"]])
	for look: String in samples:
		print("LOOKS sample %s: %s" % [look, ", ".join(PackedStringArray(samples[look]))])
	var areas: Dictionary = {}
	for row: Dictionary in rows:
		var area: String = str(row["area"])
		if not areas.has(area):
			areas[area] = {}
		(areas[area] as Dictionary)[row["look"]] = int((areas[area] as Dictionary).get(row["look"], 0)) + 1
	var names: Array = areas.keys()
	names.sort()
	for area: String in names:
		var looks: Dictionary = areas[area]
		var total: int = 0
		for n: int in looks.values():
			total += n
		if total >= 20:
			print("LOOKS area %s: %d, %s" % [area, total, shares(looks, total)])

static func shares(counts: Dictionary, total: int) -> String:
	var keys: Array = counts.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(counts[a]) > int(counts[b]))
	var out: PackedStringArray = []
	for key: Variant in keys:
		out.append("%s %d (%d%%)" % [key, counts[key], roundi(100.0 * int(counts[key]) / maxi(total, 1))])
	return ", ".join(out)

## Whether the end `direction` of room `id`, as placed, builds a piece.
static func drawn(anchor: Dictionary) -> bool:
	if anchor.is_empty():
		return false
	if anchor.has("ground_way"):
		return bool(anchor.get("drawn_here", false)) and str((anchor["ground_way"] as Dictionary).get("piece", "arrow")) != "arrow"
	if RoomWays.arrow_only(anchor):
		return false
	return anchor.has("way")

## What is wrong with a ladder way's climb, "" for nothing: a steep stretch (over GroundWays.FACE_GRADE) drawn as stones (bare face), a
## ladder taller than GroundWayBuilder.LADDER_MOST, two ladders not meeting, a climb not reaching its face's foot or top, a ladder's
## foot standing further than GroundWayBuilder.LEAN_MOST off the face (GroundWayBuilder.parts(), climb_stages(): what build() builds).
static func ladder_fault(way: Dictionary) -> String:
	var profile: PackedVector3Array = way["profile"]
	var faces: Array = way.get("faces", [])
	if faces.is_empty():
		return "no faces"
	var bare: float = 0.0
	for part: Array in GroundWayBuilder.parts(profile, faces):
		var first: int = int(part[1])
		var last: int = int(part[2])
		if str(part[0]) == "stones":
			for i: int in range(first, last):
				var rise: float = absf(profile[i + 1].y - profile[i].y)
				if rise / GroundWays.SAMPLE > GroundWays.FACE_GRADE:
					bare += rise
			continue
		if str(part[0]) != "climb":
			continue
		var stages: Array = GroundWayBuilder.climb_stages(profile, first, last)
		var low: float = minf(profile[first].y, profile[last].y)
		var high: float = maxf(profile[first].y, profile[last].y)
		if stages.is_empty() or absf((stages[0][0] as Vector3).y - low) > 0.01 or absf((stages[stages.size() - 1][1] as Vector3).y - high) > 0.01:
			return "climb short of its face (%.1f to %.1f)" % [low, high]
		for k: int in range(stages.size()):
			var foot: Vector3 = stages[k][0]
			var top: Vector3 = stages[k][1]
			if top.y - foot.y > GroundWayBuilder.LADDER_MOST + 0.01:
				return "a ladder of %.1f" % (top.y - foot.y)
			if k > 0 and absf(foot.y - (stages[k - 1][1] as Vector3).y) > 0.01:
				return "a gap between ladders"
			# Its foot off the face: further from every point of the profile than its lean allows (the sheer cuts between are points too).
			var near: float = INF
			for p: Vector3 in profile:
				near = minf(near, Vector2(foot.x - p.x, foot.z - p.z).length())
			if near > GroundWayBuilder.LEAN_MOST + GroundWays.SAMPLE + 0.05:
				return "a ladder off its face"
	return "bare %.1f" % bare if bare > 0.5 else ""

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(2)
		return
	var asked: Array[String] = []
	var listing: bool = false
	var looking: bool = false
	for from_command_line: String in HeadlessWorld.values("room"):
		asked.append(from_command_line)
	listing = listing or HeadlessWorld.flag("list")
	looking = looking or HeadlessWorld.flag("looks")
	var app: MapExplorer = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = catalogue.layout
	var cache: Dictionary = {}
	if looking:
		look_census(GroundWayBuilder.looks(catalogue, overlay, cache))
	var twice: Array[String] = []
	var none: Array[String] = []
	var pairs: int = 0
	var kept_apart: int = 0
	var ledges: Array[String] = []
	var ledges_by_words: int = 0
	var ledge_gap: float = -INF
	var ledge_gap_at: String = ""
	var ladders_by_words: int = 0
	var arrow_ends: int = 0
	var sideways: Array[String] = []
	var gaps: Array[String] = []
	var ladders: int = 0
	var edge_ground: Array[String] = []
	var edge_own: Array[String] = []
	var ways_counted: int = 0
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	for id: String in ids:
		var placed: Dictionary = RoomLayout.placed_ways(catalogue, overlay, id, [], cache)
		for direction: String in ["up", "down"]:
			var anchor: Dictionary = placed.get(direction, {})
			if anchor.is_empty():
				continue
			var far: String = RoomWays.far_end(catalogue, id, direction)
			var back_dir: String = "down" if direction == "up" else "up"
			# A pair, counted once from its way up.
			if direction == "up" and not far.is_empty() and id in ExitRule.of_room(catalogue.rooms, far, back_dir):
				var back: Dictionary = RoomLayout.placed_ways(catalogue, overlay, far, [], cache).get(back_dir, {})
				pairs += 1
				var count: int = int(drawn(anchor)) + int(drawn(back))
				# Rooms of two frames (a way into a space) or two storeys (a column through a floor, a trapdoor to a room below) are never seen
				# together, the window drawing one storey: each end draws its part, not a pair drawn twice.
				var apart_frames: bool = layout.frame_of(far) != layout.frame_of(id) or layout.storey_of(far) != layout.storey_of(id)
				if count == 2 and apart_frames:
					kept_apart += 1
				elif count == 2:
					twice.append("%s up/%s down (%s %s | %s %s)" % [id, far, anchor.get("placed_by", ""), anchor.get("way", ""),
						back.get("placed_by", ""), back.get("way", "")])
				elif count == 0 and not (layout.paths_drawn and layout.path_of(id, direction) != null):
					none.append("%s up/%s down" % [id, far])
			# A sideways climb's piece (PathClimbs) beside the pair's own way.
			if drawn(anchor) and layout.paths_drawn:
				var record: PathRecord = layout.path_of(id, direction)
				if record != null and record.steep and record.dir in ["up", "down"] and not record.climb.is_empty():
					sideways.append("%s %s" % [id, direction])
			if anchor.has("ground_way") and drawn(anchor) and str((anchor["ground_way"] as Dictionary)["piece"]) == "ledge":
				var ledge_way: Dictionary = anchor["ground_way"]
				ledges.append("%s %s->%s rise %.1f" % [id, direction, anchor.get("to", ""), absf(float(ledge_way["rise"]))])
				if str(ledge_way.get("chosen_by", "")) == "words":
					ledges_by_words += 1
				# The shelf's inner edge against the land (GroundWayBuilder.ledge_sections()): how far it stands off it, at the most.
				if bool(ledge_way.get("land", false)):
					for section: Array in GroundWayBuilder.ledge_sections(ledge_way.get("course", PackedVector3Array())):
						var inner: Vector3 = section[0]
						var gap: float = inner.y - layout.ground.at(inner.x, inner.z)
						if gap > ledge_gap:
							ledge_gap = gap
							ledge_gap_at = id
			if anchor.has("ground_way") and drawn(anchor) and str((anchor["ground_way"] as Dictionary)["piece"]) == "ladder" \
					and str((anchor["ground_way"] as Dictionary).get("chosen_by", "")) == "words":
				ladders_by_words += 1
			if RoomWays.arrow_only(anchor) and not anchor.has("ground_way"):
				arrow_ends += 1
			if anchor.has("ground_way") and drawn(anchor) and str((anchor["ground_way"] as Dictionary)["piece"]) == "ladder":
				ladders += 1
				var fault: String = ladder_fault(anchor["ground_way"])
				if not fault.is_empty():
					gaps.append("%s %s %s" % [id, direction, fault])
			# Edge: rooms the land holds, world frame.
			if layout.frame_of(id) == MapLayout.WORLD and layout.ground.land_holds(id) and anchor.has("at") and drawn(anchor):
				ways_counted += 1
				var at: Array = anchor["at"]
				# A way over the ground stands in world units of its room's rectangle; a room's own in its own frame, Grid.SIZE across.
				var half: Vector2 = layout.rect_of(id).size * Grid.SIZE * 0.5 if anchor.has("ground_way") else Vector2.ONE * Grid.SIZE * 0.5
				var off: float = minf(half.x - absf(float(at[0])), half.y - absf(float(at[1])))
				if anchor.has("ground_way"):
					# A way over the ground: both of its ends are its rooms'; the one in this room.
					if off < EDGE:
						edge_ground.append("%s %s %.2f" % [id, direction, off])
				elif off < EDGE:
					edge_own.append("%s %s %.2f (%s)" % [id, direction, off, anchor.get("placed_by", "")])
	print("CENSUS pairs %d, drawn twice %d (columns and other frames %d kept), drawn by neither %d, a way beside a sideways climb's piece %d" % [pairs,
		twice.size(), kept_apart, none.size(), sideways.size()])
	print("CENSUS ledges %d (by words %d), e.g. %s; ladders by words %d" % [ledges.size(), ledges_by_words, ledges.slice(0, 6), ladders_by_words])
	print("CENSUS ledge shelves' inner edge over the land: %.3f at the most (%s)" % [ledge_gap, ledge_gap_at])
	print("CENSUS arrow ends of a room's own way (walked by the drawn piece) %d" % arrow_ends)
	print("CENSUS ladders over the ground %d, with a gap (bare face, ladders not meeting, short of the face, off it) %d" % [ladders, gaps.size()])
	print("CENSUS drawn ways of land rooms %d, within %.1f of the edge: over the ground %d, the room's own %d" % [ways_counted, EDGE,
		edge_ground.size(), edge_own.size()])
	if listing:
		print("twice: ", twice.slice(0, 40))
		print("neither: ", none.slice(0, 20))
		print("sideways: ", sideways.slice(0, 20))
		print("gaps: ", gaps.slice(0, 30))
		print("edge (ground): ", edge_ground.slice(0, 30))
		print("edge (own): ", edge_own.slice(0, 30))
	if HeadlessWorld.flag("doors"):
		await door_census(catalogue, overlay)
	for id: String in asked:
		if not catalogue.rooms.has(id):
			print("ROOM %s: not on the map" % id)
			continue
		var cell: Vector3i = layout.cell_of(id)
		print("ROOM %s %s cell %s frame %s rect %s realised %s land %s stand %.2f" % [id, catalogue.rooms[id].get("name", ""), cell,
			layout.frame_of(id), layout.rect_of(id), layout.realised(id), layout.ground.land_holds(id), layout.ground.stand_height(id)])
		var placed: Dictionary = RoomLayout.placed_ways(catalogue, overlay, id, [], cache)
		for direction: String in placed:
			var anchor: Dictionary = placed[direction]
			var far: String = RoomWays.far_end(catalogue, id, direction)
			var row: Dictionary = {}
			for key: String in ["way", "placed_by", "at", "facing", "size", "drawn_here", "facing_way", "to", "border", "reach"]:
				if anchor.has(key):
					row[key] = anchor[key]
			row["far"] = far
			row["far_cell"] = layout.cell_of(far) if not far.is_empty() else null
			row["drawn"] = drawn(anchor)
			if anchor.has("ground_way"):
				var way: Dictionary = anchor["ground_way"]
				row["piece"] = way["piece"]
				row["rise"] = snappedf(float(way["rise"]), 0.01)
				row["run"] = snappedf(float(way["run"]), 0.01)
				row["face"] = way["face"]
				var heights: Array = []
				for p: Vector3 in way["profile"] as PackedVector3Array:
					heights.append(snappedf(p.y, 0.1))
				row["profile"] = heights
			print("  %s: %s" % [direction, row])
		# Built as the game builds it: each GroundWay piece and the triangles of its mesh.
		var view := MapRoomView.new()
		view.build_map_room(catalogue, overlay, id)
		root.add_child(view)
		for node: Node in view.find_children("GroundWay", "", true, false):
			var triangles: int = 0
			for mesh_view: Node in node.find_children("*", "MeshInstance3D", true, false):
				var mesh: Mesh = (mesh_view as MeshInstance3D).mesh
				if mesh is ArrayMesh and (mesh as ArrayMesh).get_surface_count() > 0:
					triangles += ((mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			print("  built %s: %d triangles" % [node.get_meta("piece", ""), triangles])
		view.queue_free()
		for piece: Dictionary in PathClimbPieces.pieces(catalogue, overlay, id):
			var way: Dictionary = piece["way"]
			var record: PathRecord = piece["record"]
			print("  path climb side %d %s piece %s rise %.2f run %.2f face %s climb %s" % [int(piece["side"]), piece["direction"], way["piece"],
				float(way["rise"]), float(way["run"]), way["face"], record.climb])
	quit(0)

## The middle of everything a node draws, in the view's frame (x, z), or NAN where it draws nothing.
static func drawn_middle(view: Node3D, node: Node) -> Vector2:
	var box := AABB()
	var any: bool = false
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_view := child as MeshInstance3D
		if mesh_view.mesh == null:
			continue
		var placed: AABB = view.global_transform.affine_inverse() * mesh_view.global_transform * mesh_view.mesh.get_aabb()
		box = placed if not any else box.merge(placed)
		any = true
	if node is MeshInstance3D and not any:
		var own := node as MeshInstance3D
		if own.mesh != null:
			box = view.global_transform.affine_inverse() * own.global_transform * own.mesh.get_aabb()
			any = true
	return Vector2(box.get_center().x, box.get_center().z) if any else Vector2(NAN, NAN)

func door_census(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var apart: Array[String] = []
	var measured: int = 0
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	for id: String in ids:
		var exits: Dictionary = catalogue.exits_of(id)
		var doors: Array[String] = []
		for direction: String in ["up", "down"]:
			var entry: Dictionary = exits.get(direction, {})
			if MapPresentation.visible_exit(entry) and "DOOR" in entry.get("flags", []):
				doors.append(direction)
		if doors.is_empty():
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		for direction: String in doors:
			var hatch: Node = view.get_node_or_null("Hatch_" + direction)
			if hatch == null:
				continue
			var door: Vector2 = drawn_middle(view, hatch)
			if is_nan(door.x):
				continue
			var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
			var piece := Vector2(NAN, NAN)
			if anchor.has("ground_way"):
				var end: Vector3 = RoomGroundFrame.from_ground(view, RoomLayout.point(anchor))
				piece = Vector2(end.x, end.z)
			else:
				var ring: Node = null
				for node: Node in view.find_children("Mouth", "", true, false):
					if str(node.get_meta(&"way_direction", "")) == direction:
						ring = node
				if ring != null:
					piece = drawn_middle(view, ring)
			if is_nan(piece.x):
				continue
			measured += 1
			if door.distance_to(piece) > 0.5:
				apart.append("%s %s %.2f" % [id, direction, door.distance_to(piece)])
		view.queue_free()
		await process_frame
	print("CENSUS doors on ways up or down measured %d, the door apart from the way's piece (> 0.5) %d: %s" % [measured, apart.size(),
		apart.slice(0, 12)])

