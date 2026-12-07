class_name RoomExits
extends RefCounted

const WAY_ARROW: String = "WayArrow_"
const HATCH_SWING: float = PI / 2.0 + 0.18

static func build_scramble(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, lift: float) -> void:
	if not NatureKit.available():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(side) + ":climb").hash()
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var wooded: bool = view.terrain in ["FOREST", "BRUSH"]
	var wanted: Array[Array] = []
	for i: int in range(2 if wooded else 3):
		wanted.append(["log_small" if wooded else "scree", rng.randf_range(-1.0, 1.0), rng.randf_range(-0.7, 0.7),
			rng.randf_range(0.16, 0.24) if wooded else rng.randf_range(0.22, 0.34), wooded])
	for sign_value: float in [-1.0, 1.0]:
		var rocks: Array[String] = NatureKit.BANK_ROCKS
		wanted.append(["stump" if wooded else rocks[rng.randi() % rocks.size()], sign_value * rng.randf_range(1.6, 2.2),
			rng.randf_range(-0.5, 0.5), rng.randf_range(0.55, 0.8) if wooded else rng.randf_range(0.8, 1.2), false])
		wanted.append(["log" if wooded else rocks[rng.randi() % rocks.size()], sign_value * rng.randf_range(2.5, 3.3),
			rng.randf_range(-0.6, 0.6), rng.randf_range(0.4, 0.55) if wooded else rng.randf_range(0.5, 0.85), wooded])
	for spec: Array in wanted:
		var piece: String = spec[0]
		var mesh: Mesh = NatureKit.mesh(piece)
		if mesh == null:
			continue
		var shade: int = rng.randi() % view.SHADES.size()
		var jitter: float = rng.randf_range(-0.3, 0.3)
		var turn: float = rng.randf_range(0.0, TAU)
		var at: Vector3 = plane + normal * float(spec[2]) + tangent * float(spec[1])
		var slope: Vector3 = RoomGroundFrame.ground_slope(view, at, tangent, normal)
		var height: float = float(spec[3])
		var low: bool = piece in ["scree", "log_small"]
		if slope.length() > RoomBands.STEEP_BANK and not low:
			if absf(float(spec[1])) > 2.4:
				continue
			height *= 0.7
		var node := MeshInstance3D.new()
		node.mesh = mesh
		var size: float = height / maxf(NatureKit.height_of(piece), 0.01)
		node.scale = Vector3.ONE * size
		var long_x: bool = mesh.get_aabb().size.x >= mesh.get_aabb().size.z
		var yaw: float = CaveKit.facing(normal) + (0.0 if long_x else PI * 0.5) + jitter if bool(spec[4]) else turn
		node.rotation = Vector3(0.0, yaw, 0.0)
		node.position = at
		var reach: float = NatureKit.width_of(piece) * size * 0.5
		var standing: bool = piece == "stump"
		if slope.length() > RoomBands.SLOPED_BANK:
			Placement.settle(node, RoomGroundFrame.lie_on_slope(view, node, slope, reach, tangent, normal, RoomBands.MAX_HEDGE_LEAN if standing else RoomBands.MAX_BANK_LEAN),
				-lift - height * (0.05 if low else 0.2), view, surface)
		else:
			Placement.settle(node, RoomGroundFrame.lowest_ground(view, node.position, reach, tangent, normal), -lift - height * (0.05 if low else 0.2), view, surface)
		var material: ShaderMaterial = view.kit_material(mesh) if wooded else view.shaded_material(mesh, shade)
		node.material_override = material
		node.set_meta("opaque_material", material)
		node.set_meta("scramble", piece)
		surface.add_child(node)

static var _guide_meshes: Dictionary[int, Mesh] = {}
static var _guide_material: StandardMaterial3D
const GUIDE_ALPHA: float = 0.27
const GUIDE_ALPHA_SOFT: float = 0.13

static func guide_material() -> StandardMaterial3D:
	if _guide_material == null:
		_guide_material = MaterialLibrary.standard(Color(0.78, 0.79, 0.7, GUIDE_ALPHA), Chamber.PLAIN_ROUGHNESS,
			MaterialLibrary.UNSHADED | MaterialLibrary.ALPHA | MaterialLibrary.CULL_OFF).duplicate()
	return _guide_material

static func set_guides_soft(on: bool) -> void:
	guide_material().albedo_color.a = GUIDE_ALPHA_SOFT if on else GUIDE_ALPHA

static func build_guide(view: MapRoomView, side: int) -> MeshInstance3D:
	if not _guide_meshes.has(side):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var normal: Vector3 = view.normals[side]
		var along := Vector3(-normal.z, 0, normal.x)
		var distance: float = -7.88
		while distance < 7.88:
			var a: Vector3 = normal * 8 + along * distance + Vector3.UP * 0.035
			var b: Vector3 = normal * 8 + along * minf(distance + 0.55, 7.88) + Vector3.UP * 0.035
			var across: Vector3 = normal * 0.0225
			for point: Vector3 in [a - across, a + across, b + across, a - across, b + across, b - across]:
				surface.add_vertex(point)
			distance += 0.95
		_guide_meshes[side] = surface.commit()
	var mesh := MeshInstance3D.new()
	mesh.mesh = _guide_meshes[side]
	mesh.material_override = guide_material()
	DrawReach.none(mesh)
	mesh.visible = false
	view.add_child(mesh)
	return mesh

