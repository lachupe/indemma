# ticket: FIX.296
extends "res://tools/lib/tool_base.gd"

# A census of rock standing in a line along a side of a hill or mountain room (FIX record of 2026-10-25, FEAT.91 follow-up; the
# user: "I am still seeing a lot of rock-lines ... There are still lots of them on the edge of a cliff or high hill"). The rooms are
# built as the game builds them, around centres spread over the hills and the mountains; for every side of a hill or mountain room
# built, the rock pieces standing in the band along it (RIM_BAND from the cell line) are counted by their source (the node they are
# drawn in: a side's barrier Barrier<side>_<accent>, the face dressing face_*, the room's terrain dressing Terrain_*, anything else
# by its name), and the side is a line where they fill LINE_BINS of the side's BINS stretches. And what the land does there: the
# step across the side at CLIFF_ALONG's five points (the most between INSIDE_AT and ACROSS_AT: the face wanders off the line), a
# storey (Grid.LEVEL_HEIGHT) or more at four of them "storey", more than ACCENT_DROP at four "drop", at one to three "part",
# else "level"; cliff_side() itself as "face". Headless, writes nothing.
#
# And how each closed side of a hill, mountain or water room built reads (MAPEDIT.111-117: blocked sides that looked open): "barrier"
# where its border stands READ_PIECES pieces at least (rim stones not counted), else "face" where cliff_side() makes the land its
# border, "face low" where that face's step is under READ_TALL at most of its points, else "nothing". "reads open": nothing and face low.
#
#   tools/godot_slot.sh ./run.sh --headless --script tools/rim_rocks_census.gd -- --map=$(tools/store_paths.py map) [--centres=N]
#       [--rooms=ID,ID]  (only those rooms' windows, each side printed)

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const FiguresProbe = preload("res://tools/figures_ground_probe.gd")

## How far in from the cell line a piece is on the side's rim; how many stretches the side is cut in, how many must hold one.
const RIM_BAND: float = 5.5
const BINS: int = 8
const LINE_BINS: int = 5
## Pieces lower than this are stones, not counted as a line.
const STONE_TALL: float = 0.6
## Where the land is read just inside the side and across it, from the cell line (the face may stand off the line).
const INSIDE_AT: Array[float] = [1.5, 3.0, 5.0]
const ACROSS_AT: Array[float] = [2.5, 5.0, 8.0]
## A closed side reads as closed by its border from this many pieces, by its face from this step.
const READ_PIECES: int = 4
const READ_TALL: float = 4.5
const HIGH: Array[String] = ["HILLS", "MOUNTAINS"]

var app: MapExplorer
var sides_seen: Dictionary = {}
## land class -> {"sides", "lined", "pieces", source -> lined sides}
var table: Dictionary = {}
var examples: Dictionary = {}
var verbose: bool = false
## group ("hills and mountains", "water") -> read -> sides
var reads: Dictionary = {}

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var centres_most: int = 120
	var only: PackedStringArray = []
	centres_most = int(HeadlessWorld.argument("centres", str(centres_most)))
	only = HeadlessWorld.list("rooms", only)
	verbose = not only.is_empty()
	app = HeadlessWorld.open_world(self, "rim_rocks_census")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var map: MapCatalogue = app.catalogue
	var high: Array[String] = []
	for key: Variant in map.rooms:
		var id: String = str(key)
		if map.drawn(id) and PlaceFloor.terrain_of(map, id) in ["HILLS", "MOUNTAINS"]:
			high.append(id)
	high.sort()
	var centres: Array[String] = []
	if not only.is_empty():
		centres.assign(only)
	else:
		var stride: int = maxi(1, high.size() / maxi(centres_most, 1))
		for i: int in range(0, high.size(), stride):
			centres.append(high[i])
	print("RR hill and mountain rooms %d, centres %d" % [high.size(), centres.size()])
	app.window.radius = 2
	for id: String in centres:
		if not app.navigator.request_room(id, true):
			continue
		await FiguresProbe.settle(self, app)
		for view: MapRoomView in app.window.views.values():
			if view == null or not view.is_visible_in_tree() or not view.surfaced:
				continue
			if only.is_empty() and not PlaceFloor.terrain_of(map, view.id) in HIGH + Vocab.terrain("water"):
				continue
			if not only.is_empty() and not view.id in only:
				continue
			census_view(map, view)
	report()
	end_test(0)

