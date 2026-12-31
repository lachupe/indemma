class_name PalisadeRing
extends RefCounted
const LapSpy_palisade_ring = preload("res://tools/lap_spy.gd")


const CORNER: Dictionary = {"path": "res://assets/props/meshy-next/Palisade_Ring_Corner.glb", "reach": 4.0, "height": 3.6,
	"name": "PalisadeCorner", "post": Vector2(-1.0, 1.0)}
const INSET: float = 0.3
const SINK: float = 0.25
const JOINT_LAP: float = 0.08

static func stand(root: Node3D, catalogue: MapCatalogue, space: StringName) -> void:
	LapSpy_palisade_ring.lap("palisade_ring:12")
	var layout: MapLayout = catalogue.layout
	LapSpy_palisade_ring.lap("palisade_ring:13")
	if not SettleRead.ring_on_footprint(layout, space) or not SettleRead.palisaded(layout, space):
		LapSpy_palisade_ring.lap("palisade_ring:14")
		return
	LapSpy_palisade_ring.lap("palisade_ring:15")
	var record: Dictionary = layout.space(space)
	LapSpy_palisade_ring.lap("palisade_ring:16")
	var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ONE * Grid.SIZE)
	LapSpy_palisade_ring.lap("palisade_ring:17")
	var quarter: bool = posmod(roundi(SpaceSchema.fit_facing(record) / 90.0), 2) == 1
	LapSpy_palisade_ring.lap("palisade_ring:18")
	var across: float = size.y if quarter else size.x
	LapSpy_palisade_ring.lap("palisade_ring:19")
	var deep: float = size.x if quarter else size.y
	LapSpy_palisade_ring.lap("palisade_ring:20")
	var holder := Node3D.new()
	LapSpy_palisade_ring.lap("palisade_ring:21")
	holder.name = "PalisadeRing"
	LapSpy_palisade_ring.lap("palisade_ring:22")
	root.add_child(holder)
	LapSpy_palisade_ring.lap("palisade_ring:23")
	var to_footprint: Transform3D = layout.frame_transform(space).affine_inverse() * RectIndex.footprint_transform(layout, space)
	LapSpy_palisade_ring.lap("palisade_ring:24")
	holder.transform = to_footprint if SettleRead.palisade_footprint(layout, space) else Transform3D.IDENTITY
	LapSpy_palisade_ring.lap("palisade_ring:25")
	var back: Transform3D = to_footprint.affine_inverse()
	LapSpy_palisade_ring.lap("palisade_ring:26")
	var claimed: Array = record.get("claimed", record.get("members", []))
	LapSpy_palisade_ring.lap("palisade_ring:27")
	var gates: Array[Dictionary] = []
	LapSpy_palisade_ring.lap("palisade_ring:28")
	for member: Variant in record.get("members", []):
		LapSpy_palisade_ring.lap("palisade_ring:29")
		var id: String = str(member)
		LapSpy_palisade_ring.lap("palisade_ring:30")
		if not catalogue.room_table.has(id) or layout.frame_of(id) != space:
			LapSpy_palisade_ring.lap("palisade_ring:31")
			continue
		LapSpy_palisade_ring.lap("palisade_ring:32")
		var placed: Transform3D = RectIndex.authored_placement(layout, id)
		LapSpy_palisade_ring.lap("palisade_ring:33")
		for side: int in range(4):
			LapSpy_palisade_ring.lap("palisade_ring:34")
			var targets: Array = catalogue.known_outgoing(id, Grid.SIDES[side])
			LapSpy_palisade_ring.lap("palisade_ring:35")
			if targets.is_empty() or targets.any(func(target: Variant) -> bool: return str(target) in claimed or not catalogue.room_table.has(str(target))):
				LapSpy_palisade_ring.lap("palisade_ring:36")
				continue
			LapSpy_palisade_ring.lap("palisade_ring:37")
			var step: Vector3i = Grid.OFFSETS[side]
			LapSpy_palisade_ring.lap("palisade_ring:38")
			var out: Vector3 = back * (placed * (Vector3(step.x, 0.0, -step.y) * Grid.SIZE * 0.5))
			LapSpy_palisade_ring.lap("palisade_ring:39")
			var ring_side: int = (2 if out.z > 0.0 else 0) if absf(out.z) / deep >= absf(out.x) / across else (1 if out.x > 0.0 else 3)
			LapSpy_palisade_ring.lap("palisade_ring:40")
			var outward: Vector2 = SIDE_OUT[ring_side]
			LapSpy_palisade_ring.lap("palisade_ring:41")
			var along: float = Vector2(out.x, out.z).dot(Vector2(outward.y, -outward.x))
			LapSpy_palisade_ring.lap("palisade_ring:42")
			if not gates.any(func(gate: Dictionary) -> bool: return int(gate["side"]) == ring_side and absf(float(gate["along"]) - along) < Grid.SIZE * 0.5):
				LapSpy_palisade_ring.lap("palisade_ring:43")
				gates.append({"side": ring_side, "along": along})
	LapSpy_palisade_ring.lap("palisade_ring:44")
	build(holder, across, deep, gates, SettleRead.culture(layout, space), SettleRead.gate(layout, space))

