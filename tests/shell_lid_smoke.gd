# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const WAYS: Array[String] = ["up", "down"]
const OUTLINE_POINTS: int = 64
const OPENING_ROUND: float = 0.9
const OPENING_WOBBLE: float = 0.22
const WOBBLE_SHARE: float = 0.3
const OUTLINE_SLACK: float = 0.02

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	var map: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var policy := DiscoveryPolicy.of(map)
	var cache: Dictionary = {}
	var cut: int = 0
	var hidden: int = 0
	var lidless: int = 0
	var lidded_none: PackedStringArray = []
	var open_holes: PackedStringArray = []
	var told: PackedStringArray = []
	var bare: PackedStringArray = []
	var bare_by_leaf: Dictionary = {}
	var panels: PackedStringArray = []
	for id: String in map.room_table.ids():
		for direction: String in WAYS:
			if not "DOOR" in map.room_table.exit_of(id, direction).get("flags", []):
				continue
			var way: Dictionary = RoomLayout.placed_ways(map, overlay, id, [], cache).get(direction, {})
			if not WayShape.shell_cut(way) or WayShape.arrow_only(way):
				continue
			cut += 1
			var view: MapRoomView = built(map, overlay, id, false)
			await process_frame
			if str(WayLid.lid_of(view, direction).get("leaf", "")) == "none":
				lidless += 1
				if leaves(view, direction) > 0:
					lidded_none.append("%s %s" % [id, direction])
			elif view.anchors.has("exit:" + direction) and leaves(view, direction) == 0 and not bridged(map, id, direction):
				open_holes.append("%s %s" % [id, direction])
			if SlidingPanel.draws(WayLid.lid_of(view, direction)):
				panels.append("%s %s" % [id, direction])
			var share: float = uncovered(map, view, id, direction)
			if share > 0.0:
				var made: String = str(WayLid.lid_of(view, direction).get("leaf", ""))
				bare.append("%s %s %s %d%%" % [id, direction, made, ceili(share * 100.0)])
				bare_by_leaf[made + " " + direction] = int(bare_by_leaf.get(made + " " + direction, 0)) + 1
			view.free()
			if not KnownWays.secret_of(map, id, direction):
				continue
			view = built(map, overlay, id, true)
			await process_frame
			if policy.way_unknown(map, id, direction):
				hidden += 1
				if leaves(view, direction) > 0:
					told.append("%s %s" % [id, direction])
			view.free()
	policy.configure(map, {}, false)
	print("shell_lid_smoke: %d doors up or down through cut rock, %d hidden, %d with no lid by their record; without a door %d, telling %d"
		% [cut, hidden, lidless, open_holes.size(), told.size()])
	print("shell_lid_smoke: %d shut lids leave part of their opening uncovered %s: %s" % [bare.size(), bare_by_leaf, bare])
	print("shell_lid_smoke: %d sliding panels, each held to the square its own record gives its leaf: %s" % [panels.size(), panels])
	check(bare.is_empty(), "a shut lid covers its opening's outline: %d do not, e.g. %s" % [bare.size(), bare.slice(0, 8)])
	check(lidded_none.is_empty(), "a way whose record says it has no lid hangs none: %d do" % lidded_none.size())
	check(cut > 0, "the map has doors up and down through cut rock")
	check(open_holes.is_empty(), "every one is drawn with its door: %d are not, e.g. %s" % [open_holes.size(), open_holes.slice(0, 8)])
	check(told.is_empty(), "a way not found hangs no leaf: %d do" % told.size())
	end_test(0)

func built(map: MapCatalogue, overlay: MapOverlay, id: String, discovery: bool) -> MapRoomView:
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, discovery)
	if discovery:
		policy.visit(id)
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	view.transform = RectIndex.room_transform(map.layout, id, map.layout.frame_of(id))
	return view

func bridged(map: MapCatalogue, id: String, direction: String) -> bool:
	return direction == "up" and map.layout.is_bridge(KnownWays.far_end(map, id, "up", DiscoveryPolicy.of(map)))

func leaves(view: MapRoomView, direction: String) -> int:
	return hung(view, direction).size()