## Each side of `view` not counted before: its rim's rock pieces by source, and the land across it.
func census_view(map: MapCatalogue, view: MapRoomView) -> void:
	var open: Array = TerrainPlacing.open_sides_of(map, view.id, DiscoveryPolicy.of(map))
	var pieces: Array = rock_pieces(view)
	for side: int in range(4):
		var key: String = view.id + ":" + str(side)
		if sides_seen.has(key):
			continue
		sides_seen[key] = true
		if side < open.size() and bool(open[side]):
			continue
		read_side(map, view, side)
		if not verbose and not PlaceFloor.terrain_of(map, view.id) in HIGH:
			continue
		var land: String = land_class(view, side)
		var normal: Vector3 = view.normals[side]
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var line: Vector3 = normal * Grid.SIZE * 0.5
		var by_source: Dictionary = {}
		var bins_of: Dictionary = {}
		for piece: Array in pieces:
			var at: Vector3 = piece[0]
			var tall: float = piece[1]
			var source: String = piece[2]
			var inward: float = (line - at).dot(normal)
			if inward < -0.5 or inward > RIM_BAND or tall < STONE_TALL:
				continue
			var along: float = at.dot(tangent)
			if absf(along) > Grid.SIZE * 0.5:
				continue
			by_source[source] = int(by_source.get(source, 0)) + 1
			var bins: Dictionary = bins_of.get(source, {})
			bins[clampi(int((along + Grid.SIZE * 0.5) / Grid.SIZE * BINS), 0, BINS - 1)] = true
			bins_of[source] = bins
		var row: Dictionary = table.get(land, {"sides": 0, "lined": 0, "pieces": 0, "sources": {}})
		row["sides"] = int(row["sides"]) + 1
		var lined: bool = false
		var all_bins: Dictionary = {}
		for source: String in by_source:
			row["pieces"] = int(row["pieces"]) + int(by_source[source])
			for b: Variant in bins_of[source]:
				all_bins[b] = true
			if (bins_of[source] as Dictionary).size() >= LINE_BINS:
				var sources: Dictionary = row["sources"]
				sources[source] = int(sources.get(source, 0)) + 1
				lined = true
		if all_bins.size() >= LINE_BINS:
			row["lined"] = int(row["lined"]) + 1
			var list: Array = examples.get(land, [])
			if list.size() < 12:
				list.append("%s %s %s" % [view.id, Grid.SIDES[side], str(by_source)])
			examples[land] = list
		table[land] = row
		if verbose:
			var rim: Dictionary = RoomBorders.rim_rule(Placement.view_ground(view), line, normal)
			var drawn: Dictionary = {}
			for found: Node in view.find_children("Barrier*", "MultiMeshInstance3D", true, false):
				if BarrierFacts.side_of(found) == side:
					var accent: String = BarrierFacts.accent_of(found)
					drawn[accent] = int(drawn.get(accent, 0)) + BatchPoses.of(found).size()
			# where the side's barrier pieces stand: inward from the cell line, the piece's foot and top against the ground under it
			var back: Transform3D = view.global_transform.affine_inverse()
			var ground_at: Callable = Placement.view_ground(view)
			for found: Node in view.find_children("Barrier*", "MultiMeshInstance3D", true, false):
				var batch := found as MultiMeshInstance3D
				if BarrierFacts.side_of(batch) != side:
					continue
				var box: AABB = batch.multimesh.mesh.get_aabb() if batch.multimesh != null and batch.multimesh.mesh != null else AABB()
				var frame: Transform3D = back * batch.global_transform
				for placed: Variant in BatchPoses.of(batch):
					var place: Transform3D = frame * (placed as Transform3D)
					var top: float = (place * (box.position + Vector3(box.size.x * 0.5, box.size.y, box.size.z * 0.5))).y
					print("RR   piece in %.1f along %.1f foot %.2f top %.2f ground %.2f" % [(line - place.origin).dot(normal),
						place.origin.dot(tangent), place.origin.y, top, float(ground_at.call(place.origin))])
			print("RR kind %s across %s" % [str(MapPresentation.boundary(map, app.overlay, view.id, side).get("kind", "")), str(map.layout.beside(view.id, side).map(func(o: Variant) -> String: return str(o) + ":" + PlaceFloor.terrain_of(map, str(o))))])
			print("RR %s %s %s land %s rim closed %s steps %s open %s; rock %s; drawn %s" % [view.id, Grid.SIDES[side],
				PlaceFloor.terrain_of(map, view.id), land, str(rim["closed"]), str(rim["steps"]), str(rim["open"]), str(by_source), str(drawn)])

