# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

const OFF: float = 0.5
const KNOWN: Array[String] = ["117032", "117802", "108548"]
const SEEN: Array[String] = ["21821:north", "3268:south"]
const OUT: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0)]

var app: Node
var counts_of_fronts: Dictionary = {"judged": 0, "off": 0, "excused": 0}
var excused: Array[String] = []
var leaves: Dictionary = {"fronts": 0, "off_box": 0, "off_walk": 0, "window_at_model": 0}
var beside_leaf: Array[String] = []
var lamps: Dictionary = {"leafed": 0}
var lamps_aside: Array[String] = []
var side_drawn_middle: Array[String] = []

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		skip("no map given")
		end_test(0)
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.set("auto_load", false)
	app.set("persist_settings", false)
	root.add_child(app)
	current_scene = app
	app.initial_reference = "local:8604"
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	await await_until(func() -> bool: return not app.loading, 240.0)
	for frame: int in range(30):
		await process_frame
	check_all(app.catalogue)
	end_test(0)

func check_all(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var holder := Node3D.new()
	app.window.add_child(holder)
	var asked: Dictionary = {}
	var counts: Dictionary = {"models": 0, "off": 0, "model_is_opening": 0}
	var apart: Array[String] = []
	var fronts: Array[String] = []
	var walls: Array[String] = []
	var told: Array[String] = []
	var outside: Array[String] = []
	var spots: Array[String] = []
	var doors: Array[String] = []
	var cured: Dictionary = {"arrivals": 0, "doorways": 0, "walked_doorways": 0}
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if str(record.get("display", "")) != "portal":
			continue
		for way: Dictionary in layout.portals_of(id):
			if not bool(way["front"]) and str(way["look"]) != "model":
				continue
			if bool(way["front"]) and (str(record.get("outside", "")) == "none" or not SpaceSchema.front_stair(record).is_empty()):
				continue
			var made := LocalSpaceRoot.new()
			holder.add_child(made)
			if bool(way["front"]):
				made.configure(catalogue, app.overlay, id, app.window.buildings, Vector3i.ZERO, layout.frame_of(str(way["room"])))
			else:
				made.configure_portal(catalogue, app.overlay, way, app.window.buildings, Vector3i.ZERO, layout.frame_of(str(way["room"])))
			if bool(way["front"]):
				measure_front(catalogue, made, fronts, walls, told, outside)
				measure_readers(catalogue, made, cured, spots, doors)
			measure(catalogue, made, asked, counts, apart)
			made.queue_free()
	print("porch lamps: %s" % [lamps])
	check(int(lamps["leafed"]) > 0, "A porch lamp of a front with a door leaf was read")
	check(lamps_aside.is_empty(), "%d porch lamps hang beside their door leaf: %s" % [lamps_aside.size(), lamps_aside])
	print("walls excused, stood at the side with no door leaf and drawn at the middle: %d %s" % [side_drawn_middle.size(), side_drawn_middle])
	print("way models: %s" % [counts])
	print("front counts: %s excused=%s" % [counts_of_fronts, excused])
	print("front leaves: %s" % [leaves])
	check(int(leaves["fronts"]) > 0, "A front model's door leaf was read")
	check(beside_leaf.is_empty(), "%d fronts are walked beside their door leaf: %s" % [beside_leaf.size(), beside_leaf])
	var further: Array = excused.filter(func(front: String) -> bool: return not front in SEEN)
	check(further.is_empty(), "%d further fronts are excused from the walk: %s" % [further.size(), further])
	gem_ways(catalogue)
	print("cured fronts read: %s" % [cured])
	check(int(cured["arrivals"]) > 0 and int(cured["doorways"]) > 0, "A cured front's arrival and doorway were read: %s" % [cured])
	check(spots.is_empty(), "%d arrivals miss the drawn opening: %s" % [spots.size(), spots.slice(0, 20)])
	check(doors.is_empty(), "%d doorways miss the drawn opening: %s" % [doors.size(), doors.slice(0, 20)])
	check(int(counts["models"]) > 100, "The ways' models were read: %s" % [counts])
	check(apart.is_empty(), "%d openings drawn by a model are walked past, the first: %s" % [apart.size(), apart.slice(0, 40)])
	check(fronts.is_empty(), "%d fronts are walked past, the first: %s" % [fronts.size(), fronts.slice(0, 40)])
	check(outside.is_empty(), "%d fronts are walked to outside their room: %s" % [outside.size(), outside.slice(0, 40)])
	check(walls.is_empty(), "%d fronts are walked into, the first: %s" % [walls.size(), walls.slice(0, 40)])
	check(told.is_empty(), "%d hidden fronts are told by the walk: %s" % [told.size(), told])

func measure_front(catalogue: MapCatalogue, made: LocalSpaceRoot, fronts: Array[String], walls: Array[String], told: Array[String], outside: Array[String]) -> void:
	var icon: PortalIcon = made.icon
	var way: Dictionary = made.entry
	var room: String = str(way.get("room", ""))
	var side: int = MapLayout.HORIZONTAL.find(str(way.get("dir", "")))
	if icon == null or side < 0 or not catalogue.room_table.has(room):
		return
	var box: AABB = ModelFooting.bounds(icon)
	if box.size == Vector3.ZERO:
		return
	var layout: MapLayout = catalogue.layout
	var in_room: Transform3D = RectIndex.room_transform(layout, room, layout.frame_of(room), Vector3i.ZERO)
	var door: Vector3 = BuildingFront.door_of(icon, box)[0]
	var beside: bool = icon.has_meta(ModelFooting.AT_SIDE) and icon.kind in ModelFooting.INSET_ICONS
	if beside and icon.has_meta("inset"):
		door.x = float(icon.get_meta(CaveMouth.MIDDLE, 0.0))
	if icon.has_meta("mouth_front"):
		door = Vector3(float(icon.get_meta(CaveMouth.MIDDLE, 0.0)), 0.0, float(icon.get_meta("mouth_front")))
	var drawn: Vector3 = in_room.affine_inverse() * (made.transform * icon.transform * door)
	var middled: Vector3 = drawn
	var leaf: float = NAN if beside or icon.has_meta("mouth_front") else leaf_middle(icon)
	if is_finite(leaf):
		middled = in_room.affine_inverse() * (made.transform * icon.transform * Vector3(box.get_center().x, door.y, door.z))
		drawn = in_room.affine_inverse() * (made.transform * icon.transform * Vector3(leaf, door.y, door.z))
	var walk: Vector3 = walk_past(made, room, side)
	var scale: float = in_room.basis.get_scale()[0 if side % 2 == 1 else 2]
	var deep: float = in_room.basis.get_scale()[2 if side % 2 == 1 else 0]
	var apart: float = along(walk - drawn, side) * scale
	var normal: Vector3 = RectIndex.side_normal(side)
	var face: float = drawn.dot(normal) * deep
	var end: float = walk.dot(normal) * deep
	var bake: bool = icon.has_meta(BuildingFront.META)
	var real: bool = icon.has_meta(HouseKitCrown.DOOR_FOOT_META) or icon.has_meta("mouth_front")
	var opening: Vector3 = SidePieces.opened_door(catalogue, room, side)
	var window: Vector3 = baked_window(catalogue, room, side)
	var known: Vector3 = SidePieces.window_spot(catalogue, room, side)
	var windowed: bool = is_finite(leaf) and known.is_finite() and absf(along(known - middled, side)) <= BuildingFront.OPENING_IN_PLACE
	var aside: bool = icon.has_meta(ModelFooting.AT_SIDE) and is_finite(leaf)
	var faced: bool = bake or real or beside or aside or windowed or drawn.dot(normal) < RoomOccupants.ENTRY_RADIUS
	var half: float = Grid.SIZE * scale * 0.5
	var past: bool = face > Grid.SIZE * deep * 0.5 + OFF and absf(along(drawn, side)) * scale >= half - BuildingFront.OPENING_IN_PLACE * scale \
			and own_opening(catalogue, room, side, along(opening, side) * scale)
	counts_of_fronts["judged"] += 1
	if past:
		excused.append("%s:%s" % [room, way["dir"]])
		counts_of_fronts["excused"] += 1
		print("front exempt: %s %s %s drawn=%.2f face=%.2f walk=%.2f opening=%.2f" % [made.space, room, way["dir"], along(drawn, side) * scale, face,
			along(walk, side) * scale, along(opening, side) * scale])
	var target: Vector3 = opening if past else drawn if faced else window if window.is_finite() else opening
	var missed: float = along(walk - target, side) * scale
	if absf(missed) > 0.3:
		counts_of_fronts["off"] += 1
	if is_finite(leaf):
		judge_leaf(catalogue, made, room, side, [middled, drawn, walk], scale, faced and not past)
		judge_lamp(made, room, leaf)
	var middle: bool = absf(along(walk, side)) * scale <= OFF and absf(along(opening, side)) * scale <= OFF
	if absf(apart) <= OFF and middle and end <= face + OFF and absf(missed) <= OFF and not room in KNOWN:
		return
	var front: Dictionary = BuildingFront.of(catalogue, {"room": room, "dir": way["dir"]})
	var stood: String = "bake" if bake else "side" if icon.has_meta(ModelFooting.AT_SIDE) else "placed"
	var line: String = "%s %s %s piece=%s row=%s kit=%s stood=%s frame=%s stretch=%.2f half=%.1f drawn=%.2f walk=%.2f apart=%.2f face=%.2f end=%.2f real=%s opening=%.2f window=%.2f" % [
		made.space, room, way["dir"], front.get("piece", ""), {"along": front.get("along", 0.0), "inside": front.get("inside", false),
		"laid": front.get("laid", true)}, icon.has_meta(HouseKitCrown.DOOR_FOOT_META), stood, layout.frame_of(room), scale, half,
		along(drawn, side) * scale, along(walk, side) * scale, apart, face, end, real, along(opening, side) * scale,
		along(window, side) * scale if window.is_finite() else NAN]
	print("front: " + line)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var was: bool = policy.enabled
	policy.enabled = true
	var hidden: bool = WayRecords.side_concealed(catalogue, room, str(way["dir"]))
	if hidden:
		var before: float = along(walk_past(made, room, side), side) * scale
		print("front hidden: %s %s unfound walk=%.2f" % [room, way["dir"], before])
		if absf(before) > OFF:
			told.append(line)
	policy.enabled = was
	if absf(missed) > OFF:
		fronts.append(line)
	if absf(along(walk, side)) >= Grid.SIZE * 0.5 - 0.01 or walk.dot(normal) <= -Grid.SIZE * 0.5:
		outside.append(line)
	if end > face + OFF:
		if stood == "side" and not is_finite(leaf) and absf(along(drawn, side)) * scale <= OFF:
			side_drawn_middle.append("%s:%s" % [room, way["dir"]])
		else:
			walls.append(line)

func judge_lamp(made: LocalSpaceRoot, room: String, leaf: float) -> void:
	for lamp: Node in made.icon.find_children("PropLamp*", "OmniLight3D", true, false):
		lamps["leafed"] += 1
		var aside: float = (lamp as OmniLight3D).position.x - leaf
		if absf(aside) > 0.3:
			lamps_aside.append("%s %s %s %.2f" % [made.space, room, made.entry["dir"], aside])

static func leaf_middle(icon: PortalIcon) -> float:
	var path: String = str(icon.get_meta("model", ""))
	if icon.has_meta(HouseKitCrown.DOOR_FOOT_META) or not path.ends_with(".glb") or icon.model_path != path:
		return NAN
	var record: Dictionary = TypedRead.dict(OverlaySchema.plain_designs(), path.trim_prefix("res://assets/").trim_suffix(".glb"))
	var names: Array = TypedRead.arr(TypedRead.dict(TypedRead.dict(record, "faces"), "front"), "leaves")
	var scene: Node = KitLoad.scene(path).instantiate()
	var found: Array[Array] = []
	PortalIcon.model_meshes(scene, Transform3D(Basis(Vector3.UP, PI)), found)
	scene.free()
	var box := AABB()
	for each: Array in found:
		if str(each[3]) in names:
			var part: AABB = (each[1] as Transform3D) * (each[0] as Mesh).get_aabb()
			box = part if box.size == Vector3.ZERO else box.merge(part)
	return NAN if box.size == Vector3.ZERO else (icon.model_seat * box.get_center()).x

func judge_leaf(catalogue: MapCatalogue, made: LocalSpaceRoot, room: String, side: int, at: Array[Vector3], scale: float, faced: bool) -> void:
	var apart: float = along(at[1] - at[0], side) * scale
	var missed: float = along(at[2] - at[1], side) * scale
	leaves["fronts"] += 1
	if absf(apart) <= 0.3:
		return
	leaves["off_box"] += 1
	var line: String = "%s %s %s box=%.2f leaf=%.2f walk=%.2f faced=%s model=%s" % [made.space, room, made.entry["dir"], along(at[0], side) * scale,
		along(at[1], side) * scale, along(at[2], side) * scale, faced, str(made.icon.get_meta("model")).get_file()]
	print("front leaf: " + line)
	print("front leaf course: %s %s piece at the leaf=%s at the box=%s" % [room, made.entry["dir"],
		piece_stands(catalogue, room, side, along(at[1], side) * scale), piece_stands(catalogue, room, side, along(at[0], side) * scale)])
	if faced:
		if absf(missed) > 0.3:
			leaves["off_walk"] += 1
			beside_leaf.append(line)
		return
	var later: float = window_at_model(catalogue, made, room, side, at[0])
	if is_finite(later):
		leaves["window_at_model"] += 1
		print("front leaf, window at the model: %s walk=%.2f leaf=%.2f" % [room, later * scale, along(at[1], side) * scale])
		if absf(later - along(at[1], side)) * scale > 0.3:
			beside_leaf.append("window at the model, walk=%.2f: %s" % [later * scale, line])

func window_at_model(catalogue: MapCatalogue, made: LocalSpaceRoot, room: String, side: int, model: Vector3) -> float:
	var rows: Dictionary = WayRecords.sides(catalogue)
	for pair: Array in WayRecords.sides_of(catalogue, room):
		var face: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(rows, str(pair[0])), "faces"), str(pair[1]))
		var window: Dictionary = TypedRead.dict(face, "window")
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != side or not window.has("at") or not TypedRead.flag(face, "exit") or TypedRead.flag(face, "secret"):
			continue
		var was: Array = window["at"]
		var held: Variant = made.get_meta(ModelFooting.DRAWN_OPENING) if made.has_meta(ModelFooting.DRAWN_OPENING) else null
		window["at"] = [model.x, was[1]] if side % 2 == 1 else [was[0], -model.z]
		made.remove_meta(ModelFooting.DRAWN_OPENING)
		BuildingFront.record_opening(made, Vector3i.ZERO)
		var walk: float = along(walk_past(made, room, side), side)
		window["at"] = was
		if held == null:
			made.remove_meta(ModelFooting.DRAWN_OPENING)
		else:
			made.set_meta(ModelFooting.DRAWN_OPENING, held)
		return walk
	return NAN

