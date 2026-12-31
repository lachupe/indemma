# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const RoomSignatures = preload("res://tools/room_signatures.gd")
const PropsPlacedDump = preload("res://tools/props_placed_dump.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const ROOMS: int = 40

var failed: bool = false

func run() -> void:
	check_floating_grid()
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var loaded: Dictionary = open_baked_parts(map_path)
	if loaded.has("error"):
		check(false, "The map loads: %s" % loaded["error"])
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	overlay.seeding = RoomSeeding.seeded_items
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	var tried: int = 0
	var rows_seen: int = 0
	var turns_most: int = 0
	for id: String in RoomSignatures.sample(catalogue):
		if tried >= ROOMS:
			break
		var items: Array[Dictionary] = overlay.room_items(catalogue, id, false)
		if not catalogue.drawn(id) or items.is_empty():
			continue
		tried += 1
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id, buildings)
		RoomMaterials.dress(view, catalogue, overlay)
		MapProps.build(view, catalogue, overlay)
		var rows: Array[Dictionary] = PropsPlacedDump.rows_of(view, items)
		var by_id: Dictionary = {}
		for row: Dictionary in rows:
			by_id[row["id"]] = int(by_id.get(row["id"], 0)) + 1
		for item: Dictionary in items:
			if str(item["origin"]) == "seeded":
				continue
			check(int(by_id.get(str(item["id"]), 0)) == 1, "Room %s: item %s has exactly one row" % [id, item["id"]])
		for row: Dictionary in rows:
			rows_seen += 1
			var placed: int = int(row["placed"])
			var asked: int = int(row["asked"])
			var short: bool = placed < asked
			var want_fate: String = "drawn" if not short else ("dropped" if placed == 0 else "partial")
			check(str(row.get("fate", "")) == want_fate, "Room %s item %s: fate %s matches %d/%d" % [id, row["id"], row.get("fate", ""), placed, asked])
			check(short == not str(row["why_not"]).is_empty(), "Room %s item %s: why_not is said exactly when fewer were laid than asked" % [id, row["id"]])
			check(not str(row["why_not"]).begins_with("not laid, and build()"), "Room %s item %s: an item left out has a reason from MapProps.build()" % [id, row["id"]])
		var whole: Array[String] = furniture_of(view)
		view.free()
		turns_most = maxi(turns_most, check_in_steps(catalogue, overlay, buildings, id, whole))
	check(tried > 0 and rows_seen > 0, "The sample has rooms with props")
	check(turns_most > 3, "A room's furniture is laid over several turns (%d at most)" % turns_most)
	check_floating(catalogue, overlay, buildings)
	print("PASS: props_placed rows cover every item" if not failed else "FAIL: props_placed")
	end_test(1 if failed else 0)

func check_in_steps(catalogue: MapCatalogue, overlay: MapOverlay, buildings: BuildingIndex, id: String, whole: Array[String]) -> int:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id, buildings)
	RoomMaterials.dress(view, catalogue, overlay)
	var turns: int = 1
	var early: int = 0
	while PropLaying.advance(view, catalogue, overlay, 0):
		turns += 1
		if view.get_node_or_null("Props") != null or view.laying == null:
			early += 1
		for child: Node in view.get_children():
			if child is Node3D and child.name in [&"PropsLaying", &"HouseFurniture"] and (child as Node3D).visible:
				early += 1
	check(early == 0, "Room %s: no furniture shows before all of it is laid (%d of %d turns)" % [id, early, turns])
	check(view.laying == null, "Room %s: nothing is left to lay after the last turn" % id)
	check_eq(furniture_of(view), whole, "Room %s: furniture laid in turns stands as furniture laid at once" % id)
	view.free()
	return turns