## How closed side `side` of `view` reads (see the head), counted in `reads`.
func read_side(map: MapCatalogue, view: MapRoomView, side: int) -> void:
	var pieces: int = 0
	for found: Node in view.find_children("Barrier*", "MultiMeshInstance3D", true, false):
		if BarrierFacts.side_of(found) == side and BarrierFacts.accent_of(found) != RoomBorders.RIM_STONE:
			pieces += BatchPoses.of(found).size()
	var read: String = "nothing"
	if pieces >= READ_PIECES:
		read = "barrier"
	elif RoomBorders.cliff_side(view, side, app.catalogue, app.overlay) or closed_by_rim(view, side):
		var tall: int = 0
		var ground: Callable = Placement.view_ground(view)
		var normal: Vector3 = view.normals[side]
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var line: Vector3 = normal * Grid.SIZE * 0.5
		for along: float in CliffSide.CLIFF_ALONG:
			var step: float = 0.0
			for d: float in INSIDE_AT:
				for e: float in ACROSS_AT:
					step = maxf(step, absf(float(ground.call(line - normal * d + tangent * along)) - float(ground.call(line + normal * e + tangent * along))))
			if step >= READ_TALL:
				tall += 1
		read = "face" if tall >= CliffSide.CLIFF_POINTS else "face low"
	var group: String = "water" if PlaceFloor.terrain_of(map, view.id) in Vocab.terrain("water") else "hills and mountains"
	var row: Dictionary = reads.get(group, {})
	row[read] = int(row.get(read, 0)) + 1
	reads[group] = row
	if verbose:
		print("RR read %s %s %s (%d pieces)" % [view.id, Grid.SIDES[side], read, pieces])

## Whether the rim rule (RoomBorders.rim_rule(), at CliffSide.LAND_STEP) closes `view`'s side `side`.
func closed_by_rim(view: MapRoomView, side: int) -> bool:
	var normal: Vector3 = view.normals[side]
	var args: Array = [Placement.view_ground(view), normal * Grid.SIZE * 0.5, normal]
	var borders := RoomBorders.new()
	args.append(CliffSide.LAND_STEP * CliffSide.land_scale(app.catalogue, view.id))
	return bool((borders.callv("rim_rule", args) as Dictionary)["closed"])

## The class of the land across `view`'s side `side` (see the head).
func land_class(view: MapRoomView, side: int) -> String:
	if RoomBorders.cliff_side(view, side, app.catalogue, app.overlay):
		return "face"
	var ground: Callable = Placement.view_ground(view)
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var line: Vector3 = normal * Grid.SIZE * 0.5
	var storey: int = 0
	var dropped: int = 0
	var sign_sum: float = 0.0
	for along: float in CliffSide.CLIFF_ALONG:
		# the land's step anywhere in the rim's reach (its face wanders off the cell line): the most between a point inside and one across
		var step: float = 0.0
		for d: float in INSIDE_AT:
			for e: float in ACROSS_AT:
				var one: float = float(ground.call(line - normal * d + tangent * along)) - float(ground.call(line + normal * e + tangent * along))
				if absf(one) > absf(step):
					step = one
		sign_sum += step
		if absf(step) >= Grid.LEVEL_HEIGHT:
			storey += 1
		if absf(step) > CliffSide.LAND_STEP:
			dropped += 1
	var way: String = " high" if sign_sum > 0.0 else " low"
	if storey >= CliffSide.CLIFF_POINTS:
		return "storey" + way
	if dropped >= CliffSide.CLIFF_POINTS:
		return "drop" + way
	if dropped > 0:
		return "part" + way
	return "level"

