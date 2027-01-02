class_name RoomExits
extends RefCounted

const WAY_ARROW: String = "WayArrow_"
const HATCH: String = "Hatch_"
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
		var mesh: Mesh = NatureMeshes.mesh(piece)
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

static func marker_label(text: String, point: Vector3, color: Color, parent: Node3D) -> Label3D:
	var label := SteadyLabel.make(text, point, color, 15.0)
	DrawReach.camera_end(label, 65.0)
	parent.add_child(label)
	return label

static func door_name_label(text: String, point: Vector3, color: Color, parent: Node3D, arrow: SteadyLabel) -> SteadyLabel:
	var label := marker_label(text, point, color, parent) as SteadyLabel
	if arrow != null:
		label.yields = true
		label.liftable = true
		arrow.draw_over()
		DrawReach.camera_end(arrow, 65.0)
	return label

const WAY_MARKER_COLOR: Color = Color("d0c9ae")

const FIXED_ARROWS: Dictionary[String, String] = {"up": "↑", "down": "↓"}

static func way_marker(view: MapRoomView, catalogue: MapCatalogue, far: String, point: Vector3, parent: Node3D,
		direction: String = "") -> Label3D:
	var named: String = catalogue.room_table.name_of(far) if catalogue != null and catalogue.room_table.has(far) else far
	var label: Label3D = marker_label("", point, WAY_MARKER_COLOR, parent)
	(label as SteadyLabel).point_out(named if not named.is_empty() else "?", view, FIXED_ARROWS.get(direction, ""))
	if view != null:
		view.exit_labels.append(label)
	return label

const WAY_OUT: String = "ExitWayOut_"
const WAY_OUT_LIFT: float = 1.8
const WAY_OUT_OUTLINE: int = 10
const SHOWN_WHEN: StringName = &"shown_when"

static func leads_out(layout: MapLayout, from: StringName, to: StringName) -> bool:
	var at: StringName = to
	while at != from and at != MapLayout.WORLD:
		at = layout.parent_of(at)
	return at != from

static func way_out_far(view: MapRoomView, catalogue: MapCatalogue, direction: String) -> String:
	var frame: StringName = catalogue.layout.frame_of(view.id)
	if frame == MapLayout.WORLD or catalogue.layout.miniature_space(frame):
		return ""
	var far: String = BakedRooms.exit_word(catalogue, view.id, direction, "target")
	if not catalogue.room_table.has(far) or catalogue.room_table.name_of(far).is_empty():
		return ""
	return far if leads_out(catalogue.layout, frame, catalogue.layout.frame_of(far)) else ""

static func may_name(catalogue: MapCatalogue, id: String, direction: String, far: String) -> bool:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	return policy.mapped(far) and not policy.way_unknown(catalogue, id, direction)

static func build_way_out_label(view: MapRoomView, catalogue: MapCatalogue, direction: String, point: Vector3) -> void:
	var far: String = way_out_far(view, catalogue, direction)
	if far.is_empty():
		return
	var holder := Node3D.new()
	holder.name = WAY_OUT + direction
	var arrow := view.find_child(WAY_ARROW + direction, true, false) as SteadyLabel
	view.add_child(holder)
	InsideOnly.face_exit(holder, catalogue, view.id, direction)
	var at: Vector3 = point + Vector3.UP * WAY_OUT_LIFT if arrow == null else place_in(view, arrow)
	var label: Label3D = way_marker(view, catalogue, far, at, holder, direction)
	if arrow != null:
		(label as SteadyLabel).name_beside(arrow)
	label.set_meta(SHOWN_WHEN, may_name.bind(catalogue, view.id, direction, far))
	(label as SteadyLabel).yields = true
	(label as SteadyLabel).liftable = true
	(label as SteadyLabel).draw_over()
	label.outline_size = WAY_OUT_OUTLINE
	label.visible = false

static func place_in(view: MapRoomView, piece: Node3D) -> Vector3:
	var place: Vector3 = piece.position
	var above := piece.get_parent() as Node3D
	while above != null and above != view:
		place = above.transform * place
		above = above.get_parent() as Node3D
	return place