static func own_opening(catalogue: MapCatalogue, room: String, side: int, at: float) -> bool:
	var layout: MapLayout = catalogue.layout
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways)
	var need: float = EntityView.BODY_WIDTH * 0.5
	var middle: Vector2 = layout.rect_of(room).get_center()
	var centre := Vector3(middle.x, 0.0, -middle.y) * Grid.SIZE
	var before: bool = false
	var after: bool = false
	for key: String in pieces.keys_along(ways, layout, room, side):
		if key.is_empty() or not pieces.draws(key):
			continue
		for row: int in pieces.side_rows(room, pieces.edge_index[key]):
			var stands: float = along(pieces.place_of_row(room, row) - centre, side)
			if absf(stands - at) < pieces.data.decode_u16(row * SidePieces.RECORD + 10) / 200.0 + need:
				return false
			before = before or stands < at
			after = after or stands > at
	return (before and after) or gate_stands(catalogue, room, side, at)

static func piece_stands(catalogue: MapCatalogue, room: String, side: int, at: float) -> bool:
	var layout: MapLayout = catalogue.layout
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways)
	var middle: Vector2 = layout.rect_of(room).get_center()
	var centre := Vector3(middle.x, 0.0, -middle.y) * Grid.SIZE
	for key: String in pieces.keys_along(ways, layout, room, side):
		if key.is_empty() or not pieces.draws(key):
			continue
		for row: int in pieces.side_rows(room, pieces.edge_index[key]):
			if absf(along(pieces.place_of_row(room, row) - centre, side) - at) < pieces.data.decode_u16(row * SidePieces.RECORD + 10) / 200.0:
				return true
	return false

