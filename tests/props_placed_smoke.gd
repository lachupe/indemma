# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const RoomSignatures = preload("res://tools/room_signatures.gd")
const PropsPlacedDump = preload("res://tools/props_placed_dump.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const ROOMS: int = 40

var failed: bool = false

func run() -> void:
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
		view.free()
	check(tried > 0 and rows_seen > 0, "The sample has rooms with props")
	check_floating(catalogue, overlay, buildings)
	print("PASS: props_placed rows cover every item" if not failed else "FAIL: props_placed")
	end_test(1 if failed else 0)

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
			check(catalogue.field(view.id, "terrain", "") in PropSlots.AFLOAT_TERRAINS or view.has_meta("pool"), "%s: a room with painted water" % what)
			check(absf(holder.position.y - DrawnGround.in_room(view, holder.position)) <= AT_THE_SURFACE, "%s: on the painted floor" % what)