## Every rock piece drawn in `view` as [position in the view's frame, height, source].
func rock_pieces(view: MapRoomView) -> Array:
	var out: Array = []
	var back: Transform3D = view.global_transform.affine_inverse()
	for found: Node in view.find_children("*", "MultiMeshInstance3D", true, false):
		var node := found as MultiMeshInstance3D
		if node.multimesh == null or node.multimesh.mesh == null or not node.is_visible_in_tree():
			continue
		var source: String = source_of(node)
		if source.is_empty():
			continue
		var box: AABB = node.multimesh.mesh.get_aabb()
		var frame: Transform3D = back * node.global_transform
		# the instances' transforms from the batch's meta (a headless run's multimesh keeps none)
		var placements: Array = BatchPoses.of(node)
		for i: int in range(placements.size()):
			var place: Transform3D = frame * (placements[i] as Transform3D)
			var tall: float = (place.basis * Vector3(0.0, box.size.y, 0.0)).length()
			out.append([place.origin, tall, source])
	for batch: DrawnBatch in view.dressing.batches if view.is_visible_in_tree() else ([] as Array[DrawnBatch]):
		if batch.tones.is_empty() or batch.mesh == null:
			continue
		for pose: Transform3D in batch.poses():
			out.append([pose.origin, (pose.basis * Vector3(0.0, batch.mesh.get_aabb().size.y, 0.0)).length(), "terrain:" + batch.kind])
	for found: Node in view.find_children("*", "MeshInstance3D", true, false):
		var node := found as MeshInstance3D
		if node.mesh == null or not node.is_visible_in_tree() or not rocky_name(String(node.name) + " " + node.mesh.resource_name):
			continue
		var place: Transform3D = back * node.global_transform
		out.append([place.origin, (place.basis * Vector3(0.0, node.mesh.get_aabb().size.y, 0.0)).length(), "mesh:" + String(node.get_parent().name)])
	return out

## The source of a batch of rock, or "" where it is no rock.
func source_of(node: MultiMeshInstance3D) -> String:
	var name: String = String(node.name)
	var facts: BarrierFacts = BarrierFacts.of(node)
	if facts != null:
		var accent: String = facts.accent
		if accent in ["rocks", "lip", "cairns", "wall", "city_wall"] or accent.begins_with("face_stone") or accent.begins_with("cleft") \
				or facts.door:
			return "barrier:" + accent
		if accent.begins_with("face_"):
			return ""
		return "" if not rocky_name(accent) else "barrier:" + accent
	if rocky_name(name):
		return "other:" + name
	return ""

func rocky_name(name: String) -> bool:
	return RegEx.create_from_string("(?i)rock|boulder|crag|outcrop|stone|cairn|scree|slab|tor\\b").search(name) != null

func report() -> void:
	print("RR land class: closed sides, sides with a line of rock (>= %d of %d stretches), pieces in the rim band; lined sides by source" % [LINE_BINS, BINS])
	var classes: Array = table.keys()
	classes.sort()
	for land: String in classes:
		var row: Dictionary = table[land]
		print("RR   %-12s sides %5d  lined %5d  pieces %6d  %s" % [land, int(row["sides"]), int(row["lined"]), int(row["pieces"]), str(row["sources"])])
	for land: String in classes:
		for line: String in examples.get(land, []):
			print("RR   e.g. %-12s %s" % [land, line])
	print("RR closed sides by how they read (barrier >= %d pieces; face; face low: under %.1f; nothing)" % [READ_PIECES, READ_TALL])
	for group: String in reads:
		var row: Dictionary = reads[group]
		var total: int = 0
		for read: String in row:
			total += int(row[read])
		print("RR   %-20s sides %5d  barrier %5d  face %5d  face low %5d  nothing %5d  reads open %5d" % [group, total,
			int(row.get("barrier", 0)), int(row.get("face", 0)), int(row.get("face low", 0)), int(row.get("nothing", 0)),
			int(row.get("face low", 0)) + int(row.get("nothing", 0))])
	print("RR done")