static func gate_stands(catalogue: MapCatalogue, room: String, side: int, at: float) -> bool:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var rows: Dictionary = WayRecords.sides(catalogue)
	for pair: Array in WayRecords.sides_of(catalogue, room):
		var row: Dictionary = TypedRead.dict(rows, str(pair[0]))
		var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str(pair[1]))
		var window: Dictionary = TypedRead.dict(face, "window")
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != side or not window.has("at") or not TypedRead.flag(face, "exit") or TypedRead.flag(face, "secret"):
			continue
		if str(row.get("drawer", "")) != WayObject.DRAWER or not str(TypedRead.dict(row, "leaf").get("kind", "")) in WayObject.GATE_LEAVES:
			continue
		var stands: float = MapRoomView.opening_centre(catalogue.layout, SidePieces.of(ways), ways, room, room, side, window)
		if absf(stands - at) <= OFF and float(window.get("width", 0.0)) >= EntityView.BODY_WIDTH:
			return true
	return false

static func baked_window(catalogue: MapCatalogue, room: String, side: int) -> Vector3:
	var rows: Dictionary = WayRecords.sides(catalogue)
	for pair: Array in WayRecords.sides_of(catalogue, room):
		var face: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(rows, str(pair[0])), "faces"), str(pair[1]))
		var window: Dictionary = TypedRead.dict(face, "window")
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != side or not window.has("at"):
			continue
		var at: Array = window["at"]
		return Vector3(float(at[0]), 0.0, -float(at[1]))
	return Vector3.INF