func furniture_of(view: MapRoomView) -> Array[String]:
	var stands: Array[String] = []
	for part: String in ["Props", "HouseFurniture"]:
		var holder: Node3D = view.get_node_or_null(part) as Node3D
		if holder == null:
			continue
		stands.append("%s %s" % [part, holder.visible])
		for child: Node in holder.get_children():
			var piece: Node3D = child as Node3D
			stands.append("%s %s %s" % [child.get_class(), child.get_meta("kind", ""), piece.transform if piece != null else Transform3D.IDENTITY])
	return stands

const AT_THE_SURFACE: float = 0.01
const RIM_OFF_MOST: float = 0.02

func check_floating(catalogue: MapCatalogue, overlay: MapOverlay, buildings: BuildingIndex) -> void:
	var floating: Array[String] = []
	var kinds: Dictionary = PropNames.kind_rows()
	for kind: String in kinds:
		if bool((kinds[kind] as Dictionary).get("floats", false)):
			floating.append(kind)
	check(not floating.is_empty(), "A kind of prop is declared floating")
	var laid: int = 0
	for id: String in catalogue.room_table.ids():
		if not catalogue.drawn(id) or not asks_for(overlay.room_items(catalogue, id, false), floating):
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id, buildings)
		RoomMaterials.dress(view, catalogue, overlay)
		MapProps.build(view, catalogue, overlay)
		var props: Node = view.get_node_or_null("Props")
		for holder: Node in (props.get_children() if props != null else []):
			if str(holder.get_meta("kind", "")) in floating:
				laid += 1
				check_on_water(view, catalogue, holder as Node3D)
		view.free()
	check(laid > 0, "Floating props are laid on the built map (%d)" % laid)

func asks_for(items: Array[Dictionary], kinds: Array[String]) -> bool:
	for item: Dictionary in items:
		if PropNames.kind_of(str(item["prop"])) in kinds:
			return true
	return false

func check_on_water(view: MapRoomView, catalogue: MapCatalogue, holder: Node3D) -> void:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(view.id)
	var placed: Transform3D = RectIndex.room_transform(layout, view.id, frame)
	var reach: float = float(holder.get_meta("footprint", 0.5))
	var what: String = "Room %s %s at %s" % [view.id, holder.get_meta("kind"), holder.position]
	for offset: Vector2 in [Vector2.ZERO, Vector2(reach, 0), Vector2(-reach, 0), Vector2(0, reach), Vector2(0, -reach),
			Vector2(reach, reach) * 0.7, Vector2(reach, -reach) * 0.7, Vector2(-reach, reach) * 0.7, Vector2(-reach, -reach) * 0.7]:
		var local: Vector3 = holder.position + Vector3(offset.x, 0.0, offset.y)
		var world: Vector3 = placed * local
		if frame == MapLayout.WORLD and view.surfaced:
			var surface: WorldSurfaceScript = layout.ground.land.surface
			var spot: Vector2 = layout.ground.quad_index(world.x, world.z)
			var water: int = surface.reach_at(floori(spot.x), floori(spot.y))
			var sheet: float = surface.water_sheet_at(spot.x, spot.y, water)
			check(water > 0 and layout.ground.at(world.x, world.z) < sheet, "%s: over water, not over land (%s)" % [what, offset])
			check(absf(world.y - sheet) <= AT_THE_SURFACE + (0.0 if offset == Vector2.ZERO else RIM_OFF_MOST),
				"%s: at the water sheet at %s (%.3f, sheet %.3f)" % [what, offset, world.y, sheet])
		elif frame != MapLayout.WORLD and FrameLandFile.sheet_room(layout, view.id):
			var lands: FrameLandFile = FrameLandFile.of(catalogue)
			var middle: Vector2 = layout.rect_of(view.id).get_center()
			var body: Dictionary = lands.body_at(frame, middle)
			var across: Vector3 = placed.basis * local
			check(lands.wet_at(frame, middle + Vector2(0.5, 0.5) + Vector2(across.x, -across.z) / Grid.SIZE, int(body["id"])), "%s: over water (%s)" % [what, offset])
			check(absf(world.y - float(body["level"])) <= AT_THE_SURFACE, "%s: at its water's level" % what)
		else:
			check(Vocab.has_terrain("water", catalogue.field(view.id, "terrain", "")) or view.has_meta("pool"), "%s: a room with painted water" % what)
			check(absf(holder.position.y - DrawnGround.in_room(view, holder.position)) <= AT_THE_SURFACE, "%s: on the painted floor" % what)