static func of_row(row: Dictionary, catalogue: MapCatalogue = null) -> Node3D:
	LapSpy_palisade_ring.lap("palisade_ring:47")
	if not palisaded_row(row):
		LapSpy_palisade_ring.lap("palisade_ring:48")
		return null
	LapSpy_palisade_ring.lap("palisade_ring:49")
	var holder := Node3D.new()
	LapSpy_palisade_ring.lap("palisade_ring:50")
	holder.name = "PalisadeRing"
	LapSpy_palisade_ring.lap("palisade_ring:51")
	holder.transform = row_frame(row)
	LapSpy_palisade_ring.lap("palisade_ring:52")
	var size := Vector2(float(row["size"][0]), float(row["size"][1]))
	LapSpy_palisade_ring.lap("palisade_ring:53")
	var culture: String = str((row["enclosure"] as Dictionary).get("culture", ""))
	LapSpy_palisade_ring.lap("palisade_ring:54")
	var gates: Array[Dictionary] = row_gates(row)
	LapSpy_palisade_ring.lap("palisade_ring:55")
	var secret: Array[Dictionary] = secret_gates(catalogue, row)
	LapSpy_palisade_ring.lap("palisade_ring:56")
	var sides: Array = [0, 1, 2, 3].filter(func(side: int) -> bool: return not secret.any(func(gate: Dictionary) -> bool: return int(gate["side"]) == side))
	LapSpy_palisade_ring.lap("palisade_ring:57")
	if not build(holder, size.x, size.y, gates, culture, "", sides):
		LapSpy_palisade_ring.lap("palisade_ring:58")
		holder.free()
		LapSpy_palisade_ring.lap("palisade_ring:59")
		return null
	LapSpy_palisade_ring.lap("palisade_ring:60")
	for side: int in [0, 1, 2, 3]:
		LapSpy_palisade_ring.lap("palisade_ring:61")
		if side in sides:
			LapSpy_palisade_ring.lap("palisade_ring:62")
			continue
		LapSpy_palisade_ring.lap("palisade_ring:63")
		var ways: Array = secret.filter(func(gate: Dictionary) -> bool: return int(gate["side"]) == side).map(
			func(gate: Dictionary) -> Array: return [str(gate["room"]), str(gate["direction"])])
		LapSpy_palisade_ring.lap("palisade_ring:65")
		var open := Node3D.new()
		LapSpy_palisade_ring.lap("palisade_ring:66")
		open.name = "GateSide%d" % side
		LapSpy_palisade_ring.lap("palisade_ring:67")
		var shut := Node3D.new()
		LapSpy_palisade_ring.lap("palisade_ring:68")
		shut.name = "ShutSide%d" % side
		LapSpy_palisade_ring.lap("palisade_ring:69")
		holder.add_child(open)
		LapSpy_palisade_ring.lap("palisade_ring:70")
		holder.add_child(shut)
		LapSpy_palisade_ring.lap("palisade_ring:71")
		build(open, size.x, size.y, gates, culture, "", [side], false)
		LapSpy_palisade_ring.lap("palisade_ring:72")
		build(shut, size.x, size.y, gates.filter(func(gate: Dictionary) -> bool:
			return not ways.any(func(way: Array) -> bool: return way[0] == str(gate["room"]))), culture, "", [side], false)
		LapSpy_palisade_ring.lap("palisade_ring:74")
		UnfoundGate.follow(open, catalogue, ways, shut)
	LapSpy_palisade_ring.lap("palisade_ring:75")
	return holder