func measure_readers(catalogue: MapCatalogue, made: LocalSpaceRoot, cured: Dictionary, spots: Array[String], doors: Array[String]) -> void:
	var icon: PortalIcon = made.icon
	if icon == null or not made.has_meta(ModelFooting.DRAWN_OPENING):
		return
	var record: Dictionary = made.get_meta(ModelFooting.DRAWN_OPENING)
	var room: String = record["room"]
	var side: int = record["side"]
	var at: Vector3 = record["at"]
	var layout: MapLayout = catalogue.layout
	var scale: float = RectIndex.room_transform(layout, room, layout.frame_of(room), Vector3i.ZERO).basis.get_scale()[0 if side % 2 == 1 else 2]
	if absf(along(at, side)) * scale <= OFF:
		return
	var back: Transform3D = app.window.placement(room).affine_inverse()
	var roots: Dictionary = app.window.local_spaces.space_roots
	var held: Dictionary = roots.duplicate()
	if not TypedRead.flag(app.window.places(room).get("spot:player", {}), "by_hand"):
		roots.clear()
		var bare: float = along(back * app.walker.spot_in_room(room, Grid.SIDES[side]), side)
		roots[&"probe"] = made
		var spot: float = along(back * app.walker.spot_in_room(room, Grid.SIDES[side]), side)
		cured["arrivals"] += 1
		var line: String = "%s %s drawn=%.2f arrival=%.2f without=%.2f" % [room, Grid.SIDES[side], along(at, side) * scale, spot * scale, bare * scale]
		print("front arrival: " + line)
		if absf(spot - along(at, side)) * scale > OFF:
			spots.append(line)
	roots.clear()
	var old: float = along(app.walker.crossing_door(room, side), side)
	roots[&"probe"] = made
	var door: float = along(app.walker.crossing_door(room, side), side)
	cured["doorways"] += 1
	var told: String = "%s %s drawn=%.2f doorway=%.2f without=%.2f" % [room, Grid.SIDES[side], along(at, side) * scale, door * scale, old * scale]
	print("front doorway: " + told)
	if absf(door - along(at, side)) * scale > OFF:
		doors.append(told)
	var normal: Vector3 = RectIndex.side_normal(side)
	for to: String in catalogue.room_table.leads(room, MapLayout.HORIZONTAL[side]):
		if catalogue.room_table.has(to) and not to in layout.beside(room, side) \
				and not app.walker.doorways(room, to, Grid.SIDES[side], app.window.in_room(room, at - normal * 2.0), app.window.in_room(room, at + normal * 2.0)).is_empty():
			cured["walked_doorways"] += 1
	roots.clear()
	roots.merge(held)