static func name_at_mark(view: MapRoomView, direction: String) -> void:
	var holder: Node = view.get_node_or_null(WAY_OUT + direction)
	if holder != null:
		(holder.get_child(0) as SteadyLabel).name_only()

const EXIT_POINTS: StringName = &"exit_points"
const ARROW_REACH: float = OneWayMark.LENGTH * 0.5 + OneWayMark.RIM_GROW * 1.8
const EDGE_REACH: float = 1.1

static func build_exit_marker(view: MapRoomView, catalogue: MapCatalogue, direction: String, point: Vector3) -> void:
	var points: Dictionary = view.get_meta(EXIT_POINTS, {})
	points[direction] = point
	view.set_meta(EXIT_POINTS, points)
	build_way_out_label(view, catalogue, direction, point)
	var warning: String = ExitSigns.warning(catalogue, view.id, direction)
	var side: int = Grid.SIDES.find(direction)
	var manner: String = BakedRooms.exit_word(catalogue, view.id, direction, "manner")
	if side < 0 and manner == "climb":
		manner = ""
	var signs: PackedStringArray = exit_signs(catalogue, view.id, direction, warning, manner)
	if warning.is_empty() and manner.is_empty() and signs.is_empty(): return
	var way: String = BakedRooms.exit_word(catalogue, view.id, direction, "climb_way") if "climb" in manner or "fall" in manner else ""
	var marker := Node3D.new()
	marker.name = ("ExitWarning_" if not warning.is_empty() else "ExitManner_" if not manner.is_empty() else "ExitSign_") + direction
	marker.set_meta("warning", warning)
	marker.set_meta("manner", manner)
	marker.set_meta("way", way)
	marker.set_meta("signs", signs)
	marker.set_meta("point", point)
	view.add_child(marker)
	InsideOnly.face_exit(marker, catalogue, view.id, direction)
	InsideOnly.blind(marker, HouseDoor.mark_unseen_from(catalogue, view.id, direction), false)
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
		view.exit_labels.append(marker_label(text, point + Vector3.UP * 0.55, color, marker))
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
		var at: Vector3 = held_back(view, side, point - normal * (1.3 if edged else 0.0), ARROW_REACH)
		at.y = DrawnGround.in_room(view, Vector3(at.x, 0.0, at.z)) + 0.06
		OneWayMark.stand(marks, arrow, at, normal)
		if arrow == OneWayMark.LEAVE:
			name_at_mark(view, direction)
	if not edged:
		return
	var ink := MaterialLibrary.standard(mark_color(manner), Chamber.PLAIN_ROUGHNESS, MaterialLibrary.UNSHADED)
	var edge_at: Vector3 = held_back(view, side, center, EDGE_REACH) - normal * 0.2 + normal * (0.75 if manner.begins_with("climb") else 0.0)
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
		manner = BakedRooms.exit_word(catalogue, id, direction, "manner")
	var taken: String = KnownExits.target(catalogue, id, direction)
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
	if BakedRooms.exit_flag(catalogue, id, direction, "into_noride") and not HouseReach.in_house(catalogue, taken):
		signs.append(SIGN_NO_RIDE)
	if DiscoveryPolicy.of(catalogue).troll and str(catalogue.field(id, "sundeath", "")) != "SUNDEATH" \
			and str(catalogue.field(taken, "sundeath", "")) == "SUNDEATH":
		signs.append(SIGN_SUNDEATH)
	if DiscoveryPolicy.of(catalogue).portal_signs and str(catalogue.field(id, "portable", "")) != "NOT_PORTABLE" \
			and str(catalogue.field(taken, "portable", "")) == "NOT_PORTABLE":
		signs.append(SIGN_NO_PORTAL)
	return signs