static func secret_gates(catalogue: MapCatalogue, row: Dictionary) -> Array[Dictionary]:
	LapSpy_palisade_ring.lap("palisade_ring:78")
	var found: Array[Dictionary] = []
	LapSpy_palisade_ring.lap("palisade_ring:79")
	if catalogue == null:
		LapSpy_palisade_ring.lap("palisade_ring:80")
		return found
	LapSpy_palisade_ring.lap("palisade_ring:81")
	for gate: Dictionary in row_gates(row):
		LapSpy_palisade_ring.lap("palisade_ring:82")
		var direction: String = way_into(catalogue, row, str(gate["room"]))
		LapSpy_palisade_ring.lap("palisade_ring:83")
		if not direction.is_empty() and hidden_gate(catalogue, str(gate["room"]), direction):
			LapSpy_palisade_ring.lap("palisade_ring:84")
			gate["direction"] = direction
			LapSpy_palisade_ring.lap("palisade_ring:85")
			found.append(gate)
	LapSpy_palisade_ring.lap("palisade_ring:86")
	return found

static func hidden_gate(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	LapSpy_palisade_ring.lap("palisade_ring:89")
	return TypedRead.dict(WayRecords.side_row(catalogue, id, direction), "faces").values().any(func(face: Variant) -> bool:
		var held := TypedRead.dict_of(face)
		return held.get("room") == id and (held.get("dir") == direction or WayRecords.exit_of(held) == direction) and WayRecords.conceals(held))

static func way_into(catalogue: MapCatalogue, row: Dictionary, id: String) -> String:
	LapSpy_palisade_ring.lap("palisade_ring:94")
	if not catalogue.room_table.has(id) or not row.get("space") is String:
		LapSpy_palisade_ring.lap("palisade_ring:95")
		return ""
	LapSpy_palisade_ring.lap("palisade_ring:96")
	var members: Array = catalogue.layout.space(StringName(str(row["space"]))).get("members", [])
	LapSpy_palisade_ring.lap("palisade_ring:97")
	for direction: String in Grid.SIDES:
		LapSpy_palisade_ring.lap("palisade_ring:98")
		if catalogue.room_table.outgoing(id, direction).any(func(target: Variant) -> bool: return str(target) in members):
			LapSpy_palisade_ring.lap("palisade_ring:99")
			return direction
	LapSpy_palisade_ring.lap("palisade_ring:100")
	return ""

class UnfoundGate extends Node:
	var policy: DiscoveryPolicy
	var catalogue: MapCatalogue
	var ways: Array = []
	var shown: Node3D
	var instead: Node3D

	static func follow(node: Node3D, map: MapCatalogue, hidden_ways: Array, shut: Node3D = null) -> void:
		var watch := UnfoundGate.new()
		watch.policy = DiscoveryPolicy.of(map)
		watch.catalogue = map
		watch.ways = hidden_ways
		watch.shown = node
		watch.instead = shut
		node.get_parent().add_child(watch)
		watch.listen()

	func listen() -> void:
		policy.secrets_changed.connect(_on_secrets)
		update()

	func _on_secrets(_id: String, _direction: String) -> void:
		update()

	func update() -> void:
		var unknown: bool = ways.any(func(way: Array) -> bool: return policy.way_unknown(catalogue, way[0], way[1]))
		shown.visible = not unknown
		if instead != null:
			instead.visible = unknown

static func palisaded_row(row: Dictionary) -> bool:
	LapSpy_palisade_ring.lap("palisade_ring:133")
	var enclosure: Variant = row.get("enclosure")
	LapSpy_palisade_ring.lap("palisade_ring:134")
	return enclosure is Dictionary and str((enclosure as Dictionary).get("kind", "")) == "palisade" and row.get("size") is Array

static func row_frame(row: Dictionary) -> Transform3D:
	LapSpy_palisade_ring.lap("palisade_ring:137")
	return Transform3D(Basis(Vector3.UP, PI), Vector3.UP * float(row.get("sink", 0.0)))

static func row_gates(row: Dictionary) -> Array[Dictionary]:
	LapSpy_palisade_ring.lap("palisade_ring:140")
	var gates: Array[Dictionary] = []
	LapSpy_palisade_ring.lap("palisade_ring:141")
	for gate: Variant in ((row.get("enclosure", {}) as Dictionary).get("gates", []) as Array):
		LapSpy_palisade_ring.lap("palisade_ring:142")
		var side: int = ["north", "east", "south", "west"].find(str((gate as Dictionary).get("side", "")))
		LapSpy_palisade_ring.lap("palisade_ring:143")
		if side < 0:
			LapSpy_palisade_ring.lap("palisade_ring:144")
			continue
		LapSpy_palisade_ring.lap("palisade_ring:145")
		var offset: float = float((gate as Dictionary).get("offset", 0.0))
		LapSpy_palisade_ring.lap("palisade_ring:146")
		var spot := Vector2(offset, 0.0) if side % 2 == 0 else Vector2(0.0, -offset)
		LapSpy_palisade_ring.lap("palisade_ring:147")
		gates.append({"side": side, "along": spot.dot(Vector2(SIDE_OUT[side].y, -SIDE_OUT[side].x)), "room": str((gate as Dictionary).get("room", ""))})
	LapSpy_palisade_ring.lap("palisade_ring:148")
	return gates

static func gate_frames(row: Dictionary) -> Array[Dictionary]:
	LapSpy_palisade_ring.lap("palisade_ring:151")
	var frames: Array[Dictionary] = []
	LapSpy_palisade_ring.lap("palisade_ring:152")
	if not palisaded_row(row):
		LapSpy_palisade_ring.lap("palisade_ring:153")
		return frames
	LapSpy_palisade_ring.lap("palisade_ring:154")
	var size: Array = row["size"]
	LapSpy_palisade_ring.lap("palisade_ring:155")
	var width: float = float(SettleRead.ring_gate_model(str((row["enclosure"] as Dictionary).get("culture", "")))["width"])
	LapSpy_palisade_ring.lap("palisade_ring:156")
	for gate: Dictionary in row_gates(row):
		LapSpy_palisade_ring.lap("palisade_ring:157")
		var side: int = int(gate["side"])
		LapSpy_palisade_ring.lap("palisade_ring:158")
		var spot: Vector2 = gate_spot(side, float(gate["along"]), float(size[0]), float(size[1]), width)
		LapSpy_palisade_ring.lap("palisade_ring:159")
		var inward := Vector3(-SIDE_OUT[side].x, 0.0, -SIDE_OUT[side].y)
		LapSpy_palisade_ring.lap("palisade_ring:160")
		frames.append({"room": gate["room"], "frame": row_frame(row) * Transform3D(Basis(Vector3.UP, CaveKit.facing(inward)), Vector3(spot.x, 0.0, spot.y))})
	LapSpy_palisade_ring.lap("palisade_ring:161")
	return frames

static func gate_doors(catalogue: MapCatalogue, row: Dictionary, id: String) -> Array[Dictionary]:
	LapSpy_palisade_ring.lap("palisade_ring:164")
	var found: Array[Dictionary] = []
	LapSpy_palisade_ring.lap("palisade_ring:165")
	if catalogue == null or not catalogue.room_table.has(id) or not row.get("space") is String:
		LapSpy_palisade_ring.lap("palisade_ring:166")
		return found
	LapSpy_palisade_ring.lap("palisade_ring:167")
	var direction: String = way_into(catalogue, row, id)
	LapSpy_palisade_ring.lap("palisade_ring:168")
	var exit: Dictionary = catalogue.room_table.exits(id).get(direction, {})
	LapSpy_palisade_ring.lap("palisade_ring:169")
	if "DOOR" not in (exit.get("flags", []) as Array):
		LapSpy_palisade_ring.lap("palisade_ring:170")
		return found
	LapSpy_palisade_ring.lap("palisade_ring:171")
	for gate: Dictionary in gate_frames(row):
		LapSpy_palisade_ring.lap("palisade_ring:172")
		if str(gate["room"]) == id:
			LapSpy_palisade_ring.lap("palisade_ring:173")
			found.append({"direction": direction, "frame": gate["frame"], "hidden": "HIDDEN" in (exit.get("door_flags", []) as Array)})
	LapSpy_palisade_ring.lap("palisade_ring:174")
	return found

static func holds_door(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	LapSpy_palisade_ring.lap("palisade_ring:177")
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	LapSpy_palisade_ring.lap("palisade_ring:178")
	if layout == null or layout.ground == null or layout.ground.land.surface == null:
		LapSpy_palisade_ring.lap("palisade_ring:179")
		return false
	LapSpy_palisade_ring.lap("palisade_ring:180")
	var row: Dictionary = layout.ground.land.surface.socket_of(id)
	LapSpy_palisade_ring.lap("palisade_ring:181")
	if row.is_empty():
		LapSpy_palisade_ring.lap("palisade_ring:182")
		return false
	LapSpy_palisade_ring.lap("palisade_ring:183")
	if GemLeaves.holds(row, id, direction):
		LapSpy_palisade_ring.lap("palisade_ring:184")
		return true
	LapSpy_palisade_ring.lap("palisade_ring:185")
	if not palisaded_row(row):
		LapSpy_palisade_ring.lap("palisade_ring:186")
		return leads_into(catalogue, row, id, direction)
	LapSpy_palisade_ring.lap("palisade_ring:187")
	return gate_doors(catalogue, row, id).any(func(gate: Dictionary) -> bool: return str(gate["direction"]) == direction)

static func leads_into(catalogue: MapCatalogue, row: Dictionary, id: String, direction: String) -> bool:
	LapSpy_palisade_ring.lap("palisade_ring:190")
	if not row.get("space") is String or not catalogue.room_table.has(id):
		LapSpy_palisade_ring.lap("palisade_ring:191")
		return false
	LapSpy_palisade_ring.lap("palisade_ring:192")
	var members: Array = []
	LapSpy_palisade_ring.lap("palisade_ring:193")
	for space: Variant in [row["space"]] + (row.get("also", []) as Array):
		LapSpy_palisade_ring.lap("palisade_ring:194")
		members.append_array(catalogue.layout.space(StringName(str(space))).get("members", []))
	LapSpy_palisade_ring.lap("palisade_ring:195")
	return catalogue.room_table.outgoing(id, direction).any(func(target: Variant) -> bool: return str(target) in members.map(func(m: Variant) -> String: return str(m)))

static func gate_spot(side: int, along: float, across: float, deep: float, width: float) -> Vector2:
	LapSpy_palisade_ring.lap("palisade_ring:198")
	var half := Vector2(across * 0.5 - INSET, deep * 0.5 - INSET)
	LapSpy_palisade_ring.lap("palisade_ring:199")
	var reach: float = minf(float(CORNER["reach"]), minf(half.x, half.y))
	LapSpy_palisade_ring.lap("palisade_ring:200")
	var outward: Vector2 = SIDE_OUT[side]
	LapSpy_palisade_ring.lap("palisade_ring:201")
	var length: float = (half.x if side % 2 == 0 else half.y) * 2.0
	LapSpy_palisade_ring.lap("palisade_ring:202")
	var line: Vector2 = outward * ((half.y if side % 2 == 0 else half.x) - float(LowWallRun.PIECES["palisade"]["thick"]) * 0.5)
	LapSpy_palisade_ring.lap("palisade_ring:203")
	var at: float = clampf(along, -length * 0.5 + reach + width * 0.5, length * 0.5 - reach - width * 0.5)
	LapSpy_palisade_ring.lap("palisade_ring:204")
	return line + Vector2(outward.y, -outward.x) * at

const SIDE_OUT: Array[Vector2] = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]

static func build(holder: Node3D, across: float, deep: float, gates: Array[Dictionary], culture: String, named: String = "",
		sides: Array = [0, 1, 2, 3], corners: bool = true) -> bool:
	LapSpy_palisade_ring.lap("palisade_ring:210")
	var run: Mesh = LowWallRun.mesh("palisade")
	LapSpy_palisade_ring.lap("palisade_ring:211")
	var corner: Mesh = CaveKit.loaded("palisade_ring/corner", str(CORNER["path"]))
	LapSpy_palisade_ring.lap("palisade_ring:212")
	var gate: Dictionary = SettleRead.ring_gate_model(culture, named)
	LapSpy_palisade_ring.lap("palisade_ring:213")
	var gate_mesh: Mesh = CaveKit.loaded("low_wall_run/" + str(gate["name"]), str(gate["path"]))
	LapSpy_palisade_ring.lap("palisade_ring:214")
	if run == null or corner == null or gate_mesh == null:
		LapSpy_palisade_ring.lap("palisade_ring:215")
		return false
	LapSpy_palisade_ring.lap("palisade_ring:216")
	var half := Vector2(across * 0.5 - INSET, deep * 0.5 - INSET)
	LapSpy_palisade_ring.lap("palisade_ring:217")
	var reach: float = minf(float(CORNER["reach"]), minf(half.x, half.y))
	LapSpy_palisade_ring.lap("palisade_ring:218")
	for signs: Vector2 in ([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)] if corners else []):
		LapSpy_palisade_ring.lap("palisade_ring:219")
		var turn: float = corner_turn(signs)
		LapSpy_palisade_ring.lap("palisade_ring:220")
		var middle := Vector2(signs.x * (half.x - reach * 0.5), signs.y * (half.y - reach * 0.5))
		LapSpy_palisade_ring.lap("palisade_ring:221")
		place(holder, corner, str(CORNER["name"]), Vector3(middle.x, 0.0, middle.y), turn,
			Vector3.ONE * reach / float(CORNER["reach"]), true)
	LapSpy_palisade_ring.lap("palisade_ring:223")
	var spec: Dictionary = LowWallRun.PIECES["palisade"]
	LapSpy_palisade_ring.lap("palisade_ring:224")
	for side: int in sides:
		LapSpy_palisade_ring.lap("palisade_ring:225")
		var outward: Vector2 = SIDE_OUT[side]
		LapSpy_palisade_ring.lap("palisade_ring:226")
		var along_dir := Vector2(outward.y, -outward.x)
		LapSpy_palisade_ring.lap("palisade_ring:227")
		var length: float = (half.x if side % 2 == 0 else half.y) * 2.0
		LapSpy_palisade_ring.lap("palisade_ring:228")
		var line: Vector2 = outward * ((half.y if side % 2 == 0 else half.x) - float(spec["thick"]) * 0.5)
		LapSpy_palisade_ring.lap("palisade_ring:229")
		var spans: Array[Vector2] = [Vector2(-length * 0.5 + reach, length * 0.5 - reach)]
		LapSpy_palisade_ring.lap("palisade_ring:230")
		var posts: Array[float] = []
		LapSpy_palisade_ring.lap("palisade_ring:231")
		var wings: Array[Vector2] = []
		LapSpy_palisade_ring.lap("palisade_ring:232")
		for each: Dictionary in gates:
			LapSpy_palisade_ring.lap("palisade_ring:233")
			if int(each["side"]) != side:
				LapSpy_palisade_ring.lap("palisade_ring:234")
				continue
			LapSpy_palisade_ring.lap("palisade_ring:235")
			var spot: Vector2 = gate_spot(side, float(each["along"]), across, deep, float(gate["width"]))
			LapSpy_palisade_ring.lap("palisade_ring:236")
			var at: float = (spot - line).dot(along_dir)
			LapSpy_palisade_ring.lap("palisade_ring:237")
			place(holder, gate_mesh, str(gate["name"]), Vector3(spot.x, 0.0, spot.y), CaveKit.facing(Vector3(outward.x, 0.0, outward.y)),
				Vector3(float(gate["width"]), float(gate["height"]), float(gate["depth"])), false)
			LapSpy_palisade_ring.lap("palisade_ring:239")
			var gap: float = float(gate.get("opening", gate["width"])) * 0.5
			LapSpy_palisade_ring.lap("palisade_ring:240")
			spans = cut(spans, at - gap, at + gap)
			LapSpy_palisade_ring.lap("palisade_ring:241")
			posts.append_array([at - gap, at + gap])
			LapSpy_palisade_ring.lap("palisade_ring:242")
			var wing: float = float(gate["width"]) * 0.5 - gap
			LapSpy_palisade_ring.lap("palisade_ring:243")
			wings.append_array([Vector2(at - gap - wing, at - gap), Vector2(at + gap, at + gap + wing)])
		LapSpy_palisade_ring.lap("palisade_ring:244")
		spans = long_spans(spans)
		LapSpy_palisade_ring.lap("palisade_ring:245")
		for wing: Vector2 in wings:
			LapSpy_palisade_ring.lap("palisade_ring:246")
			if wing.y - wing.x > 0.05 and not spans.any(func(span: Vector2) -> bool: return span.x <= wing.x + 0.01 and span.y >= wing.y - 0.01):
				LapSpy_palisade_ring.lap("palisade_ring:247")
				spans = long_spans(cut(spans, wing.x, wing.y))
				LapSpy_palisade_ring.lap("palisade_ring:248")
				spans.append(wing)
		LapSpy_palisade_ring.lap("palisade_ring:249")
		for span: Vector2 in spans:
			LapSpy_palisade_ring.lap("palisade_ring:250")
			for piece: Vector2 in run_pieces(span, posts, float(spec["length"]), Vector2(-length * 0.5, length * 0.5)):
				LapSpy_palisade_ring.lap("palisade_ring:251")
				var spot: Vector2 = line + along_dir * piece.x
				LapSpy_palisade_ring.lap("palisade_ring:252")
				place(holder, run, str(spec["name"]), Vector3(spot.x, 0.0, spot.y), CaveKit.facing(Vector3(outward.x, 0.0, outward.y)),
					Vector3(piece.y + JOINT_LAP, float(spec["height"]), float(spec["thick"])), false)
	LapSpy_palisade_ring.lap("palisade_ring:254")
	return true