class Shelf extends GroundHeight:
	var reads: int = 0

	func water_over(x: float, z: float) -> float:
		reads += 1
		if x > 7.5:
			return NAN
		return 3.0 if z > 7.5 else 2.0

func check_floating_grid() -> void:
	var map := MapCatalogue.new()
	var shelf := Shelf.new()
	map.layout.ground = shelf
	var view := MapRoomView.new()
	view.id = "1"
	view.surfaced = true
	map.layout.places.local[view.id] = Vector3i.ZERO
	RoomArea.keep(view, ActiveArea.outdoor(Vector3.ZERO, []))
	var grid := FloatingGrid.new(view, map)
	var radius := 0.65
	var spec := {"place": "corner", "footprint": radius}
	var sides: Array[Dictionary] = []
	var taken: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	var reference := RandomNumberGenerator.new()
	var wet: Array[Dictionary] = []
	for candidate: Dictionary in PropSlots.gap_slots(radius):
		var at: Vector3 = candidate["position"]
		if at.x + radius <= 7.5 and at.z + radius <= 7.5:
			wet.append(candidate)
	for turn: int in range(2):
		rng.seed = 73
		reference.seed = rng.seed
		var ordered: Array[Dictionary] = wet.duplicate()
		PropSlots.shuffle(ordered, reference)
		var corners := PropSlots.floor_order("corner", spec, radius, sides, view.anchors, reference)
		if turn == 0:
			for corner: Dictionary in corners:
				taken.append_array(PropSlots.footprints(spec, corner))
		var expected := Vector3.ZERO
		for candidate: Dictionary in PropSlots.nearest_first(ordered, PropSlots.toward_direction("east")):
			if PropSlots.usable(view, candidate, spec, taken):
				var at: Vector3 = candidate["position"]
				expected = Vector3(at.x, 2.0, at.z)
				break
		check(expected.y == 2.0, "The fixture has a free wet position")
		shelf.reads = 0
		var result := PropSlots.floating_slot(grid, sides, spec, taken, rng, "east", [])
		check_eq(result.get("position"), expected, "The wet grid keeps its seeded order and excludes occupied slots")
		check_eq(rng.state, reference.state, "Reusing wet slots consumes the same random draws")
		if turn > 0:
			check(shelf.reads <= corners.size() * PropSlots.FLOAT_RIM.size(), "Only preferred positions can need fresh water samples")
		result.clear()
		taken.append(Vector3(expected.x, expected.z, radius))
	var before := rng.state
	var pinned := PropSlots.floating_slot(grid, sides, spec, [Vector3(0, 0, 1)] as Array[Vector3], rng, "", [0.0, 0.0])
	check_eq(pinned.get("position"), Vector3(0, 2, 0), "Wet pinned positions stay fixed even over an occupied slot")
	check(PropSlots.floating_slot(grid, sides, spec, taken, rng, "", [7.0, 0.0]).is_empty(), "A pinned rim cannot touch dry land")
	check(PropSlots.floating_slot(grid, sides, spec, taken, rng, "", [0.0, -7.0]).is_empty(), "A pinned rim cannot cross a drop")
	check_eq(rng.state, before, "Pinned positions never draw random numbers")
	spec["footprint"] = 0.0
	check(PropSlots.floating_slot(grid, sides, spec, taken, rng, "", []).is_empty(), "A different footprint cannot reuse the previous wet grid")
	check_eq(rng.state, before, "An empty wet grid never shuffles")
	view.free()
