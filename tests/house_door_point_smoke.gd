# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const OFF: float = 0.5
const BEFORE_THE_HOUSE: Array[String] = ["16946:east", "116167:south", "98918:north", "10341:west", "117421:east", "117664:east", "17760:north",
	"2356:north", "2427:east", "2432:north", "2432:west", "2433:south", "2463:east", "2476:south", "2479:east", "2482:east"]
const SIZED: Array[String] = ["101335:north", "101335:south", "101329:north", "8030:east", "105212:north", "110813:south",
	"97326:west", "111185:north", "117674:south"]
const UNITS: String = "res://tests/fixtures/parity/house_units.json"

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	stands_before("2224", "south")
	stands_before("104542", "west")
	units_rows()
	for face: String in SIZED:
		drawn_where_it_stands(face.get_slice(":", 0), face.get_slice(":", 1))
	every_face()
	hidden_until_found("12861", "south")
	own_arrival_stands_clear()
	for face: String in BEFORE_THE_HOUSE:
		walks_to_the_door(face.get_slice(":", 0), face.get_slice(":", 1))
	print("House door point smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func drawn_near(id: String, side: int) -> float:
	var layout: MapLayout = app.catalogue.layout
	var record: Dictionary = layout.frames.spaces[SpaceRead.inner_footprint(layout, id, side)["space"]]
	var parent := StringName(str(record.get("parent", "")))
	if parent.is_empty():
		parent = MapLayout.WORLD
	var frame: StringName = layout.frame_of(id)
	var into: Transform3D = RectIndex.room_transform(layout, id, frame).affine_inverse() * RectIndex.frame_in(layout, parent, frame)
	var at: Vector2 = record["front_fit"]["at"]
	var size: Vector2 = record["front_fit"]["size"]
	var box: AABB = into * AABB(Vector3(at.x - size.x * 0.5, 0.0, -at.y - size.y * 0.5) * Grid.SIZE, Vector3(size.x, 0.0, size.y) * Grid.SIZE)
	var normal: Vector3 = RectIndex.side_normal(side)
	return minf(box.position.dot(normal), box.end.dot(normal))

func past_front(id: String, side: int) -> float:
	var door: Vector3 = app.walker.walk_out_local(id, side, null)
	return door.dot(RectIndex.side_normal(side)) - drawn_near(id, side)

func drawn_where_it_stands(id: String, direction: String) -> void:
	var side: int = Grid.SIDES.find(direction)
	check(not SpaceRead.inner_footprint(app.catalogue.layout, id, side).is_empty(), "%s:%s has a house before it" % [id, direction])
	if SpaceRead.inner_footprint(app.catalogue.layout, id, side).is_empty():
		return
	var near: float = drawn_near(id, side)
	var reach: float = SpaceRead.front_reach(app.catalogue.layout, id, side)
	check(absf(reach - near) <= OFF, "%s:%s: the house stands %.2f out in the room's own units, not %.2f" % [id, direction, near, reach])
	check(past_front(id, side) <= OFF, "%s:%s: the walk out goes %.2f past the house's front" % [id, direction, past_front(id, side)])

func units_rows() -> void:
	var rows: Array = (JSON.parse_string(FileAccess.get_file_as_string(UNITS)) as Dictionary)["rows"]
	check(not rows.is_empty(), "the house units' parity rows are read")
	for row: Dictionary in rows:
		var scale: float = row["scale"]
		var into := Transform3D(Basis.from_scale(Vector3.ONE * scale), Vector3(row["move"][0], 0.0, row["move"][1]))
		var found: Dictionary = SpaceRead.in_room_units(into, pair(row["centre"]), pair(row["own"]), pair(row["at"]), pair(row["size"]))
		check((found["at"] as Vector2).distance_to(pair(row["want_at"])) < 0.001 and (found["size"] as Vector2).distance_to(pair(row["want_size"])) < 0.001,
			"%s: %s %s, not %s %s" % [row["name"], found["at"], found["size"], row["want_at"], row["want_size"]])

func pair(told: Array) -> Vector2:
	return Vector2(told[0], told[1])

func stands_before(id: String, direction: String) -> void:
	var side: int = Grid.SIDES.find(direction)
	check(not SpaceRead.inner_footprint(app.catalogue.layout, id, side).is_empty(), "%s:%s has a house before it" % [id, direction])
	if SpaceRead.inner_footprint(app.catalogue.layout, id, side).is_empty():
		return
	var past: float = past_front(id, side)
	check(past <= OFF, "%s:%s: others are never behind the house's front, not %.2f past it" % [id, direction, past])
	var view: MapRoomView = app.window.view_of(id)
	var door: Vector3 = app.walker.walk_out_local(id, side, view)
	var arrival: Vector3 = app.window.placement(id).affine_inverse() * app.walker.spot_in_room(id, direction)
	var normal: Vector3 = RectIndex.side_normal(side)
	var aside: Vector3 = arrival - door
	aside.y = 0.0
	var step: float = -aside.dot(normal)
	aside += normal * step
	check(aside.length() <= OFF, "%s:%s: others and the player use one door, %.2f apart sideways" % [id, direction, aside.length()])
	check(absf(step - Walker.PLAYER_INSET * 0.6) <= OFF, "%s:%s: the player arrives his step before the others' door, not %.2f" % [id, direction, step])

func every_face() -> void:
	var faces: int = 0
	var apart: PackedStringArray = []
	var off_middle: int = 0
	var behind: PackedStringArray = []
	var moved: PackedStringArray = []
	for id: String in app.catalogue.layout.frames.fronts_from:
		for side: int in range(4):
			if SpaceRead.inner_footprint(app.catalogue.layout, id, side).is_empty():
				continue
			faces += 1
			if absf(SpaceRead.front_reach(app.catalogue.layout, id, side) - drawn_near(id, side)) > OFF:
				apart.append("%s:%s" % [id, Grid.SIDES[side]])
			if past_front(id, side) > OFF:
				behind.append("%s:%s" % [id, Grid.SIDES[side]])
			if app.walker.drawn_opening(id, side) != Vector3.INF:
				continue
			var normal: Vector3 = RectIndex.side_normal(side)
			var opened: Vector3 = SidePieces.opened_door(app.catalogue, id, side)
			var aside: Vector3 = opened - app.walker.walk_out_local(id, side, null)
			aside -= normal * aside.dot(normal)
			aside.y = 0.0
			if (opened - normal * opened.dot(normal)).length() > OFF:
				off_middle += 1
			if aside.length() > OFF:
				moved.append("%s:%s" % [id, Grid.SIDES[side]])
	print("Faces with a house before the window: %d, door off the middle: %d" % [faces, off_middle])
	check(faces > 0, "The map has faces with a house before the window")
	check(apart.is_empty(), "%d of %d faces stand the house elsewhere than it is drawn: %s" % [apart.size(), faces, " ".join(apart)])
	check(behind.is_empty(), "%d of %d faces walk others out past the house's front: %s" % [behind.size(), faces, " ".join(behind)])
	check(moved.is_empty(), "%d of %d faces lose their door's place at the side: %s" % [moved.size(), faces, " ".join(moved)])

func hidden_until_found(id: String, direction: String) -> void:
	var side: int = Grid.SIDES.find(direction)
	check(not SpaceRead.inner_footprint(app.catalogue.layout, id, side).is_empty(), "%s:%s has a house before it" % [id, direction])
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(app.catalogue)
	policy.configure(app.catalogue, {}, true)
	policy.visit(id)
	check(WayRecords.side_concealed(app.catalogue, id, direction), "%s:%s is a hidden way nobody has found" % [id, direction])
	var normal: Vector3 = RectIndex.side_normal(side)
	var unworked: Vector3 = RectIndex.door_local(app.catalogue.layout, id, side)
	unworked = unworked - normal * unworked.dot(normal) + normal * RoomOccupants.ENTRY_RADIUS
	for view: MapRoomView in [null, app.window.view_of(id)]:
		var told: Vector3 = app.walker.walk_out_local(id, side, view) - unworked
		told.y = 0.0
		check(told.length() <= OFF, "%s:%s: unfound, the walk out stops where a side without a way stops it, not %.2f along and %.2f across" % [id, direction, told.dot(normal), (told - normal * told.dot(normal)).length()])
	policy.learn(id, direction)
	check(past_front(id, side) <= OFF and past_front(id, side) >= -OFF, "%s:%s: found, the walk out stands at the house's front again, not %.2f past it" % [id, direction, past_front(id, side)])
	policy.configure(app.catalogue, {}, false)

func own_arrival_stands_clear() -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(app.catalogue)
	var hidden: int = 0
	var inside: PackedStringArray = []
	for id: String in app.catalogue.layout.frames.fronts_from:
		for side: int in range(4):
			var inner: Dictionary = SpaceRead.inner_footprint(app.catalogue.layout, id, side)
			if inner.is_empty():
				continue
			policy.configure(app.catalogue, {}, true)
			policy.visit(id)
			if not WayRecords.side_concealed(app.catalogue, id, Grid.SIDES[side]):
				continue
			hidden += 1
			var spot: Vector3 = app.window.placement(id).affine_inverse() * app.walker.spot_in_room(id, Grid.SIDES[side])
			var past: float = spot.dot(RectIndex.side_normal(side)) - drawn_near(id, side)
			if past > 0.0:
				inside.append("%s:%s %.2f" % [id, Grid.SIDES[side], past])
	policy.configure(app.catalogue, {}, false)
	print("Unfound hidden ways into a house: %d" % hidden)
	check(hidden > 0, "The map has unfound hidden ways with a house before the window")
	check(inside.is_empty(), "%d of %d unfound hidden ways put the player's own arrival inside the house: %s" % [inside.size(), hidden, ", ".join(inside)])

func front_of(id: String, side: int) -> Dictionary:
	var layout: MapLayout = app.catalogue.layout
	var led: Array = Array(app.catalogue.room_table.leads(id, Grid.SIDES[side]))
	var further: Dictionary = {}
	for space: StringName in layout.frames.spaces:
		var record: Dictionary = layout.frames.spaces[space]
		var fit: Dictionary = record.get("front_fit", {})
		if not fit.has("at") or str(record.get("display", "")) == "hidden":
			continue
		var sized: Vector3 = RectIndex.size_basis(layout, id).get_scale()
		var stretched := Vector2(sized.x, sized.z)
		var found: Dictionary = {"space": space, "at": ((fit["at"] as Vector2) - layout.centre_of(id)) * Grid.SIZE / stretched, "size": (fit["size"] as Vector2) * Grid.SIZE / stretched}
		var front: Dictionary = record.get("front", {})
		if str(front.get("room", "")) == id and str(front.get("dir", "")) == Grid.SIDES[side]:
			return found
		var own: Array = Array(record.get("claimed", [])).map(func(room: Variant) -> String: return str(room))
		if further.is_empty() and not id in own and led.any(func(room: Variant) -> bool: return str(room) in own):
			further = found
	return further

func walks_to_the_door(id: String, direction: String) -> void:
	var side: int = Grid.SIDES.find(direction)
	var entry: Dictionary = front_of(id, side)
	check(not entry.is_empty(), "%s:%s is a house's front way" % [id, direction])
	if entry.is_empty():
		return
	var stored: Variant = app.catalogue.layout.doors.get("way_fronts")
	if stored is Dictionary and not ((stored as Dictionary).get(id, {}) as Dictionary).has(side):
		var sides: Dictionary = (stored as Dictionary).get(id, {})
		sides[side] = entry
		(stored as Dictionary)[id] = sides
	var towards := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
	var at: Vector2 = entry["at"]
	var size: Vector2 = entry["size"]
	var near: float = at.dot(towards) - (size.x if towards.x != 0.0 else size.y) * 0.5
	var reach: float = SpaceRead.front_reach(app.catalogue.layout, id, side)
	check(absf(reach - near) <= OFF, "%s:%s: the house stands %.2f out in the room's own units, not %.2f" % [id, direction, near, reach])
	var door: Vector3 = app.walker.walk_out_local(id, side, null)
	var spot: Vector3 = app.window.placement(id).affine_inverse() * app.walker.spot_in_room(id, direction)
	var out: float = Vector2(door.x, -door.z).dot(towards) - near
	var arrived: float = Vector2(spot.x, -spot.z).dot(towards) - near
	check(out <= OFF, "%s:%s: the walk out goes %.2f past the house's front" % [id, direction, out])
	check(arrived <= 0.0, "%s:%s: the player arrives %.2f inside the house" % [id, direction, arrived])