const RUN_STRETCH: float = 0.1

static func run_length(span: Vector2, own: float) -> float:
	LapSpy_palisade_ring.lap("palisade_ring:259")
	var count: int = run_count(span, own)
	LapSpy_palisade_ring.lap("palisade_ring:260")
	return clampf((span.y - span.x) / count, own * (1.0 - RUN_STRETCH), own * (1.0 + RUN_STRETCH))

static func run_count(span: Vector2, own: float) -> int:
	LapSpy_palisade_ring.lap("palisade_ring:263")
	return maxi(1, ceili((span.y - span.x) / (own * (1.0 + RUN_STRETCH)) - 0.001))

static func run_pieces(span: Vector2, posts: Array[float], own: float, ends: Vector2 = Vector2(-INF, INF)) -> Array[Vector2]:
	LapSpy_palisade_ring.lap("palisade_ring:266")
	var count: int = run_count(span, own)
	LapSpy_palisade_ring.lap("palisade_ring:267")
	var piece: float = run_length(span, own)
	LapSpy_palisade_ring.lap("palisade_ring:268")
	var rest: float = maxf(piece * count - (span.y - span.x), 0.0)
	LapSpy_palisade_ring.lap("palisade_ring:269")
	var low: bool = not posts.any(func(post: float) -> bool: return absf(span.x - post) < 0.01)
	LapSpy_palisade_ring.lap("palisade_ring:270")
	var high: bool = not posts.any(func(post: float) -> bool: return absf(span.y - post) < 0.01)
	LapSpy_palisade_ring.lap("palisade_ring:271")
	var from: float = span.x - (rest * 0.5 if low and high else rest if low else 0.0)
	LapSpy_palisade_ring.lap("palisade_ring:272")
	var to: float = span.y + (rest * 0.5 if low and high else rest if high and not low else 0.0)
	LapSpy_palisade_ring.lap("palisade_ring:273")
	if from < ends.x or to > ends.y:
		LapSpy_palisade_ring.lap("palisade_ring:274")
		if from < ends.x:
			LapSpy_palisade_ring.lap("palisade_ring:275")
			to = minf(to + (ends.x - from) if high else to, ends.y)
			LapSpy_palisade_ring.lap("palisade_ring:276")
			from = ends.x
		LapSpy_palisade_ring.lap("palisade_ring:277")
		if to > ends.y:
			LapSpy_palisade_ring.lap("palisade_ring:278")
			from = maxf(from - (to - ends.y) if low else from, ends.x)
			LapSpy_palisade_ring.lap("palisade_ring:279")
			to = ends.y
		LapSpy_palisade_ring.lap("palisade_ring:280")
		piece = minf(piece, to - from)
	LapSpy_palisade_ring.lap("palisade_ring:281")
	var pieces: Array[Vector2] = []
	LapSpy_palisade_ring.lap("palisade_ring:282")
	var step: float = (to - from - piece) / (count - 1) if count > 1 else 0.0
	LapSpy_palisade_ring.lap("palisade_ring:283")
	for i: int in range(count):
		LapSpy_palisade_ring.lap("palisade_ring:284")
		pieces.append(Vector2(from + piece * 0.5 + step * i if count > 1 else (from + to) * 0.5, piece))
	LapSpy_palisade_ring.lap("palisade_ring:285")
	return pieces