func walk_past(made: LocalSpaceRoot, room: String, side: int) -> Vector3:
	var roots: Dictionary = app.window.local_spaces.space_roots
	var held: Dictionary = roots.duplicate()
	roots.clear()
	roots[&"probe"] = made
	var walk: Vector3 = app.walker.walk_out_local(room, side, null)
	roots.clear()
	roots.merge(held)
	return walk

func measure(catalogue: MapCatalogue, made: LocalSpaceRoot, asked: Dictionary, counts: Dictionary, apart: Array[String]) -> void:
	var icon: PortalIcon = made.icon
	if icon == null or icon.pieces.is_empty():
		return
	var layout: MapLayout = catalogue.layout
	var way: Dictionary = EntranceModels.way_of(catalogue, made.record, icon.way_in())
	var room: String = str(way.get("room", ""))
	var side: int = MapLayout.HORIZONTAL.find(str(way.get("dir", "")))
	if side < 0 or not catalogue.room_table.has(room) or asked.has("%s|%d" % [room, side]):
		return
	asked["%s|%d" % [room, side]] = true
	counts["models"] += 1
	var in_room: Transform3D = RectIndex.room_transform(layout, room, layout.frame_of(room), Vector3i.ZERO)
	var box: AABB = ModelFooting.bounds(icon)
	var mouth := Vector3(box.get_center().x, 0.0, box.position.z)
	if icon.has_meta("mouth_front"):
		mouth = Vector3(float(icon.get_meta(CaveMouth.MIDDLE, 0.0)), 0.0, float(icon.get_meta("mouth_front")))
	var model: Vector3 = in_room.affine_inverse() * (made.transform * icon.transform * mouth)
	var door: Vector3 = RectIndex.door_local(layout, room, side)
	var window: Vector3 = SidePieces.opened_door(catalogue, room, side)
	var walk: Vector3 = walk_past(made, room, side)
	var scale: float = in_room.basis.get_scale()[0 if side % 2 == 1 else 2]
	var off: float = along(window - door, side) * scale
	if absf(off) <= OFF:
		return
	counts["off"] += 1
	var drawer: String = drawer_of(catalogue, room, side)
	var stood: String = "front" if icon.has_meta(BuildingFront.META) else "seated" if icon.has_meta("inset") \
		else "side" if icon.has_meta(ModelFooting.AT_SIDE) else "placed"
	var line: String = "%s %s %s drawer=%s kind=%s stood=%s wide=%.1f window=%.2f model=%.2f walk=%.2f" % [made.space, room, way["dir"], drawer, icon.kind,
		stood, along((made.transform * icon.transform).basis * Vector3(box.size.x, 0.0, box.size.z), side), off,
		along(model - door, side) * scale, along(walk - door, side) * scale]
	print("way model off: " + line)
	if drawer == "way_object":
		return
	counts["model_is_opening"] += 1
	if absf(along(walk - model, side)) * scale > OFF:
		apart.append(line)