static func marker_label(view: MapRoomView, text: String, point: Vector3, color: Color, parent: Node3D) -> Label3D:
	var label := SteadyLabel.make(text, point, color, 15.0)
	DrawReach.camera_end(label, 65.0)
	parent.add_child(label)
	return label

const WAY_MARKER_COLOR: Color = Color("d0c9ae")

static func way_marker(view: MapRoomView, catalogue: MapCatalogue, far: String, point: Vector3, parent: Node3D) -> Label3D:
	var named: String = str((catalogue.rooms[far] as Dictionary).get("name", far)) if catalogue != null and catalogue.rooms.has(far) else far
	var label: Label3D = marker_label(view, "\u2192 " + (named if not named.is_empty() else "?"), point, WAY_MARKER_COLOR, parent)
	if view != null:
		view.exit_labels.append(label)
	return label

const EXIT_POINTS: StringName = &"exit_points"

static func build_exit_marker(view: MapRoomView, catalogue: MapCatalogue, direction: String, point: Vector3) -> void:
	var points: Dictionary = view.get_meta(EXIT_POINTS, {})
	points[direction] = point
	view.set_meta(EXIT_POINTS, points)
	var warning: String = ExitSigns.warning(catalogue, view.id, direction)
	var side: int = Grid.SIDES.find(direction)
	var manner: String = str(BakedRooms.exit_value(catalogue, view.id, direction, "manner"))
	if side < 0 and manner == "climb":
		manner = ""
	var signs: PackedStringArray = exit_signs(catalogue, view.id, direction, warning, manner)
	if warning.is_empty() and manner.is_empty() and signs.is_empty(): return
	var way: String = str(BakedRooms.exit_value(catalogue, view.id, direction, "climb_way")) if "climb" in manner or "fall" in manner else ""
	var marker := Node3D.new()
	marker.name = ("ExitWarning_" if not warning.is_empty() else "ExitManner_" if not manner.is_empty() else "ExitSign_") + direction
	marker.set_meta("warning", warning)
	marker.set_meta("manner", manner)
	marker.set_meta("way", way)
	marker.set_meta("signs", signs)
	marker.set_meta("point", point)
	view.add_child(marker)
	var color: Color = mark_color(warning if warning in ["DEATH", "NOT MAPPED"] else manner)
	var words: PackedStringArray = []
	if warning == "DEATH":
		words.append("⚠ DEATH")
	var said: PackedStringArray = unsigned_manner(manner, signs)
	if not said.is_empty():
		words.append(" · ".join(said).to_upper() + {"up": " ▲", "down": " ▼"}.get(way, ""))
	if warning == "NOT MAPPED":
		words.append(warning)
	var text: String = " · ".join(words)
	if side < 0 and way.is_empty() and not text.is_empty():
		text += " " + ("↑" if direction == "up" else "↓")
	if not text.is_empty():
		view.exit_labels.append(marker_label(view, text, point + Vector3.UP * 0.55, color, marker))
	var deathly: bool = warning == "DEATH"
	if deathly:
		stand_death_post(view, marker, direction, point)
	var arrow: String = {"ONE WAY": OneWayMark.LEAVE, "NO RETURN": OneWayMark.BLOCKED}.get(warning, "")
	if side < 0:
		var way_arrow: Label3D = view.find_child(WAY_ARROW + direction, true, false) as Label3D
		if way_arrow != null and arrow == OneWayMark.LEAVE:
			way_arrow.modulate = OneWayMark.COLOURS[OneWayMark.LEAVE]
		arrow = ""
	var edged: bool = side >= 0 and ("fall" in manner or manner == "hurts" or (manner.begins_with("climb") and not way.is_empty()))
	if signs.is_empty() and arrow.is_empty() and not edged:
		return
	var marks := Node3D.new()
	marks.name = "Marks"
	marks.visible = false
	marker.add_child(marks)
	var known: Array = view.get_meta(EXIT_MARKS, [])
	known.append(marks)
	view.set_meta(EXIT_MARKS, known)
	stand_signs(view, marks, direction, point, signs)
	if side < 0:
		return
	var shapes: ShapeLibrary = MaterialLibrary.shapes()
	var normal: Vector3 = view.normals[side]
	var along: Vector3 = Vector3(-normal.z, 0, normal.x)
	var center: Vector3 = point + Vector3.UP * 0.04
	var turn: float = Vector3.FORWARD.signed_angle_to(normal, Vector3.UP)
	if not arrow.is_empty():
		var at: Vector3 = point - normal * (1.3 if edged else 0.0)
		at.y = DrawnGround.in_room(view, Vector3(at.x, 0.0, at.z)) + 0.06
		OneWayMark.stand(marks, arrow, at, normal)
	if not edged:
		return
	var ink := MaterialLibrary.standard(mark_color(manner), Chamber.PLAIN_ROUGHNESS, MaterialLibrary.UNSHADED)
	var edge_at: Vector3 = center - normal * 0.2 + normal * (0.75 if manner.begins_with("climb") else 0.0)
	edge_at.y = DrawnGround.in_room(view, Vector3(edge_at.x, 0.0, edge_at.z)) + 0.045
	var downhill: float = -1.0 if way == "up" else 1.0
	mark_piece(marks, shapes.box(Vector3(1.9, 0.035, 0.09)), edge_at, ink, turn)
	if "fall" in manner or not way.is_empty():
		for tick: float in [-0.75, -0.25, 0.25, 0.75]:
			mark_piece(marks, shapes.box(Vector3(0.07, 0.035, 0.5)), edge_at + along * tick + normal * 0.28 * downhill, ink, turn)