static func corner_turn(signs: Vector2) -> float:
	LapSpy_palisade_ring.lap("palisade_ring:288")
	var post: Vector2 = CORNER["post"]
	LapSpy_palisade_ring.lap("palisade_ring:289")
	for quarter: int in range(4):
		LapSpy_palisade_ring.lap("palisade_ring:290")
		var angle: float = quarter * PI * 0.5
		LapSpy_palisade_ring.lap("palisade_ring:291")
		var turned := Vector2(post.x * cos(angle) + post.y * sin(angle), -post.x * sin(angle) + post.y * cos(angle))
		LapSpy_palisade_ring.lap("palisade_ring:292")
		if turned.round() == signs:
			LapSpy_palisade_ring.lap("palisade_ring:293")
			return angle
	LapSpy_palisade_ring.lap("palisade_ring:294")
	return 0.0

static func long_spans(spans: Array[Vector2]) -> Array[Vector2]:
	LapSpy_palisade_ring.lap("palisade_ring:297")
	var kept: Array[Vector2] = []
	LapSpy_palisade_ring.lap("palisade_ring:298")
	for span: Vector2 in spans:
		LapSpy_palisade_ring.lap("palisade_ring:299")
		if span.y - span.x >= 0.5:
			LapSpy_palisade_ring.lap("palisade_ring:300")
			kept.append(span)
	LapSpy_palisade_ring.lap("palisade_ring:301")
	return kept