func hung(view: MapRoomView, direction: String) -> Array[Node]:
	var found: Array[Node] = []
	var hatch: Node = view.get_node_or_null(RoomExits.HATCH + direction)
	if hatch != null:
		for piece: Node in hatch.find_children("*", "MeshInstance3D", true, false):
			if Door.of(piece as MeshInstance3D) != null:
				found.append(piece)
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == direction:
			for piece: Node in WayObject.hung_leaves(way):
				found.append(piece)
	return found

func uncovered(map: MapCatalogue, view: MapRoomView, id: String, direction: String) -> float:
	var pieces: Array[Node] = hung(view, direction)
	var record: Dictionary = (WayRecords.of(map).rooms.get(id, {}) as Dictionary).get(direction, {})
	var off: Array = record.get("opening_off", [])
	if pieces.is_empty() or off.size() < 4:
		return 0.0
	for piece: Node in pieces.duplicate():
		pieces.append_array(piece.find_children("*", "MeshInstance3D", true, false))
	var open: PackedVector2Array = outline(map, view, id, record["at"], off) if not record.has(WayShape.PANEL) else \
		panel_square(map, view, id, record["at"], TypedRead.num(TypedRead.dict(record, WayShape.PANEL), "side"))
	for piece: Node in pieces:
		var mesh: MeshInstance3D = piece as MeshInstance3D
		if mesh == null or mesh.mesh == null or open.is_empty():
			continue
		var faces: PackedVector3Array = mesh.mesh.get_faces()
		var placed: Transform3D = mesh.global_transform
		for i: int in range(0, faces.size(), 3):
			var corners: Array[Vector2] = []
			for k: int in range(3):
				var at: Vector3 = placed * faces[i + k]
				corners.append(Vector2(at.x, at.z))
			var box := Rect2(corners[0], Vector2.ZERO).expand(corners[1]).expand(corners[2]).grow(0.001)
			for n: int in range(open.size() - 1, -1, -1):
				if box.has_point(open[n]) and Geometry2D.point_is_inside_triangle(open[n], corners[0], corners[1], corners[2]):
					open.remove_at(n)
	return float(open.size()) / OUTLINE_POINTS

func panel_square(map: MapCatalogue, view: MapRoomView, id: String, at: Array, side: float) -> PackedVector2Array:
	var spot: Vector2 = Vector2(float(at[0]), float(at[1])) * map.layout.dims_of(id)
	var half: float = side / 2.0 - OUTLINE_SLACK
	var points := PackedVector2Array()
	for k: int in range(OUTLINE_POINTS):
		var way := Vector2.from_angle(TAU * k / OUTLINE_POINTS)
		var local: Vector2 = spot + way * (half / maxf(absf(way.x), absf(way.y)))
		points.append(Vector2(view.global_position.x + local.x, view.global_position.z - local.y))
	return points

func outline(map: MapCatalogue, view: MapRoomView, id: String, at: Array, off: Array) -> PackedVector2Array:
	var scale: float = clampf(map.layout.scale_of(id), 0.01, 1.0)
	var spot: Vector2 = Vector2(float(at[0]), float(at[1])) * map.layout.dims_of(id)
	var low: Vector2 = spot + Vector2(float(off[0]), float(off[1])) * scale
	var high: Vector2 = spot + Vector2(float(off[2]), float(off[3])) * scale
	var half: Vector2 = ((high - low) / 2.0).abs()
	var middle: Vector2 = (low + high) / 2.0
	var corner: float = minf(half.x, half.y) * OPENING_ROUND
	var out: float = minf(OPENING_WOBBLE, minf(half.x, half.y) * WOBBLE_SHARE) - OUTLINE_SLACK
	var points := PackedVector2Array()
	for k: int in range(OUTLINE_POINTS):
		var way := Vector2.from_angle(TAU * k / OUTLINE_POINTS)
		var near: float = 0.0
		var far: float = half.length() + out + 1.0
		for step: int in range(30):
			var mid: float = (near + far) / 2.0
			var q: Vector2 = (way * mid).abs() - (half - Vector2(corner, corner))
			if q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - corner < out:
				near = mid
			else:
				far = mid
		var local: Vector2 = middle + way * near
		points.append(Vector2(view.global_position.x + local.x, view.global_position.z - local.y))
	return points