static func unsigned_manner(manner: String, signs: PackedStringArray) -> PackedStringArray:
	var said: PackedStringArray = []
	if manner.is_empty():
		return said
	for part: String in manner.split(", "):
		var sign: String = {"fall": SIGN_FALL, "may fall": SIGN_FALL, "hurts": SIGN_DAMAGE}.get(part, "")
		if sign.is_empty() or not signs.has(sign):
			said.append(part)
	return said

static func exit_signs(catalogue: MapCatalogue, id: String, direction: String, warning: String, manner: String) -> PackedStringArray:
	if warning == "DEATH" or not ExitSigns.signs_known(catalogue, id, direction):
		return PackedStringArray()
	return sign_kinds(catalogue, id, direction, manner)

static func sign_kinds(catalogue: MapCatalogue, id: String, direction: String, manner: String = "") -> PackedStringArray:
	var signs: PackedStringArray = []
	var entry: Dictionary = catalogue.exits_of(id).get(direction, {})
	var flags: Array = entry.get("flags", [])
	if manner.is_empty():
		manner = str(BakedRooms.exit_value(catalogue, id, direction, "manner"))
	var taken: String = BakedRooms.target(catalogue, id, direction)
	var onward: bool = not taken.is_empty() and not BakedRooms.deathtrap(catalogue, taken)
	if manner.begins_with("climb") and Grid.SIDES.has(direction):
		signs.append(SIGN_CLIMB)
	if "FALL" in flags:
		signs.append(SIGN_FALL)
	if "DAMAGE" in flags:
		signs.append(SIGN_DAMAGE)
	if "NO_FLEE" in flags:
		signs.append(SIGN_NO_FLEE)
	if not onward:
		return signs
	if bool(BakedRooms.exit_value(catalogue, id, direction, "into_noride")):
		signs.append(SIGN_NO_RIDE)
	if catalogue.discovery.troll and str(catalogue.field(id, "sundeath", "")) != "SUNDEATH" \
			and str(catalogue.field(taken, "sundeath", "")) == "SUNDEATH":
		signs.append(SIGN_SUNDEATH)
	if catalogue.discovery.portal_signs and str(catalogue.field(id, "portable", "")) != "NOT_PORTABLE" \
			and str(catalogue.field(taken, "portable", "")) == "NOT_PORTABLE":
		signs.append(SIGN_NO_PORTAL)
	return signs

