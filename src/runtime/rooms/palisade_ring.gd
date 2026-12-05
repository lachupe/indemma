class_name PalisadeRing
extends RefCounted


const CORNER: Dictionary = {"path": "res://assets/props/meshy-next/Palisade_Ring_Corner.glb", "reach": 4.0, "height": 3.6,
	"name": "PalisadeCorner", "post": Vector2(-1.0, 1.0)}
const INSET: float = 0.3
const SINK: float = 0.25

static func stand(root: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, space: StringName) -> void:
	var layout: MapLayout = catalogue.layout
	if not Settlements.ring_on_footprint(layout, space) or not Settlements.palisaded_space(catalogue, overlay, layout, space):
		return
	var record: Dictionary = layout.space(space)
	var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ONE * Grid.SIZE)
	var quarter: bool = posmod(roundi(LayoutPlacement.fit_facing(record) / 90.0), 2) == 1
	var across: float = size.y if quarter else size.x
	var deep: float = size.x if quarter else size.y
	var holder := Node3D.new()
	holder.name = "PalisadeRing"
	root.add_child(holder)
	var to_footprint: Transform3D = layout.frame_transform(space).affine_inverse() * RectIndex.footprint_transform(layout, space)
	holder.transform = to_footprint if Settlements.palisade_footprint(layout, space) else Transform3D.IDENTITY
	var back: Transform3D = to_footprint.affine_inverse()
	var claimed: Array = record.get("claimed", record.get("members", []))
	var gates: Array[Dictionary] = []
	for member: Variant in record.get("members", []):
		var id: String = str(member)
		if not catalogue.rooms.has(id) or layout.frame_of(id) != space:
			continue
		var placed: Transform3D = RectIndex.authored_placement(layout, id)
		for side: int in range(4):
			var targets: Array = (catalogue.exits_of(id).get(Grid.SIDES[side], {}) as Dictionary).get("outgoing", [])
			if targets.is_empty() or targets.any(func(target: Variant) -> bool: return str(target) in claimed or not catalogue.rooms.has(str(target))):
				continue
			var step: Vector3i = Grid.OFFSETS[side]
			var out: Vector3 = back * (placed * (Vector3(step.x, 0.0, -step.y) * Grid.SIZE * 0.5))
			var ring_side: int = (2 if out.z > 0.0 else 0) if absf(out.z) / deep >= absf(out.x) / across else (1 if out.x > 0.0 else 3)
			var outward: Vector2 = SIDE_OUT[ring_side]
			var along: float = Vector2(out.x, out.z).dot(Vector2(outward.y, -outward.x))
			if not gates.any(func(gate: Dictionary) -> bool: return int(gate["side"]) == ring_side and absf(float(gate["along"]) - along) < Grid.SIZE * 0.5):
				gates.append({"side": ring_side, "along": along})
	build(holder, across, deep, gates, Settlements.settlement_culture(catalogue, overlay, space), Settlements.ring_gate(catalogue, space))

static func of_row(row: Dictionary) -> Node3D:
	if not palisaded_row(row):
		return null
	var gates: Array[Dictionary] = row_gates(row)
	var holder := Node3D.new()
	holder.name = "PalisadeRing"
	holder.transform = row_frame(row)
	var size: Array = row["size"]
	if not build(holder, float(size[0]), float(size[1]), gates, str((row["enclosure"] as Dictionary).get("culture", ""))):
		holder.free()
		return null
	return holder

static func palisaded_row(row: Dictionary) -> bool:
	var enclosure: Variant = row.get("enclosure")
	return enclosure is Dictionary and str((enclosure as Dictionary).get("kind", "")) == "palisade" and row.get("size") is Array

static func row_frame(row: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), Vector3.UP * float(row.get("sink", 0.0)))

static func row_gates(row: Dictionary) -> Array[Dictionary]:
	var gates: Array[Dictionary] = []
	for gate: Variant in ((row.get("enclosure", {}) as Dictionary).get("gates", []) as Array):
		var side: int = ["north", "east", "south", "west"].find(str((gate as Dictionary).get("side", "")))
		if side < 0:
			continue
		var offset: float = float((gate as Dictionary).get("offset", 0.0))
		var spot := Vector2(offset, 0.0) if side % 2 == 0 else Vector2(0.0, -offset)
		gates.append({"side": side, "along": spot.dot(Vector2(SIDE_OUT[side].y, -SIDE_OUT[side].x)), "room": str((gate as Dictionary).get("room", ""))})
	return gates

static func gate_frames(row: Dictionary) -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	if not palisaded_row(row):
		return frames
	var size: Array = row["size"]
	var width: float = float(Settlements.ring_gate_model(str((row["enclosure"] as Dictionary).get("culture", "")))["width"])
	for gate: Dictionary in row_gates(row):
		var side: int = int(gate["side"])
		var spot: Vector2 = gate_spot(side, float(gate["along"]), float(size[0]), float(size[1]), width)
		var inward := Vector3(-SIDE_OUT[side].x, 0.0, -SIDE_OUT[side].y)
		frames.append({"room": gate["room"], "frame": row_frame(row) * Transform3D(Basis(Vector3.UP, CaveKit.facing(inward)), Vector3(spot.x, 0.0, spot.y))})
	return frames