static func cut(spans: Array[Vector2], from: float, to: float) -> Array[Vector2]:
	LapSpy_palisade_ring.lap("palisade_ring:304")
	var left: Array[Vector2] = []
	LapSpy_palisade_ring.lap("palisade_ring:305")
	for span: Vector2 in spans:
		LapSpy_palisade_ring.lap("palisade_ring:306")
		if to <= span.x or from >= span.y:
			LapSpy_palisade_ring.lap("palisade_ring:307")
			left.append(span)
			LapSpy_palisade_ring.lap("palisade_ring:308")
			continue
		LapSpy_palisade_ring.lap("palisade_ring:309")
		left.append(Vector2(span.x, from))
		LapSpy_palisade_ring.lap("palisade_ring:310")
		left.append(Vector2(to, span.y))
	LapSpy_palisade_ring.lap("palisade_ring:311")
	return left

static func place(holder: Node3D, piece: Mesh, label: String, at: Vector3, turn: float, size: Vector3, whole: bool) -> void:
	LapSpy_palisade_ring.lap("palisade_ring:314")
	var box: AABB = piece.get_aabb()
	LapSpy_palisade_ring.lap("palisade_ring:315")
	var native: Vector3 = box.size.max(Vector3.ONE * 0.01)
	LapSpy_palisade_ring.lap("palisade_ring:316")
	var node := MeshInstance3D.new()
	LapSpy_palisade_ring.lap("palisade_ring:317")
	node.name = label
	LapSpy_palisade_ring.lap("palisade_ring:318")
	node.mesh = piece
	LapSpy_palisade_ring.lap("palisade_ring:319")
	node.rotation = Vector3(0.0, turn, 0.0)
	LapSpy_palisade_ring.lap("palisade_ring:320")
	node.scale = size if whole else size / native
	LapSpy_palisade_ring.lap("palisade_ring:321")
	node.position = at - Vector3.UP * SINK + Basis.from_euler(node.rotation) * (-Vector3(box.get_center().x, box.position.y, box.get_center().z) * node.scale)
	LapSpy_palisade_ring.lap("palisade_ring:322")
	var material: Material = Palette.shade(piece.surface_get_material(0) as StandardMaterial3D, WallKits.OWN_COLOUR, 1.0)
	LapSpy_palisade_ring.lap("palisade_ring:323")
	node.material_override = material
	LapSpy_palisade_ring.lap("palisade_ring:324")
	node.set_meta("opaque_material", material)
	LapSpy_palisade_ring.lap("palisade_ring:325")
	holder.add_child(node, true)