static func has_signs(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return not sign_kinds(catalogue, id, direction).is_empty()

const POST_HEIGHT: float = 1.4
const POST_ASIDE: float = 1.0
const POST_INSET: float = 0.6
const POST_FROM_MOUTH: float = 1.3
const POST_NAME: String = "DeathPost"

static func stand_death_post(view: MapRoomView, marks: Node3D, direction: String, point: Vector3) -> Node3D:
	var side: int = Grid.SIDES.find(direction)
	var half: float = Grid.SIZE * 0.5
	var at := Vector3(point.x, 0.0, point.z)
	var inward := Vector3.BACK
	if side >= 0:
		var normal: Vector3 = view.normals[side]
		var along := Vector3(-normal.z, 0, normal.x)
		var aside: float = at.dot(along) + POST_ASIDE
		if aside > half - POST_INSET:
			aside = at.dot(along) - POST_ASIDE
		at = normal * (half - POST_INSET) + along * aside
		inward = -normal
	else:
		at.x += POST_FROM_MOUTH if at.x + POST_FROM_MOUTH <= half - POST_INSET else -POST_FROM_MOUTH
		inward = Vector3.RIGHT if at.x < point.x else Vector3.LEFT
	at = on_floor(view, at)
	var post: Node3D = death_post((view.id + ":" + direction).hash())
	post.name = POST_NAME
	post.position = at + Vector3.UP * DrawnGround.in_room(view, at)
	post.rotation.y = atan2(inward.x, inward.z)
	marks.add_child(post)
	return post

const POST_DROP: float = 1.0

static func on_floor(view: MapRoomView, at: Vector3) -> Vector3:
	var build: RoomBuild = view.room_build
	if build == null or build.catalogue == null or build.catalogue.layout == null or not build.catalogue.rooms.has(view.id):
		return at
	var layout: MapLayout = build.catalogue.layout
	var stand: float = layout.ground.stand_height(view.id) - RectIndex.room_transform(layout, view.id, layout.frame_of(view.id)).origin.y
	var spot: Vector3 = at
	for step: int in range(8):
		if DrawnGround.in_room(view, spot) >= stand - POST_DROP:
			return spot
		spot = spot.lerp(Vector3(0.0, spot.y, 0.0), 0.3)
	return spot

static func death_post(seed: int = 0) -> Node3D:
	return SignKit.warning_sign(SignKit.DEATH, seed)

const SIGN_CLIMB: String = SignKit.CLIMB
const SIGN_NO_RIDE: String = SignKit.NO_RIDE
const SIGN_FALL: String = SignKit.FALL
const SIGN_DAMAGE: String = SignKit.DAMAGE
const SIGN_NO_FLEE: String = SignKit.NO_FLEE
const SIGN_SUNDEATH: String = SignKit.SUNDEATH
const SIGN_NO_PORTAL: String = SignKit.NO_PORTAL
const SIGN_PREFIX: String = "Sign_"
const SIGN_INSET: float = 1.0
const SIGN_ASIDE: float = 1.0
const SIGN_SPACING: float = 0.8

static func stand_signs(view: MapRoomView, marks: Node3D, direction: String, point: Vector3, signs: PackedStringArray) -> void:
	var side: int = Grid.SIDES.find(direction)
	var half: float = Grid.SIZE * 0.5
	var mouth := Vector3(point.x, 0.0, point.z)
	for i: int in signs.size():
		var at: Vector3
		var inward: Vector3
		if side >= 0:
			var normal: Vector3 = view.normals[side]
			var along := Vector3(-normal.z, 0, normal.x)
			var line: float = mouth.dot(along)
			var aside: float = line - SIGN_ASIDE - SIGN_SPACING * i
			if aside < -(half - SIGN_INSET):
				aside = line + POST_ASIDE + SIGN_SPACING * (i + 1)
			at = normal * (half - SIGN_INSET) + along * aside
			inward = -normal
		else:
			var dx: float = -(POST_FROM_MOUTH + SIGN_SPACING * i)
			if mouth.x + dx < -(half - POST_INSET):
				dx = POST_FROM_MOUTH + SIGN_SPACING * (i + 1)
			at = mouth + Vector3(dx, 0.0, 0.0)
			inward = Vector3.RIGHT if dx > 0.0 else Vector3.LEFT
		var road: Node3D = SignKit.warning_sign(signs[i], (view.id + ":" + direction + ":" + signs[i]).hash())
		road.name = SIGN_PREFIX + signs[i]
		road.set_meta("sign", signs[i])
		road.position = at + Vector3.UP * DrawnGround.in_room(view, at)
		road.rotation.y = atan2(inward.x, inward.z)
		marks.add_child(road)

static func mark_piece(parent: Node3D, shape: Mesh, at: Vector3, paint: Material, turn: float = 0.0) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.material_override = paint
	piece.set_meta("opaque_material", paint)
	DrawReach.none(piece)
	piece.position = at
	piece.rotation.y = turn
	parent.add_child(piece)
	return piece

const MARK_COLORS: Dictionary = {
	"DEATH": Color("ea8070"), "NOT MAPPED": Color("9eaab0"),
	"climb": Color("c8b47e"), "fall": Color("d49068"), "hurts": Color("d49068"),
	"climb, may fall": Color("d49068"), "climb, hurts": Color("d49068"),
}

static func mark_color(kind: String) -> Color:
	return MARK_COLORS.get(kind, MARK_COLORS["NOT MAPPED"])

static func in_piece(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String) -> bool:
	if not direction in MapLayout.VERTICAL:
		return false
	if catalogue.layout.ground != null and catalogue.layout.ground.surface != null and catalogue.layout.ground.surface.floor_gem_is_way(id, direction):
		return true
	var portal: Dictionary = BakedEdges.portal_on(catalogue, id, direction)
	return not str(portal.get("in_piece", "")).is_empty() and str(catalogue.layout.space_of(id)) != str(portal.get("space", ""))

static func hidden_hatch(view: MapRoomView, entry: Dictionary, direction: String) -> bool:
	var catalogue: MapCatalogue = view.room_build.catalogue if view.room_build != null else null
	if catalogue == null or not BakedEdges.secret(catalogue, view.id, direction):
		return false
	if catalogue.discovery != null and catalogue.discovery.secret_found(view.id, direction):
		return false
	var owner: BakedEdges = BakedEdges.of(catalogue)
	return owner == null or not owner.described(view.id, direction)

static func hidden_down(view: MapRoomView, entry: Dictionary, direction: String) -> bool:
	return direction == "down" and "DOOR" in entry.get("flags", []) and hidden_hatch(view, entry, direction)

static func build_vertical_door(view: MapRoomView, entry: Dictionary, direction: String, found_lid: Dictionary = {}) -> void:
	if not "DOOR" in entry.get("flags", []) or WayShape.arrow_only(view.anchors.get("exit:" + direction, {})): return
	var catalogue: MapCatalogue = view.room_build.catalogue if view.room_build != null else null
	if direction == "up" and catalogue != null and catalogue.layout.is_bridge(BakedRooms.far_end(catalogue, view.id, "up")): return
	var hidden: bool = found_lid.is_empty() and hidden_hatch(view, entry, direction)
	if hidden and direction != "down": return
	var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
	if not anchor.has("border") and not anchor.has("ground_way") and not view.stair_frames.has(direction): return
	var hatch := Node3D.new()
	hatch.name = "Hatch_" + direction
	view.add_child(hatch)
	var place: Dictionary = WayShape.hatch(anchor, direction)
	if anchor.has("border"):
		var text: String = BakedEdges.label(view.room_build.catalogue, view.id, direction) if direction == "up" else ""
		if not text.is_empty():
			var top: Vector3 = WayShape.in_room(direction, anchor, WayShape.mouth(anchor)) \
				+ Vector3.UP * (maxf(float(anchor.get("rise", 0.0)), 0.0) + 0.9)
			marker_label(view, text, top, Color("aad6d5") if BakedEdges.secret(view.room_build.catalogue, view.id, direction) else Color("d0c9ae"), hatch)
		return
	if anchor.has("ground_way"):
		hatch.transform = RoomGroundFrame.ground_node(view).transform * Transform3D(Basis(Vector3.UP, WayShape.exit_turn(direction, anchor)), WayShape.point(anchor))
	else:
		var well: Node3D = view.stair_frames[direction].get_parent() as Node3D
		hatch.transform = (RoomGroundFrame.ground_node(view).transform * well.transform) \
			.translated_local(Vector3.UP * float(view.get_meta(RoomWaysBuilder.WAY_SINK + direction, 0.0)))
	if WayModel.is_way(view, direction):
		var lid: Vector3 = place["center"]
		Placement.lay_point(hatch, Vector3(lid.x, 0.0, lid.z), func(at: Vector3) -> float: return DrawnGround.in_room(view, at * Vector3(1, 0, 1)))
	var secret: bool = BakedEdges.secret(view.room_build.catalogue, view.id, direction)
	var material: StandardMaterial3D = view.trim
	var center: Vector3 = place["center"]
	var opening: Vector2 = place["size"]
	if hidden:
		cover_until_found(view, hatch, entry, direction, center, opening)
		return
	var seamless: bool = BakedEdges.seamless(view.room_build.catalogue, view.id, direction)
	var door_lid: Dictionary = WayLid.lid_of(view, direction) if found_lid.is_empty() else found_lid
	if str(door_lid.get("leaf", "")).is_empty():
		WayLid.count(view, WayLid.UNBAKED)
	if not hang_lid(view, hatch, door_lid, direction, center, opening) and WayMouth.stand_in_lid(anchor):
		for edge: float in ([] if seamless else [-1.0, 1.0]):
			view.box(hatch, center + Vector3.RIGHT * edge * (opening.x / 2.0 + 0.07), Vector3(0.14, 0.16, opening.y), material)
		var leaf := view.box(hatch, Vector3.ZERO, Vector3(opening.x, 0.1, opening.y), lid_material(view, door_lid, direction, seamless, not found_lid.is_empty()))
		leaf.name = "DoorLeaf"
		WayLid.hang_leaf(view, leaf, Transform3D.IDENTITY, Vector3.FORWARD, center + Vector3(opening.x / 2.0, 0.08, 0.0), Vector3.ONE,
			Transform3D(Basis(), Vector3(-opening.x / 2.0, 0.05, 0.0)), HATCH_SWING)
	if BakedEdges.delayed(view.room_build.catalogue, view.id, direction):
		WayLid.slow_leaves([hatch])
	var text: String = BakedEdges.label(view.room_build.catalogue, view.id, direction)
	if not text.is_empty():
		marker_label(view, text, center + Vector3.UP * 0.6, Color("aad6d5") if secret else Color("d0c9ae"), hatch)

const COVER_NODE: String = "WayCover"

static func cover_until_found(view: MapRoomView, hatch: Node3D, entry: Dictionary, direction: String, center: Vector3, opening: Vector2) -> void:
	var lid: Dictionary = WayLid.lid_of(view, direction)
	var sink: float = float(view.get_meta(RoomWaysBuilder.WAY_SINK + direction, 0.0))
	var cover := view.box(hatch, center + Vector3.UP * (0.01 - sink), Vector3(opening.x, 0.04, opening.y),
		lid_material(view, lid, direction, BakedEdges.seamless(view.room_build.catalogue, view.id, direction)))
	cover.name = COVER_NODE
	var catalogue: MapCatalogue = view.room_build.catalogue if view.room_build != null else null
	if catalogue == null or catalogue.discovery == null:
		return
	var found_it: Callable = func(id: String, way: String) -> void:
		if id != view.id or way != direction or not is_instance_valid(hatch) or not is_instance_valid(view):
			return
		hatch.get_parent().remove_child(hatch)
		hatch.queue_free()
		if view.stair_frames.has(direction) and view.stair_frames[direction].get_parent() is Node3D:
			(view.stair_frames[direction].get_parent() as Node3D).visible = true
		build_vertical_door(view, entry, direction, lid if not lid.is_empty() else {"found": true})
	catalogue.discovery.secrets_changed.connect(found_it)
	hatch.tree_exiting.connect(func() -> void:
		if catalogue.discovery.secrets_changed.is_connected(found_it):
			catalogue.discovery.secrets_changed.disconnect(found_it))

static func lid_material(view: MapRoomView, lid: Dictionary, direction: String, seamless: bool, found_now: bool = false) -> Material:
	var catalogue: MapCatalogue = view.room_build.catalogue if view.room_build != null else null
	var found: bool = bool(lid.get("secret", false)) and (found_now or (catalogue != null and catalogue.discovery != null \
		and catalogue.discovery.secret_found(view.id, direction)))
	return view.stone[0] if lid_of_stone(lid, found, seamless) else view.make_material(Color("514334"))

static func lid_of_stone(lid: Dictionary, found: bool, seamless: bool) -> bool:
	return seamless or str(WayLid.state_look(lid, found).get("material", "")) in STONE_LIDS

const STONE_LIDS: Array[String] = ["stone", "marble", "granite", "rock"]

const CARPET_SWING: float = PI - 0.12

const LID_MADE: Dictionary = {"growth": "growth", "boulder": "rock", "coffin": "furniture", "altar": "furniture", "carpet": "cloth"}

static func hang_lid(view: MapRoomView, hatch: Node3D, lid: Dictionary, direction: String, center: Vector3, opening: Vector2) -> bool:
	var lid_leaf: String = str(lid.get("leaf", ""))
	var made: String = str(LID_MADE.get(lid_leaf, ""))
	var mesh: Mesh = null
	var turn := Basis()
	var size := Vector3(opening.x + 0.3, 0.0, opening.y + 0.3)
	var material: Material = null
	var swing: float = HATCH_SWING
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.id + ":" + direction + ":lid").hash()
	if made in ["growth", "rock"]:
		if not NatureKit.available():
			return false
		var pool: Array[String] = NatureKit.HEDGE_PLANTS if made == "growth" else NatureKit.BANK_ROCKS
		mesh = NatureKit.mesh(pool[rng.randi() % pool.size()])
		size.y = 0.55 if made == "growth" else 0.7
		if mesh != null:
			material = view.shaded_material(mesh, rng.randi() % view.SHADES.size())
	elif made == "furniture":
		var piece: String = "coffin" if lid_leaf == "coffin" else "altar_stone"
		if not NatureKit.available():
			return false
		mesh = NatureKit.mesh(piece)
		turn = Basis(Vector3.UP, PI / 2.0) if piece == "coffin" else Basis()
		size = Vector3(opening.x + 0.2, 0.55 if piece == "coffin" else 0.8, opening.y + 0.2)
	elif made == "cloth":
		var shape := ShapeLibrary.make_box(Vector3(1.0, 1.0, 1.0))
		mesh = shape
		size = Vector3(opening.x + 0.5, 0.03, opening.y + 0.5)
		material = WayObject.hanging_dress(str(lid.get("cloth", "folded")), view.id + ":" + direction)
		if direction == "down":
			swing = CARPET_SWING
	if mesh == null:
		return false
	var leaf := MeshInstance3D.new()
	leaf.name = "DoorLeaf"
	leaf.mesh = mesh
	if material != null:
		leaf.material_override = material
	else:
		for surface: int in range(mesh.get_surface_count()):
			leaf.set_surface_override_material(surface, view.kit_surface_material(mesh, surface))
	leaf.set_meta("made", made)
	hatch.add_child(leaf)
	var foot: float = 0.0 if direction == "down" else 0.1 - size.y
	var rest := Transform3D(Basis(), center + Vector3.UP * foot) * WayLid.fitted(mesh.get_aabb(), turn, size)
	var hinge: Vector3 = center + Vector3(size.x * 0.5, 0.0 if direction == "down" else 0.1, 0.0)
	WayLid.hang_leaf(view, leaf, Transform3D.IDENTITY, Vector3.FORWARD, hinge, Vector3.ONE, Transform3D(Basis(), -hinge) * rest, swing)
	return true