static func gate_doors(catalogue: MapCatalogue, row: Dictionary, id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if catalogue == null or not catalogue.rooms.has(id) or not row.get("space") is String:
		return found
	var members: Array = catalogue.layout.space(StringName(str(row["space"]))).get("members", [])
	var exits: Dictionary = catalogue.rooms[id].get("exits", {})
	for gate: Dictionary in gate_frames(row):
		if str(gate["room"]) != id:
			continue
		for direction: String in Grid.SIDES:
			var exit: Dictionary = exits.get(direction, {})
			if not (exit.get("outgoing", []) as Array).any(func(target: Variant) -> bool: return str(target) in members):
				continue
			if "DOOR" in (exit.get("flags", []) as Array):
				found.append({"direction": direction, "frame": gate["frame"], "hidden": "HIDDEN" in (exit.get("door_flags", []) as Array)})
			break
	return found

static func holds_door(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	if layout == null or layout.ground == null or layout.ground.surface == null:
		return false
	var row: Dictionary = layout.ground.surface.socket_of(id)
	if row.is_empty():
		return false
	if GemLeaves.holds(row, id, direction):
		return true
	if not palisaded_row(row):
		return leads_into(catalogue, row, id, direction)
	return gate_doors(catalogue, row, id).any(func(gate: Dictionary) -> bool: return str(gate["direction"]) == direction)

static func leads_into(catalogue: MapCatalogue, row: Dictionary, id: String, direction: String) -> bool:
	if not row.get("space") is String or not catalogue.rooms.has(id):
		return false
	var members: Array = []
	for space: Variant in [row["space"]] + (row.get("also", []) as Array):
		members.append_array(catalogue.layout.space(StringName(str(space))).get("members", []))
	var exit: Dictionary = (catalogue.rooms[id].get("exits", {}) as Dictionary).get(direction, {})
	return (exit.get("outgoing", []) as Array).any(func(target: Variant) -> bool: return str(target) in members.map(func(m: Variant) -> String: return str(m)))

static func gate_spot(side: int, along: float, across: float, deep: float, width: float) -> Vector2:
	var half := Vector2(across * 0.5 - INSET, deep * 0.5 - INSET)
	var reach: float = minf(float(CORNER["reach"]), minf(half.x, half.y))
	var outward: Vector2 = SIDE_OUT[side]
	var length: float = (half.x if side % 2 == 0 else half.y) * 2.0
	var line: Vector2 = outward * ((half.y if side % 2 == 0 else half.x) - float(LowWallRun.PIECES["palisade"]["thick"]) * 0.5)
	var at: float = clampf(along, -length * 0.5 + reach + width * 0.5, length * 0.5 - reach - width * 0.5)
	return line + Vector2(outward.y, -outward.x) * at

const SIDE_OUT: Array[Vector2] = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]

static func build(holder: Node3D, across: float, deep: float, gates: Array[Dictionary], culture: String, named: String = "") -> bool:
	var run: Mesh = LowWallRun.mesh("palisade")
	var corner: Mesh = CaveKit.loaded("palisade_ring/corner", str(CORNER["path"]))
	var gate: Dictionary = Settlements.ring_gate_model(culture, named)
	var gate_mesh: Mesh = CaveKit.loaded("low_wall_run/" + str(gate["name"]), str(gate["path"]))
	if run == null or corner == null or gate_mesh == null:
		return false
	var half := Vector2(across * 0.5 - INSET, deep * 0.5 - INSET)
	var reach: float = minf(float(CORNER["reach"]), minf(half.x, half.y))
	for signs: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var turn: float = corner_turn(signs)
		var middle := Vector2(signs.x * (half.x - reach * 0.5), signs.y * (half.y - reach * 0.5))
		place(holder, corner, str(CORNER["name"]), Vector3(middle.x, 0.0, middle.y), turn,
			Vector3.ONE * reach / float(CORNER["reach"]), true)
	var spec: Dictionary = LowWallRun.PIECES["palisade"]
	for side: int in range(4):
		var outward: Vector2 = SIDE_OUT[side]
		var along_dir := Vector2(outward.y, -outward.x)
		var length: float = (half.x if side % 2 == 0 else half.y) * 2.0
		var line: Vector2 = outward * ((half.y if side % 2 == 0 else half.x) - float(spec["thick"]) * 0.5)
		var spans: Array[Vector2] = [Vector2(-length * 0.5 + reach, length * 0.5 - reach)]
		var posts: Array[float] = []
		var wings: Array[Vector2] = []
		for each: Dictionary in gates:
			if int(each["side"]) != side:
				continue
			var spot: Vector2 = gate_spot(side, float(each["along"]), across, deep, float(gate["width"]))
			var at: float = (spot - line).dot(along_dir)
			place(holder, gate_mesh, str(gate["name"]), Vector3(spot.x, 0.0, spot.y), CaveKit.facing(Vector3(outward.x, 0.0, outward.y)),
				Vector3(float(gate["width"]), float(gate["height"]), float(gate["depth"])), false)
			var gap: float = float(gate.get("opening", gate["width"])) * 0.5
			spans = cut(spans, at - gap, at + gap)
			posts.append_array([at - gap, at + gap])
			var wing: float = float(gate["width"]) * 0.5 - gap
			wings.append_array([Vector2(at - gap - wing, at - gap), Vector2(at + gap, at + gap + wing)])
		spans = long_spans(spans)
		for wing: Vector2 in wings:
			if wing.y - wing.x > 0.05 and not spans.any(func(span: Vector2) -> bool: return span.x <= wing.x + 0.01 and span.y >= wing.y - 0.01):
				spans = long_spans(cut(spans, wing.x, wing.y))
				spans.append(wing)
		for span: Vector2 in spans:
			for piece: Vector2 in run_pieces(span, posts, float(spec["length"]), Vector2(-length * 0.5, length * 0.5)):
				var spot: Vector2 = line + along_dir * piece.x
				place(holder, run, str(spec["name"]), Vector3(spot.x, 0.0, spot.y), CaveKit.facing(Vector3(outward.x, 0.0, outward.y)),
					Vector3(piece.y, float(spec["height"]), float(spec["thick"])), false)
	return true

const RUN_STRETCH: float = 0.1

static func run_length(span: Vector2, own: float) -> float:
	var count: int = run_count(span, own)
	return clampf((span.y - span.x) / count, own * (1.0 - RUN_STRETCH), own * (1.0 + RUN_STRETCH))

static func run_count(span: Vector2, own: float) -> int:
	return maxi(1, ceili((span.y - span.x) / (own * (1.0 + RUN_STRETCH)) - 0.001))

static func run_pieces(span: Vector2, posts: Array[float], own: float, ends: Vector2 = Vector2(-INF, INF)) -> Array[Vector2]:
	var count: int = run_count(span, own)
	var piece: float = run_length(span, own)
	var rest: float = maxf(piece * count - (span.y - span.x), 0.0)
	var low: bool = not posts.any(func(post: float) -> bool: return absf(span.x - post) < 0.01)
	var high: bool = not posts.any(func(post: float) -> bool: return absf(span.y - post) < 0.01)
	var from: float = span.x - (rest * 0.5 if low and high else rest if low else 0.0)
	var to: float = span.y + (rest * 0.5 if low and high else rest if high and not low else 0.0)
	if from < ends.x or to > ends.y:
		if from < ends.x:
			to = minf(to + (ends.x - from) if high else to, ends.y)
			from = ends.x
		if to > ends.y:
			from = maxf(from - (to - ends.y) if low else from, ends.x)
			to = ends.y
		piece = minf(piece, to - from)
	var pieces: Array[Vector2] = []
	var step: float = (to - from - piece) / (count - 1) if count > 1 else 0.0
	for i: int in range(count):
		pieces.append(Vector2(from + piece * 0.5 + step * i if count > 1 else (from + to) * 0.5, piece))
	return pieces

static func corner_turn(signs: Vector2) -> float:
	var post: Vector2 = CORNER["post"]
	for quarter: int in range(4):
		var angle: float = quarter * PI * 0.5
		var turned := Vector2(post.x * cos(angle) + post.y * sin(angle), -post.x * sin(angle) + post.y * cos(angle))
		if turned.round() == signs:
			return angle
	return 0.0

static func long_spans(spans: Array[Vector2]) -> Array[Vector2]:
	var kept: Array[Vector2] = []
	for span: Vector2 in spans:
		if span.y - span.x >= 0.5:
			kept.append(span)
	return kept

static func cut(spans: Array[Vector2], from: float, to: float) -> Array[Vector2]:
	var left: Array[Vector2] = []
	for span: Vector2 in spans:
		if to <= span.x or from >= span.y:
			left.append(span)
			continue
		left.append(Vector2(span.x, from))
		left.append(Vector2(to, span.y))
	return left

static func place(holder: Node3D, piece: Mesh, label: String, at: Vector3, turn: float, size: Vector3, whole: bool) -> void:
	var box: AABB = piece.get_aabb()
	var native: Vector3 = box.size.max(Vector3.ONE * 0.01)
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = piece
	node.rotation = Vector3(0.0, turn, 0.0)
	node.scale = size if whole else size / native
	node.position = at - Vector3.UP * SINK + Basis.from_euler(node.rotation) * (-Vector3(box.get_center().x, box.position.y, box.get_center().z) * node.scale)
	var material: Material = Palette.shade(piece.surface_get_material(0) as StandardMaterial3D, WallKitRule.OWN_COLOUR, 1.0)
	node.material_override = material
	node.set_meta("opaque_material", material)
	holder.add_child(node, true)