static func has_signs(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return not sign_kinds(catalogue, id, direction).is_empty()

const HOUSE_CLEAR: float = 0.3

static func front_reach(layout: MapLayout, id: String, side: int) -> float:
	var house: Dictionary = SpaceRead.house_front(layout, id, side)
	if house.is_empty():
		return INF
	var towards: Vector3i = Grid.OFFSETS[side]
	var at: Vector2 = house["at"]
	var size: Vector2 = house["size"]
	return at.x * towards.x + at.y * towards.y - (size.x if towards.x != 0 else size.y) * 0.5

static func way_reach(catalogue: MapCatalogue, id: String, side: int, free: float) -> float:
	if catalogue.layout == null:
		return free
	var near: float = front_reach(catalogue.layout, id, side) - HOUSE_CLEAR
	if near >= free or near < -Grid.SIZE * 0.5 or HouseDoor.kept_from(catalogue, WayRecords.side_row(catalogue, id, Grid.SIDES[side]), id):
		return free
	return near

static func before_house(view: MapRoomView, side: int, free: float) -> float:
	var build: RoomBuild = view.room_build
	if side < 0 or build == null or build.catalogue == null or not build.catalogue.room_table.has(view.id):
		return free
	return way_reach(build.catalogue, view.id, side, free)

static func held_back(view: MapRoomView, side: int, at: Vector3, half_length: float) -> Vector3:
	var normal: Vector3 = view.normals[side]
	var far: float = at.dot(normal) + half_length
	return at - normal * (far - before_house(view, side, far))

const POST_HEIGHT: float = 1.4
const SIGN_CLEAR: float = 0.63
const POST_ASIDE: float = SIGN_CLEAR + SignKit.BOARD_WIDTH * 0.5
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
		at = normal * before_house(view, side, half - POST_INSET) + along * aside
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
	if build == null or build.catalogue == null or build.catalogue.layout == null or not build.catalogue.room_table.has(view.id):
		return at
	var layout: MapLayout = build.catalogue.layout
	var stand: float = layout.ground.stand_height(view.id) - RectIndex.room_transform(layout, view.id, layout.frame_of(view.id)).origin.y
	var spot: Vector3 = at
	for step: int in range(8):
		if DrawnGround.in_room(view, spot) >= stand - POST_DROP and not DrawnGround.wet_in_room(view, spot):
			return spot
		spot = spot.lerp(Vector3(0.0, spot.y, 0.0), 0.3)
	return spot

static func death_post(seed: int = 0) -> Node3D:
	return warning(SignKit.DEATH, seed)

static func warning(kind: String, seed: int) -> Node3D:
	return SignKit.warning_sign(kind, seed, NatureMeshes.installed(SignKit.WARNING_MODEL))

static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for kind: String in SignKit.WARNINGS:
		drawn.append({"piece": warning(kind, 0)})
	return drawn

const SIGN_CLIMB: String = SignKit.CLIMB
const SIGN_NO_RIDE: String = SignKit.NO_RIDE
const SIGN_FALL: String = SignKit.FALL
const SIGN_DAMAGE: String = SignKit.DAMAGE
const SIGN_NO_FLEE: String = SignKit.NO_FLEE
const SIGN_SUNDEATH: String = SignKit.SUNDEATH
const SIGN_NO_PORTAL: String = SignKit.NO_PORTAL
const SIGN_PREFIX: String = "Sign_"
const SIGN_INSET: float = 1.0
const SIGN_ASIDE: float = SIGN_CLEAR + SignKit.BOARD_WIDTH * 0.5
const SIGN_GAP: float = 0.1
const SIGN_SPACING: float = SignKit.BOARD_WIDTH + SIGN_GAP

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
			at = normal * before_house(view, side, half - SIGN_INSET) + along * aside
			inward = -normal
		else:
			var dx: float = -(POST_FROM_MOUTH + SIGN_SPACING * i)
			if mouth.x + dx < -(half - POST_INSET):
				dx = POST_FROM_MOUTH + SIGN_SPACING * (i + 1)
			at = mouth + Vector3(dx, 0.0, 0.0)
			inward = Vector3.RIGHT if dx > 0.0 else Vector3.LEFT
		var road: Node3D = warning(signs[i], (view.id + ":" + direction + ":" + signs[i]).hash())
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

static func in_piece(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	if not direction in MapLayout.VERTICAL:
		return false
	if catalogue.layout.ground != null and catalogue.layout.ground.land.surface != null and catalogue.layout.ground.land.surface.floor_gem_is_way(id, direction):
		return true
	var portal: Dictionary = BakedEdges.portal_on(catalogue, id, direction)
	return not str(portal.get("in_piece", "")).is_empty() and str(catalogue.layout.space_of(id)) != str(portal.get("space", ""))

static func leaf_replaces_hatch(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return direction == "up" and WayRecords.stood(catalogue, id, direction)

static func build_vertical_door(view: MapRoomView, catalogue: MapCatalogue, entry: Dictionary, direction: String) -> void:
	var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
	if not "DOOR" in entry.get("flags", []) or WayShape.arrow_only(anchor): return
	if leaf_replaces_hatch(catalogue, view.id, direction): return
	if direction == "up" and catalogue != null and catalogue.layout.is_bridge(KnownWays.far_end(catalogue, view.id, "up", DiscoveryPolicy.of(catalogue))): return
	if not anchor.has("border") and not anchor.has("ground_way") and not view.stair_frames.has(direction): return
	var border: bool = anchor.has("border")
	var place: Dictionary = {} if border else WayMouth.cover(WayMouth.stamped(view, direction, anchor), direction)
	if not border and place.is_empty(): return
	var hatch := Node3D.new()
	hatch.name = HATCH + direction
	view.add_child(hatch)
	InsideOnly.face_exit(hatch, catalogue, view.id, direction)
	if border:
		var text: String = KnownExits.label(catalogue, view.id, direction) if direction == "up" else ""
		if not text.is_empty():
			var top: Vector3 = WayShape.in_room(direction, anchor, WayShape.mouth(anchor)) \
				+ Vector3.UP * (maxf(float(anchor.get("rise", 0.0)), 0.0) + 0.9)
			marker_label(text, top, Color("aad6d5") if KnownWays.secret_of(catalogue, view.id, direction) else Color("d0c9ae"), hatch)
		return
	if anchor.has("ground_way"):
		hatch.transform = RoomGroundFrame.ground_node(view).transform * Transform3D(WayShape.turned(direction, anchor), WayShape.point(anchor))
	else:
		var well: Node3D = view.stair_frames[direction].get_parent() as Node3D
		hatch.transform = RoomGroundFrame.ground_node(view).transform * well.transform
	var shell: bool = WayShape.shell_cut(anchor) and not anchor.has("ground_way")
	var head: MeshInstance3D = null if anchor.has("ground_way") or shell else WayModel.head_of(view, direction)
	if head != null:
		var mouth: Dictionary = WayModel.mouth(view, head)
		hatch.transform = mouth["frame"]
		place = {"center": Vector3.ZERO, "size": mouth["size"]}
	if shell:
		place = close_opening(view, catalogue, hatch, anchor, direction, place)
	var on_land: bool = WayModel.is_way(view, direction)
	var secret: bool = KnownWays.secret_of(catalogue, view.id, direction)
	var material: StandardMaterial3D = view.trim
	var center: Vector3 = place["center"]
	var opening: Vector2 = place["size"]
	var seamless: bool = BakedEdges.seamless(catalogue, view.id, direction)
	var door_lid: Dictionary = WayLid.lid_of(view, direction)
	if str(door_lid.get("leaf", "")).is_empty():
		WayLid.count(view, WayLid.UNBAKED)
	var lidless: bool = str(door_lid.get("leaf", "")) == "none"
	if SlidingPanel.draws(door_lid):
		if not KnownExits.covered(catalogue, view.id, direction):
			hang_panel(view, hatch, anchor)
	elif not lidless and not hang_lid(view, hatch, door_lid, direction, center, opening, shell) and (WayMouth.stand_in_lid(anchor) or not KnownExits.covered(catalogue, view.id, direction)):
		for edge: float in ([] if seamless else [-1.0, 1.0]):
			view.box(hatch, center + Vector3.RIGHT * edge * (opening.x / 2.0 + 0.07), Vector3(0.14, 0.16, opening.y), material)
		var stony: Material = stone_lid(view, catalogue, door_lid, direction, seamless)
		var leaf: MeshInstance3D = PlankLid.leaf(view, hatch, opening) if stony == null else view.box(hatch, Vector3.ZERO, lid_size("", opening), stony)
		leaf.name = "DoorLeaf"
		WayLid.hang_leaf(view, leaf, Transform3D.IDENTITY, Vector3.FORWARD, center + Vector3(opening.x / 2.0, 0.08, 0.0), Vector3.ONE,
			Transform3D(Basis(), Vector3(-opening.x / 2.0, 0.05, 0.0)), HATCH_SWING)
	if on_land and head == null:
		lay_lid(view, hatch)
	if BakedEdges.delayed(catalogue, view.id, direction):
		WayLid.slow_leaves([hatch])
	var text: String = KnownExits.label(catalogue, view.id, direction)
	if not text.is_empty():
		door_name_label(text, center + Vector3.UP * 0.6, Color("aad6d5") if secret else Color("d0c9ae"), hatch,
			view.find_child(WAY_ARROW + direction, true, false) as SteadyLabel)

static func hang_panel(view: MapRoomView, hatch: Node3D, anchor: Dictionary) -> void:
	var leaf: MeshInstance3D = SlidingPanel.leaf(view, hatch, anchor)
	if leaf != null:
		leaf.name = "DoorLeaf"

static func close_opening(view: MapRoomView, catalogue: MapCatalogue, hatch: Node3D, anchor: Dictionary, direction: String, place: Dictionary) -> Dictionary:
	var unstretched: Dictionary = anchor.duplicate()
	unstretched.erase(WayShape.BACK)
	var cut: Rect2 = (RoomSpots.hole_rect(unstretched) if direction == "down" else WayShape.stairwell_rect(direction, unstretched)).grow(WayShape.opening_margin())
	var quarters: int = roundi(WayShape.exit_turn(direction, anchor) / (PI / 2.0))
	var back: Basis = WayShape.back_of(anchor)
	var size: Vector2 = Vector2(cut.size.y, cut.size.x) if posmod(quarters, 2) == 1 else cut.size
	var scale: float = 1.0 if catalogue == null else clampf(catalogue.layout.scale_of(view.id), 0.01, 1.0)
	var ground: Transform3D = RoomGroundFrame.ground_node(view).transform
	var spot: Vector3 = WayShape.point(anchor)
	var off: Vector3 = back * Vector3(cut.get_center().x - spot.x, 0.0, cut.get_center().y - spot.z)
	var at := Vector3(spot.x + off.x, (ground.affine_inverse() * hatch.transform).origin.y, spot.z + off.z)
	hatch.transform = ground * Transform3D(back * Basis(Vector3.UP, quarters * PI / 2.0), at)
	return WayShape.whole_hatch(size, (place["center"] as Vector3).y, scale)

static func back_the_lid(view: MapRoomView, leaf: MeshInstance3D, rest: Transform3D, made: String, center: Vector3, opening: Vector2) -> void:
	var material: Material = WayMaterial.plain(view.kit_tint, WayMaterial.TIMBER) if made == "growth" else view.stone[0]
	var sheet: MeshInstance3D = view.box(leaf, Vector3.ZERO, lid_size("", opening), material)
	sheet.name = "LidSheet"
	sheet.transform = rest.affine_inverse() * Transform3D(Basis(), center + Vector3.UP * (0.0 if center.y < 0.0 else 0.05))

static func lay_lid(view: MapRoomView, hatch: Node3D) -> void:
	var box := AABB()
	var found: bool = false
	for piece: Node in hatch.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = piece as MeshInstance3D
		if mesh.mesh == null:
			continue
		var to_hatch: Transform3D = mesh.transform
		var up: Node = mesh.get_parent()
		while up != hatch and up is Node3D:
			to_hatch = (up as Node3D).transform * to_hatch
			up = up.get_parent()
		var piece_box: AABB = to_hatch * mesh.mesh.get_aabb()
		box = piece_box if not found else box.merge(piece_box)
		found = true
	if not found:
		return
	Placement.lay_on_land(hatch, AABB(Vector3(box.position.x, 0.0, box.position.z), Vector3(box.size.x, 0.0, box.size.z)),
		func(at: Vector3) -> float: return DrawnGround.in_room(view, at * Vector3(1, 0, 1)))

static func stone_lid(view: MapRoomView, catalogue: MapCatalogue, lid: Dictionary, direction: String, seamless: bool) -> Material:
	var found: bool = bool(lid.get("secret", false)) and catalogue != null and not DiscoveryPolicy.of(catalogue).way_unknown(catalogue, view.id, direction)
	return view.stone[0] if lid_of_stone(lid, found, seamless) else null

static func lid_of_stone(lid: Dictionary, found: bool, seamless: bool) -> bool:
	return seamless or str(WayLid.state_look(lid, found).get("material", "")) in STONE_LIDS

const STONE_LIDS: Array[String] = ["stone", "marble", "granite", "rock"]

const CARPET_SWING: float = PI - 0.12

const LID_MADE: Dictionary = {"growth": "growth", "boulder": "rock", "coffin": "furniture", "altar": "furniture", "carpet": "cloth"}

static func lid_size(lid_leaf: String, opening: Vector2) -> Vector3:
	match str(LID_MADE.get(lid_leaf, "")):
		"growth":
			return Vector3(opening.x + 0.3, 0.55, opening.y + 0.3)
		"rock":
			return Vector3(opening.x + 0.3, 0.7, opening.y + 0.3)
		"furniture":
			return Vector3(opening.x + 0.2, 0.55 if lid_leaf == "coffin" else 0.8, opening.y + 0.2)
		"cloth":
			return Vector3(opening.x + 0.5, 0.03, opening.y + 0.5)
	return Vector3(opening.x, 0.1, opening.y)

static func hang_lid(view: MapRoomView, hatch: Node3D, lid: Dictionary, direction: String, center: Vector3, opening: Vector2,
		sheeted: bool = false) -> bool:
	var lid_leaf: String = str(lid.get("leaf", ""))
	var made: String = str(LID_MADE.get(lid_leaf, ""))
	var mesh: Mesh = null
	var turn := Basis()
	var size: Vector3 = lid_size(lid_leaf, opening)
	var material: Material = null
	var swing: float = HATCH_SWING
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.id + ":" + direction + ":lid").hash()
	if made in ["growth", "rock"]:
		if not NatureKit.available():
			return false
		var pool: Array[String] = NatureKit.HEDGE_PLANTS if made == "growth" else NatureKit.BANK_ROCKS
		mesh = NatureMeshes.mesh(pool[rng.randi() % pool.size()])
		if mesh != null:
			material = view.shaded_material(mesh, rng.randi() % view.SHADES.size())
	elif made == "furniture":
		var piece: String = "coffin" if lid_leaf == "coffin" else "altar_stone"
		if not NatureKit.available():
			return false
		mesh = NatureMeshes.mesh(piece)
		turn = Basis(Vector3.UP, PI / 2.0) if piece == "coffin" else Basis()
	elif made == "cloth":
		var shape := ShapeLibrary.make_box(Vector3(1.0, 1.0, 1.0))
		mesh = shape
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
	if sheeted and made != "cloth":
		back_the_lid(view, leaf, rest, made, center, opening)
	return true

static func in_stairwell(view: MapRoomView, point: Vector3, radius: float) -> bool:
	return KeptClear.in_wells(stairwells(view), point, radius)

static func stairwells(view: MapRoomView) -> Array[Rect2]:
	return KeptClear.wells(view.vertical_exits, view.anchors, view.kept_clear)

static func keep_clear_of_spaces(view: MapRoomView, catalogue: MapCatalogue) -> void:
	view.kept_clear = KeptClear.of(catalogue, view.id, view.miniature, view.vertical_exits, view.anchors)

static func stair_hole(view: MapRoomView) -> Rect2:
	var anchor: Dictionary = view.anchors.get("exit:down", {})
	if not WayShape.has_down_opening(anchor):
		return Rect2()
	if WayModel.is_way(view, "down"):
		return Rect2()
	return RoomSpots.hole_rect(anchor)

static func set_exit_labels_visible(view: MapRoomView, value: bool) -> void:
	for label: Label3D in view.exit_labels:
		label.visible = value and (not label.has_meta(SHOWN_WHEN) or bool((label.get_meta(SHOWN_WHEN) as Callable).call()))
		InsideOnly.look_again(label)

const EXIT_MARKS: StringName = &"exit_marks"

static func set_exit_marks_visible(view: MapRoomView, value: bool) -> void:
	for marks: Node3D in view.get_meta(EXIT_MARKS, []) as Array:
		marks.visible = value
		InsideOnly.look_again(marks)

static func exit_marks_visible(view: MapRoomView) -> bool:
	for marks: Node3D in view.get_meta(EXIT_MARKS, []) as Array:
		if marks.visible:
			return true
	return false