const WAY_APPROACH: float = 2.0

static func in_stairwell(view: MapRoomView, point: Vector3, radius: float) -> bool:
	for direction: String in view.vertical_exits:
		var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
		if anchor.is_empty():
			continue
		var well: Rect2 = WayShape.stairwell_rect(direction, anchor)
		if anchor.has("border"):
			var normal: Vector3 = RectIndex.side_normal(int(anchor["border"]))
			var inward: Vector2 = -Vector2(normal.x, normal.z) * WAY_APPROACH
			well = well.merge(Rect2(well.position + inward, well.size))
		if well.grow(radius).has_point(Vector2(point.x, point.z)):
			return true
	for rect: Rect2 in view.kept_clear:
		if rect.grow(radius).has_point(Vector2(point.x, point.z)):
			return true
	return false

const CUT_MARGIN: float = 3.0

static func keep_clear_of_spaces(view: MapRoomView, catalogue: MapCatalogue) -> void:
	view.kept_clear.clear()
	if view.miniature:
		keep_clear_of_buildings(view, catalogue)
		return
	keep_clear_of_ways(view)
	for side: int in range(4):
		var inner: Dictionary = SpaceRead.inner_footprint(catalogue.layout, view.id, side)
		if inner.is_empty():
			continue
		var at: Vector2 = inner["at"]
		var size: Vector2 = inner["size"]
		view.kept_clear.append(Rect2(Vector2(at.x - size.x * 0.5, -at.y - size.y * 0.5), size))
	view.kept_clear.append_array(inside_fronts(catalogue.layout, view.id))
	view.kept_clear.append_array(mouth_approaches(catalogue.layout, view.id))
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(view.id)
	var placed: Transform3D = RectIndex.room_transform(layout, view.id, frame)
	var cell := Rect2(Vector2(-Grid.SIZE * 0.5, -Grid.SIZE * 0.5), Vector2(Grid.SIZE, Grid.SIZE))
	for space: StringName in grown_models(layout):
		var parent: StringName = StringName(str(layout.space(space).get("parent", "")))
		if parent.is_empty():
			parent = MapLayout.WORLD
		var reach: Rect2 = grown_model_rect(layout, space, placed.affine_inverse() * RectIndex.frame_in(layout, parent, frame))
		if reach.has_area() and reach.intersects(cell):
			view.kept_clear.append(reach)
	if frame == MapLayout.WORLD:
		var home: Vector3i = layout.cell_of(view.id)
		for foot: Rect2 in FootRead.cut_feet_near(layout, home):
			var near := Rect2(Vector2((foot.position.x - home.x) * Grid.SIZE, -(foot.end.y - home.y) * Grid.SIZE), foot.size * Grid.SIZE)
			view.kept_clear.append(near.grow(CUT_MARGIN))