static func along(vector: Vector3, side: int) -> float:
	return vector.x if side % 2 == 1 else vector.z

func drawer_of(catalogue: MapCatalogue, room: String, side: int) -> String:
	var rows: Dictionary = WayRecords.sides(catalogue)
	for pair: Array in WayRecords.sides_of(catalogue, room):
		var row: Dictionary = TypedRead.dict(rows, str(pair[0]))
		var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str(pair[1]))
		if str(face.get("dir", "")) == MapLayout.HORIZONTAL[side]:
			return str(row.get("drawer", ""))
	return ""

func gem_ways(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var read: int = 0
	var apart: Array[String] = []
	for row: Dictionary in layout.ground.land.surface.sockets:
		for approach: Dictionary in TypedRead.arr(row, "approaches"):
			var room: String = str(approach.get("room", ""))
			var out: Array = approach.get("out", [0.0, 0.0])
			var side: int = OUT.find(Vector2(float(out[0]), float(out[1])))
			if TypedRead.flag(approach, "climb") or side < 0 or not catalogue.room_table.has(room) or not drawer_of(catalogue, room, side).begins_with("model:"):
				continue
			var door: Vector3 = RectIndex.door_local(layout, room, side)
			var in_room: Transform3D = RectIndex.room_transform(layout, room, layout.frame_of(room), Vector3i.ZERO)
			var scale: float = in_room.basis.get_scale()[0 if side % 2 == 1 else 2]
			var walk: Vector3 = app.walker.walk_out_local(room, side, null)
			if absf(along(walk - door, side)) * scale <= OFF:
				continue
			read += 1
			var at: Array = approach["at"]
			var gate: Vector3 = in_room.affine_inverse() * Vector3(float(at[0]) * Grid.SIZE, 0.0, -float(at[1]) * Grid.SIZE)
			var size: Vector2 = layout.rect_of(room).size
			var reach: float = maxf(0.0, (size.x if side % 2 == 1 else size.y) * Grid.SIZE - width_of(catalogue, room, side)) * 0.5
			var wanted: float = clampf(along(gate - door, side) * scale, -reach, reach)
			var line: String = "%s %s walk=%.2f gate=%.2f wanted=%.2f" % [row.get("id"), room, along(walk - door, side) * scale, along(gate - door, side) * scale, wanted]
			print("gem way off the middle: " + line)
			if absf(along(walk - door, side) * scale - wanted) > OFF:
				apart.append(line)
	check(read > 0, "A gem's way off the side's middle was read")
	check(apart.is_empty(), "%d gem gates are walked past: %s" % [apart.size(), apart])

func width_of(catalogue: MapCatalogue, room: String, side: int) -> float:
	var rows: Dictionary = WayRecords.sides(catalogue)
	for pair: Array in WayRecords.sides_of(catalogue, room):
		var face: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(rows, str(pair[0])), "faces"), str(pair[1]))
		if str(face.get("dir", "")) == MapLayout.HORIZONTAL[side]:
			return float(TypedRead.dict(face, "window").get("width", 0.0))
	return 0.0