static func inside_fronts(layout: MapLayout, room: String) -> Array[Rect2]:
	var found: Array[Rect2] = []
	var seats: Variant = WorldPack.cached(BakeFolder.named(CaveMouth.SEATS))
	if not seats is Dictionary:
		return found
	for side: int in range(4):
		var front: Variant = ((seats as Dictionary).get("buildings", {}) as Dictionary).get("%s:%s" % [room, Grid.SIDES[side]])
		if front is Dictionary and bool((front as Dictionary).get("inside", false)) and (front as Dictionary).has("width") \
				and CaveMouth.front_no_ground(front as Dictionary).is_empty():
			var row: Dictionary = front
			found.append_array(side_strip(layout, room, side, float(row.get("along", 0.0)), float(row.get("back", 0.0)), float(row["depth"]), float(row["width"])))
	return found

const MOUTH_CLEAR: float = 7.0
const MOUTH_APPROACH: float = 4.0

static func mouth_approaches(layout: MapLayout, room: String) -> Array[Rect2]:
	var found: Array[Rect2] = []
	var seats: Variant = WorldPack.cached(BakeFolder.named(CaveMouth.SEATS))
	if not seats is Dictionary:
		return found
	for side: int in range(4):
		var key: String = "%s:%s" % [room, Grid.SIDES[side]]
		var seat: Variant = ((seats as Dictionary).get("seats", {}) as Dictionary).get(key)
		var unlaid: String = str(((seats as Dictionary).get("unlaid", {}) as Dictionary).get(key, ""))
		if seat is Array and (seat as Array).size() >= 2:
			var inside: float = maxf(-float((seat as Array)[0]), 0.0)
			found.append_array(side_strip(layout, room, side, float((seat as Array)[1]), 0.0, inside + MOUTH_APPROACH, MOUTH_CLEAR))
		elif not unlaid.is_empty():
			found.append_array(side_strip(layout, room, side, 0.0, 0.0, MOUTH_APPROACH, MOUTH_CLEAR))
	return found

static func side_strip(layout: MapLayout, room: String, side: int, along: float, back: float, depth: float, width: float) -> Array[Rect2]:
	if not layout.rooms.has(room) or layout.frame_of(room) != MapLayout.WORLD:
		return []
	return [strip_in(RectIndex.room_transform(layout, room, MapLayout.WORLD), side, along, back, depth, width)]

static func strip_in(placed: Transform3D, side: int, along: float, back: float, depth: float, width: float) -> Rect2:
	var half := Vector2(placed.basis.x.length(), placed.basis.z.length()) * Grid.SIZE * 0.5
	var normal: Vector3 = RectIndex.side_normal(side)
	var tangent := Vector3(absf(normal.z), 0.0, -absf(normal.x))
	var line: Vector3 = placed.origin + normal * (half.x if absf(normal.x) > 0.5 else half.y) + tangent * along
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for corner: Vector2 in [Vector2(-0.5, back), Vector2(0.5, back), Vector2(-0.5, back + depth), Vector2(0.5, back + depth)]:
		var at: Vector3 = placed.affine_inverse() * (line + tangent * corner.x * width - normal * corner.y)
		low = low.min(Vector2(at.x, at.z))
		high = high.max(Vector2(at.x, at.z))
	return Rect2(low, high - low)

static func keep_clear_of_buildings(view: MapRoomView, catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	if not layout.rooms.has(view.id) or not layout.realised(view.id) or GroundHeight.building(layout, view.id):
		return
	var frame: StringName = layout.frame_of(view.id)
	var inverse: Transform3D = RectIndex.room_transform(layout, view.id, frame).affine_inverse()
	for other: String in layout.taken_by(layout.rect_of(view.id).grow(0.5), frame, layout.storey_of(view.id), [view.id]):
		if not layout.realised(other) or not GroundHeight.building(layout, other):
			continue
		var rect: Rect2 = layout.rect_of(other)
		var low := Vector2(INF, INF)
		var high := Vector2(-INF, -INF)
		for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
			var at: Vector3 = inverse * Vector3(corner.x * Grid.SIZE, 0.0, -corner.y * Grid.SIZE)
			low = low.min(Vector2(at.x, at.z))
			high = high.max(Vector2(at.x, at.z))
		view.kept_clear.append(Rect2(low, high - low))

static func keep_clear_of_ways(view: MapRoomView) -> void:
	for direction: String in view.vertical_exits:
		var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
		if anchor.is_empty():
			continue
		if anchor.has("ground_route"):
			view.kept_clear.append_array(RoomSpots.route_kept(anchor))
			continue
		if not anchor.has("way") or WayShape.arrow_only(anchor):
			continue
		view.kept_clear.append(WayShape.stairwell_rect(direction, anchor))

const GROWN: StringName = &"grown_models"

static func grown_models(layout: MapLayout) -> Array[StringName]:
	var ids: Array[StringName] = SpaceRead.space_ids(layout)
	var kept: Dictionary = layout.get_meta(GROWN, {})
	if int(kept.get("count", -1)) == ids.size():
		return kept["spaces"]
	var found: Array[StringName] = []
	for space: StringName in ids:
		var record: Dictionary = layout.space(space)
		if not str(record.get("model", "")).is_empty() and float(record.get("model_scale", 1.0)) > 1.0 + 0.001:
			found.append(space)
	layout.set_meta(GROWN, {"count": ids.size(), "spaces": found})
	return found

static func grown_model_rect(layout: MapLayout, space: StringName, into: Transform3D) -> Rect2:
	var record: Dictionary = layout.space(space)
	var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ONE * Grid.SIZE)
	var quarter: bool = posmod(roundi(SpaceSchema.fit_facing(record) / 90.0), 2) == 1
	var wide: float = size.y if quarter else size.x
	var deep: float = size.x if quarter else size.y
	var grown: float = float(record.get("model_scale", 1.0))
	var to_room: Transform3D = into * RectIndex.footprint_transform(layout, space)
	var result := Rect2()
	var first: bool = true
	for corner: Vector2 in [Vector2(-wide * grown * 0.5, -deep * 0.5), Vector2(wide * grown * 0.5, -deep * 0.5),
			Vector2(-wide * grown * 0.5, -deep * 0.5 + deep * grown), Vector2(wide * grown * 0.5, -deep * 0.5 + deep * grown)]:
		var at: Vector3 = to_room * Vector3(corner.x, 0.0, corner.y)
		var point := Vector2(at.x, at.z)
		result = Rect2(point, Vector2.ZERO) if first else result.expand(point)
		first = false
	return result

static func stair_hole(view: MapRoomView) -> Rect2:
	var anchor: Dictionary = view.anchors.get("exit:down", {})
	if anchor.is_empty() or anchor.has("ground_way") or WayShape.arrow_only(anchor):
		return Rect2()
	if WayModel.is_way(view, "down"):
		return Rect2()
	return RoomSpots.hole_rect(anchor)

static func set_exit_labels_visible(view: MapRoomView, value: bool) -> void:
	for label: Label3D in view.exit_labels: label.visible = value

const EXIT_MARKS: StringName = &"exit_marks"

static func set_exit_marks_visible(view: MapRoomView, value: bool) -> void:
	for marks: Node3D in view.get_meta(EXIT_MARKS, []) as Array:
		marks.visible = value

static func exit_marks_visible(view: MapRoomView) -> bool:
	for marks: Node3D in view.get_meta(EXIT_MARKS, []) as Array:
		if marks.visible:
			return true
	return false
