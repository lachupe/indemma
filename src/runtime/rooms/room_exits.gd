class_name RoomExits
extends RefCounted
const LapSpy_room_exits = preload("res://tools/lap_spy.gd")

const WAY_ARROW: String = "WayArrow_"
const HATCH: String = "Hatch_"
const HATCH_SWING: float = PI / 2.0 + 0.18

static func build_scramble(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, lift: float) -> void:
	LapSpy_room_exits.lap("room_exits:9")
	if not NatureKit.available():
		LapSpy_room_exits.lap("room_exits:10")
		return
	LapSpy_room_exits.lap("room_exits:11")
	var rng := RandomNumberGenerator.new()
	LapSpy_room_exits.lap("room_exits:12")
	rng.seed = (view.edge_key(side) + ":climb").hash()
	LapSpy_room_exits.lap("room_exits:13")
	var normal: Vector3 = view.normals[side]
	LapSpy_room_exits.lap("room_exits:14")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_exits.lap("room_exits:15")
	var wooded: bool = view.terrain in ["FOREST", "BRUSH"]
	LapSpy_room_exits.lap("room_exits:16")
	var wanted: Array[Array] = []
	LapSpy_room_exits.lap("room_exits:17")
	for i: int in range(2 if wooded else 3):
		LapSpy_room_exits.lap("room_exits:18")
		wanted.append(["log_small" if wooded else "scree", rng.randf_range(-1.0, 1.0), rng.randf_range(-0.7, 0.7),
			rng.randf_range(0.16, 0.24) if wooded else rng.randf_range(0.22, 0.34), wooded])
	LapSpy_room_exits.lap("room_exits:20")
	for sign_value: float in [-1.0, 1.0]:
		LapSpy_room_exits.lap("room_exits:21")
		var rocks: Array[String] = NatureKit.BANK_ROCKS
		LapSpy_room_exits.lap("room_exits:22")
		wanted.append(["stump" if wooded else rocks[rng.randi() % rocks.size()], sign_value * rng.randf_range(1.6, 2.2),
			rng.randf_range(-0.5, 0.5), rng.randf_range(0.55, 0.8) if wooded else rng.randf_range(0.8, 1.2), false])
		LapSpy_room_exits.lap("room_exits:24")
		wanted.append(["log" if wooded else rocks[rng.randi() % rocks.size()], sign_value * rng.randf_range(2.5, 3.3),
			rng.randf_range(-0.6, 0.6), rng.randf_range(0.4, 0.55) if wooded else rng.randf_range(0.5, 0.85), wooded])
	LapSpy_room_exits.lap("room_exits:26")
	for spec: Array in wanted:
		LapSpy_room_exits.lap("room_exits:27")
		var piece: String = spec[0]
		LapSpy_room_exits.lap("room_exits:28")
		var mesh: Mesh = NatureMeshes.mesh(piece)
		LapSpy_room_exits.lap("room_exits:29")
		if mesh == null:
			LapSpy_room_exits.lap("room_exits:30")
			continue
		LapSpy_room_exits.lap("room_exits:31")
		var shade: int = rng.randi() % view.SHADES.size()
		LapSpy_room_exits.lap("room_exits:32")
		var jitter: float = rng.randf_range(-0.3, 0.3)
		LapSpy_room_exits.lap("room_exits:33")
		var turn: float = rng.randf_range(0.0, TAU)
		LapSpy_room_exits.lap("room_exits:34")
		var at: Vector3 = plane + normal * float(spec[2]) + tangent * float(spec[1])
		LapSpy_room_exits.lap("room_exits:35")
		var slope: Vector3 = RoomGroundFrame.ground_slope(view, at, tangent, normal)
		LapSpy_room_exits.lap("room_exits:36")
		var height: float = float(spec[3])
		LapSpy_room_exits.lap("room_exits:37")
		var low: bool = piece in ["scree", "log_small"]
		LapSpy_room_exits.lap("room_exits:38")
		if slope.length() > RoomBands.STEEP_BANK and not low:
			LapSpy_room_exits.lap("room_exits:39")
			if absf(float(spec[1])) > 2.4:
				LapSpy_room_exits.lap("room_exits:40")
				continue
			LapSpy_room_exits.lap("room_exits:41")
			height *= 0.7
		LapSpy_room_exits.lap("room_exits:42")
		var node := MeshInstance3D.new()
		LapSpy_room_exits.lap("room_exits:43")
		node.mesh = mesh
		LapSpy_room_exits.lap("room_exits:44")
		var size: float = height / maxf(NatureKit.height_of(piece), 0.01)
		LapSpy_room_exits.lap("room_exits:45")
		node.scale = Vector3.ONE * size
		LapSpy_room_exits.lap("room_exits:46")
		var long_x: bool = mesh.get_aabb().size.x >= mesh.get_aabb().size.z
		LapSpy_room_exits.lap("room_exits:47")
		var yaw: float = CaveKit.facing(normal) + (0.0 if long_x else PI * 0.5) + jitter if bool(spec[4]) else turn
		LapSpy_room_exits.lap("room_exits:48")
		node.rotation = Vector3(0.0, yaw, 0.0)
		LapSpy_room_exits.lap("room_exits:49")
		node.position = at
		LapSpy_room_exits.lap("room_exits:50")
		var reach: float = NatureKit.width_of(piece) * size * 0.5
		LapSpy_room_exits.lap("room_exits:51")
		var standing: bool = piece == "stump"
		LapSpy_room_exits.lap("room_exits:52")
		if slope.length() > RoomBands.SLOPED_BANK:
			LapSpy_room_exits.lap("room_exits:53")
			Placement.settle(node, RoomGroundFrame.lie_on_slope(view, node, slope, reach, tangent, normal, RoomBands.MAX_HEDGE_LEAN if standing else RoomBands.MAX_BANK_LEAN),
				-lift - height * (0.05 if low else 0.2), view, surface)
		else:
			LapSpy_room_exits.lap("room_exits:56")
			Placement.settle(node, RoomGroundFrame.lowest_ground(view, node.position, reach, tangent, normal), -lift - height * (0.05 if low else 0.2), view, surface)
		LapSpy_room_exits.lap("room_exits:57")
		var material: ShaderMaterial = view.kit_material(mesh) if wooded else view.shaded_material(mesh, shade)
		LapSpy_room_exits.lap("room_exits:58")
		node.material_override = material
		LapSpy_room_exits.lap("room_exits:59")
		node.set_meta("opaque_material", material)
		LapSpy_room_exits.lap("room_exits:60")
		node.set_meta("scramble", piece)
		LapSpy_room_exits.lap("room_exits:61")
		surface.add_child(node)

static func marker_label(text: String, point: Vector3, color: Color, parent: Node3D) -> Label3D:
	LapSpy_room_exits.lap("room_exits:64")
	var label := SteadyLabel.make(text, point, color, 15.0)
	LapSpy_room_exits.lap("room_exits:65")
	DrawReach.camera_end(label, 65.0)
	LapSpy_room_exits.lap("room_exits:66")
	parent.add_child(label)
	LapSpy_room_exits.lap("room_exits:67")
	return label

static func door_name_label(text: String, point: Vector3, color: Color, parent: Node3D, arrow: SteadyLabel) -> SteadyLabel:
	LapSpy_room_exits.lap("room_exits:70")
	var label := marker_label(text, point, color, parent) as SteadyLabel
	LapSpy_room_exits.lap("room_exits:71")
	if arrow != null:
		LapSpy_room_exits.lap("room_exits:72")
		label.yields = true
		LapSpy_room_exits.lap("room_exits:73")
		label.liftable = true
		LapSpy_room_exits.lap("room_exits:74")
		arrow.draw_over()
		LapSpy_room_exits.lap("room_exits:75")
		DrawReach.camera_end(arrow, 65.0)
	LapSpy_room_exits.lap("room_exits:76")
	return label

const WAY_MARKER_COLOR: Color = Color("d0c9ae")

const FIXED_ARROWS: Dictionary[String, String] = {"up": "↑", "down": "↓"}

static func way_marker(view: MapRoomView, catalogue: MapCatalogue, far: String, point: Vector3, parent: Node3D,
		direction: String = "") -> Label3D:
	LapSpy_room_exits.lap("room_exits:84")
	var named: String = catalogue.room_table.name_of(far) if catalogue != null and catalogue.room_table.has(far) else far
	LapSpy_room_exits.lap("room_exits:85")
	var label: Label3D = marker_label("", point, WAY_MARKER_COLOR, parent)
	LapSpy_room_exits.lap("room_exits:86")
	(label as SteadyLabel).point_out(named if not named.is_empty() else "?", view, FIXED_ARROWS.get(direction, ""))
	LapSpy_room_exits.lap("room_exits:87")
	if view != null:
		LapSpy_room_exits.lap("room_exits:88")
		view.exit_labels.append(label)
	LapSpy_room_exits.lap("room_exits:89")
	return label

const WAY_OUT: String = "ExitWayOut_"
const WAY_OUT_LIFT: float = 1.8
const WAY_OUT_OUTLINE: int = 10
const SHOWN_WHEN: StringName = &"shown_when"

static func leads_out(layout: MapLayout, from: StringName, to: StringName) -> bool:
	LapSpy_room_exits.lap("room_exits:97")
	var at: StringName = to
	LapSpy_room_exits.lap("room_exits:98")
	while at != from and at != MapLayout.WORLD:
		LapSpy_room_exits.lap("room_exits:99")
		at = layout.parent_of(at)
	LapSpy_room_exits.lap("room_exits:100")
	return at != from

static func way_out_far(view: MapRoomView, catalogue: MapCatalogue, direction: String) -> String:
	LapSpy_room_exits.lap("room_exits:103")
	var frame: StringName = catalogue.layout.frame_of(view.id)
	LapSpy_room_exits.lap("room_exits:104")
	if frame == MapLayout.WORLD or catalogue.layout.miniature_space(frame):
		LapSpy_room_exits.lap("room_exits:105")
		return ""
	LapSpy_room_exits.lap("room_exits:106")
	var far: String = BakedRooms.exit_word(catalogue, view.id, direction, "target")
	LapSpy_room_exits.lap("room_exits:107")
	if not catalogue.room_table.has(far) or catalogue.room_table.name_of(far).is_empty():
		LapSpy_room_exits.lap("room_exits:108")
		return ""
	LapSpy_room_exits.lap("room_exits:109")
	return far if leads_out(catalogue.layout, frame, catalogue.layout.frame_of(far)) else ""

static func may_name(catalogue: MapCatalogue, id: String, direction: String, far: String) -> bool:
	LapSpy_room_exits.lap("room_exits:112")
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	LapSpy_room_exits.lap("room_exits:113")
	return policy.mapped(far) and not policy.way_unknown(catalogue, id, direction)

static func build_way_out_label(view: MapRoomView, catalogue: MapCatalogue, direction: String, point: Vector3) -> void:
	LapSpy_room_exits.lap("room_exits:116")
	var far: String = way_out_far(view, catalogue, direction)
	LapSpy_room_exits.lap("room_exits:117")
	if far.is_empty():
		LapSpy_room_exits.lap("room_exits:118")
		return
	LapSpy_room_exits.lap("room_exits:119")
	var holder := Node3D.new()
	LapSpy_room_exits.lap("room_exits:120")
	holder.name = WAY_OUT + direction
	LapSpy_room_exits.lap("room_exits:121")
	var arrow := view.find_child(WAY_ARROW + direction, true, false) as SteadyLabel
	LapSpy_room_exits.lap("room_exits:122")
	view.add_child(holder)
	LapSpy_room_exits.lap("room_exits:123")
	InsideOnly.face_exit(holder, catalogue, view.id, direction)
	LapSpy_room_exits.lap("room_exits:124")
	var at: Vector3 = point + Vector3.UP * WAY_OUT_LIFT if arrow == null else place_in(view, arrow)
	LapSpy_room_exits.lap("room_exits:125")
	var label: Label3D = way_marker(view, catalogue, far, at, holder, direction)
	LapSpy_room_exits.lap("room_exits:126")
	if arrow != null:
		LapSpy_room_exits.lap("room_exits:127")
		(label as SteadyLabel).name_beside(arrow)
	LapSpy_room_exits.lap("room_exits:128")
	label.set_meta(SHOWN_WHEN, may_name.bind(catalogue, view.id, direction, far))
	LapSpy_room_exits.lap("room_exits:129")
	(label as SteadyLabel).yields = true
	LapSpy_room_exits.lap("room_exits:130")
	(label as SteadyLabel).liftable = true
	LapSpy_room_exits.lap("room_exits:131")
	(label as SteadyLabel).draw_over()
	LapSpy_room_exits.lap("room_exits:132")
	label.outline_size = WAY_OUT_OUTLINE
	LapSpy_room_exits.lap("room_exits:133")
	label.visible = false

static func place_in(view: MapRoomView, piece: Node3D) -> Vector3:
	LapSpy_room_exits.lap("room_exits:136")
	var place: Vector3 = piece.position
	LapSpy_room_exits.lap("room_exits:137")
	var above := piece.get_parent() as Node3D
	LapSpy_room_exits.lap("room_exits:138")
	while above != null and above != view:
		LapSpy_room_exits.lap("room_exits:139")
		place = above.transform * place
		LapSpy_room_exits.lap("room_exits:140")
		above = above.get_parent() as Node3D
	LapSpy_room_exits.lap("room_exits:141")
	return place

static func name_at_mark(view: MapRoomView, direction: String) -> void:
	LapSpy_room_exits.lap("room_exits:144")
	var holder: Node = view.get_node_or_null(WAY_OUT + direction)
	LapSpy_room_exits.lap("room_exits:145")
	if holder != null:
		LapSpy_room_exits.lap("room_exits:146")
		(holder.get_child(0) as SteadyLabel).name_only()

const EXIT_POINTS: StringName = &"exit_points"
const ARROW_REACH: float = OneWayMark.LENGTH * 0.5 + OneWayMark.RIM_GROW * 1.8
const EDGE_REACH: float = 1.1

static func build_exit_marker(view: MapRoomView, catalogue: MapCatalogue, direction: String, point: Vector3) -> void:
	LapSpy_room_exits.lap("room_exits:153")
	var points: Dictionary = view.get_meta(EXIT_POINTS, {})
	LapSpy_room_exits.lap("room_exits:154")
	points[direction] = point
	LapSpy_room_exits.lap("room_exits:155")
	view.set_meta(EXIT_POINTS, points)
	LapSpy_room_exits.lap("room_exits:156")
	build_way_out_label(view, catalogue, direction, point)
	LapSpy_room_exits.lap("room_exits:157")
	var warning: String = ExitSigns.warning(catalogue, view.id, direction)
	LapSpy_room_exits.lap("room_exits:158")
	var side: int = Grid.SIDES.find(direction)
	LapSpy_room_exits.lap("room_exits:159")
	var manner: String = BakedRooms.exit_word(catalogue, view.id, direction, "manner")
	LapSpy_room_exits.lap("room_exits:160")
	if side < 0 and manner == "climb":
		LapSpy_room_exits.lap("room_exits:161")
		manner = ""
	LapSpy_room_exits.lap("room_exits:162")
	var signs: PackedStringArray = exit_signs(catalogue, view.id, direction, warning, manner)
	LapSpy_room_exits.lap("room_exits:163")
	if warning.is_empty() and manner.is_empty() and signs.is_empty(): return
	LapSpy_room_exits.lap("room_exits:164")
	var way: String = BakedRooms.exit_word(catalogue, view.id, direction, "climb_way") if "climb" in manner or "fall" in manner else ""
	LapSpy_room_exits.lap("room_exits:165")
	var marker := Node3D.new()
	LapSpy_room_exits.lap("room_exits:166")
	marker.name = ("ExitWarning_" if not warning.is_empty() else "ExitManner_" if not manner.is_empty() else "ExitSign_") + direction
	LapSpy_room_exits.lap("room_exits:167")
	marker.set_meta("warning", warning)
	LapSpy_room_exits.lap("room_exits:168")
	marker.set_meta("manner", manner)
	LapSpy_room_exits.lap("room_exits:169")
	marker.set_meta("way", way)
	LapSpy_room_exits.lap("room_exits:170")
	marker.set_meta("signs", signs)
	LapSpy_room_exits.lap("room_exits:171")
	marker.set_meta("point", point)
	LapSpy_room_exits.lap("room_exits:172")
	view.add_child(marker)
	LapSpy_room_exits.lap("room_exits:173")
	InsideOnly.face_exit(marker, catalogue, view.id, direction)
	LapSpy_room_exits.lap("room_exits:174")
	InsideOnly.blind(marker, HouseDoor.mark_unseen_from(catalogue, view.id, direction), false)
	LapSpy_room_exits.lap("room_exits:175")
	var color: Color = mark_color(warning if warning in ["DEATH", "NOT MAPPED"] else manner)
	LapSpy_room_exits.lap("room_exits:176")
	var words: PackedStringArray = []
	LapSpy_room_exits.lap("room_exits:177")
	if warning == "DEATH":
		LapSpy_room_exits.lap("room_exits:178")
		words.append("⚠ DEATH")
	LapSpy_room_exits.lap("room_exits:179")
	var said: PackedStringArray = unsigned_manner(manner, signs)
	LapSpy_room_exits.lap("room_exits:180")
	if not said.is_empty():
		LapSpy_room_exits.lap("room_exits:181")
		words.append(" · ".join(said).to_upper() + {"up": " ▲", "down": " ▼"}.get(way, ""))
	LapSpy_room_exits.lap("room_exits:182")
	if warning == "NOT MAPPED":
		LapSpy_room_exits.lap("room_exits:183")
		words.append(warning)
	LapSpy_room_exits.lap("room_exits:184")
	var text: String = " · ".join(words)
	LapSpy_room_exits.lap("room_exits:185")
	if side < 0 and way.is_empty() and not text.is_empty():
		LapSpy_room_exits.lap("room_exits:186")
		text += " " + ("↑" if direction == "up" else "↓")
	LapSpy_room_exits.lap("room_exits:187")
	if not text.is_empty():
		LapSpy_room_exits.lap("room_exits:188")
		view.exit_labels.append(marker_label(text, point + Vector3.UP * 0.55, color, marker))
	LapSpy_room_exits.lap("room_exits:189")
	var deathly: bool = warning == "DEATH"
	LapSpy_room_exits.lap("room_exits:190")
	if deathly:
		LapSpy_room_exits.lap("room_exits:191")
		stand_death_post(view, marker, direction, point)
	LapSpy_room_exits.lap("room_exits:192")
	var arrow: String = {"ONE WAY": OneWayMark.LEAVE, "NO RETURN": OneWayMark.BLOCKED}.get(warning, "")
	LapSpy_room_exits.lap("room_exits:193")
	if side < 0:
		LapSpy_room_exits.lap("room_exits:194")
		var way_arrow: Label3D = view.find_child(WAY_ARROW + direction, true, false) as Label3D
		LapSpy_room_exits.lap("room_exits:195")
		if way_arrow != null and arrow == OneWayMark.LEAVE:
			LapSpy_room_exits.lap("room_exits:196")
			way_arrow.modulate = OneWayMark.COLOURS[OneWayMark.LEAVE]
		LapSpy_room_exits.lap("room_exits:197")
		arrow = ""
	LapSpy_room_exits.lap("room_exits:198")
	var edged: bool = side >= 0 and ("fall" in manner or manner == "hurts" or (manner.begins_with("climb") and not way.is_empty()))
	LapSpy_room_exits.lap("room_exits:199")
	if signs.is_empty() and arrow.is_empty() and not edged:
		LapSpy_room_exits.lap("room_exits:200")
		return
	LapSpy_room_exits.lap("room_exits:201")
	var marks := Node3D.new()
	LapSpy_room_exits.lap("room_exits:202")
	marks.name = "Marks"
	LapSpy_room_exits.lap("room_exits:203")
	marks.visible = false
	LapSpy_room_exits.lap("room_exits:204")
	marker.add_child(marks)
	LapSpy_room_exits.lap("room_exits:205")
	var known: Array = view.get_meta(EXIT_MARKS, [])
	LapSpy_room_exits.lap("room_exits:206")
	known.append(marks)
	LapSpy_room_exits.lap("room_exits:207")
	view.set_meta(EXIT_MARKS, known)
	LapSpy_room_exits.lap("room_exits:208")
	stand_signs(view, marks, direction, point, signs)
	LapSpy_room_exits.lap("room_exits:209")
	if side < 0:
		LapSpy_room_exits.lap("room_exits:210")
		return
	LapSpy_room_exits.lap("room_exits:211")
	var shapes: ShapeLibrary = MaterialLibrary.shapes()
	LapSpy_room_exits.lap("room_exits:212")
	var normal: Vector3 = view.normals[side]
	LapSpy_room_exits.lap("room_exits:213")
	var along: Vector3 = Vector3(-normal.z, 0, normal.x)
	LapSpy_room_exits.lap("room_exits:214")
	var center: Vector3 = point + Vector3.UP * 0.04
	LapSpy_room_exits.lap("room_exits:215")
	var turn: float = Vector3.FORWARD.signed_angle_to(normal, Vector3.UP)
	LapSpy_room_exits.lap("room_exits:216")
	if not arrow.is_empty():
		LapSpy_room_exits.lap("room_exits:217")
		var at: Vector3 = held_back(view, side, point - normal * (1.3 if edged else 0.0), ARROW_REACH)
		LapSpy_room_exits.lap("room_exits:218")
		at.y = DrawnGround.in_room(view, Vector3(at.x, 0.0, at.z)) + 0.06
		LapSpy_room_exits.lap("room_exits:219")
		OneWayMark.stand(marks, arrow, at, normal)
		LapSpy_room_exits.lap("room_exits:220")
		if arrow == OneWayMark.LEAVE:
			LapSpy_room_exits.lap("room_exits:221")
			name_at_mark(view, direction)
	LapSpy_room_exits.lap("room_exits:222")
	if not edged:
		LapSpy_room_exits.lap("room_exits:223")
		return
	LapSpy_room_exits.lap("room_exits:224")
	var ink := MaterialLibrary.standard(mark_color(manner), Chamber.PLAIN_ROUGHNESS, MaterialLibrary.UNSHADED)
	LapSpy_room_exits.lap("room_exits:225")
	var edge_at: Vector3 = held_back(view, side, center, EDGE_REACH) - normal * 0.2 + normal * (0.75 if manner.begins_with("climb") else 0.0)
	LapSpy_room_exits.lap("room_exits:226")
	edge_at.y = DrawnGround.in_room(view, Vector3(edge_at.x, 0.0, edge_at.z)) + 0.045
	LapSpy_room_exits.lap("room_exits:227")
	var downhill: float = -1.0 if way == "up" else 1.0
	LapSpy_room_exits.lap("room_exits:228")
	mark_piece(marks, shapes.box(Vector3(1.9, 0.035, 0.09)), edge_at, ink, turn)
	LapSpy_room_exits.lap("room_exits:229")
	if "fall" in manner or not way.is_empty():
		LapSpy_room_exits.lap("room_exits:230")
		for tick: float in [-0.75, -0.25, 0.25, 0.75]:
			LapSpy_room_exits.lap("room_exits:231")
			mark_piece(marks, shapes.box(Vector3(0.07, 0.035, 0.5)), edge_at + along * tick + normal * 0.28 * downhill, ink, turn)

static func unsigned_manner(manner: String, signs: PackedStringArray) -> PackedStringArray:
	LapSpy_room_exits.lap("room_exits:234")
	var said: PackedStringArray = []
	LapSpy_room_exits.lap("room_exits:235")
	if manner.is_empty():
		LapSpy_room_exits.lap("room_exits:236")
		return said
	LapSpy_room_exits.lap("room_exits:237")
	for part: String in manner.split(", "):
		LapSpy_room_exits.lap("room_exits:238")
		var sign: String = {"fall": SIGN_FALL, "may fall": SIGN_FALL, "hurts": SIGN_DAMAGE}.get(part, "")
		LapSpy_room_exits.lap("room_exits:239")
		if sign.is_empty() or not signs.has(sign):
			LapSpy_room_exits.lap("room_exits:240")
			said.append(part)
	LapSpy_room_exits.lap("room_exits:241")
	return said

static func exit_signs(catalogue: MapCatalogue, id: String, direction: String, warning: String, manner: String) -> PackedStringArray:
	LapSpy_room_exits.lap("room_exits:244")
	if warning == "DEATH" or not ExitSigns.signs_known(catalogue, id, direction):
		LapSpy_room_exits.lap("room_exits:245")
		return PackedStringArray()
	LapSpy_room_exits.lap("room_exits:246")
	return sign_kinds(catalogue, id, direction, manner)

static func sign_kinds(catalogue: MapCatalogue, id: String, direction: String, manner: String = "") -> PackedStringArray:
	LapSpy_room_exits.lap("room_exits:249")
	var signs: PackedStringArray = []
	LapSpy_room_exits.lap("room_exits:250")
	var entry: Dictionary = catalogue.exits_of(id).get(direction, {})
	LapSpy_room_exits.lap("room_exits:251")
	var flags: Array = entry.get("flags", [])
	LapSpy_room_exits.lap("room_exits:252")
	if manner.is_empty():
		LapSpy_room_exits.lap("room_exits:253")
		manner = BakedRooms.exit_word(catalogue, id, direction, "manner")
	LapSpy_room_exits.lap("room_exits:254")
	var taken: String = KnownExits.target(catalogue, id, direction)
	LapSpy_room_exits.lap("room_exits:255")
	var onward: bool = not taken.is_empty() and not BakedRooms.deathtrap(catalogue, taken)
	LapSpy_room_exits.lap("room_exits:256")
	if manner.begins_with("climb") and Grid.SIDES.has(direction):
		LapSpy_room_exits.lap("room_exits:257")
		signs.append(SIGN_CLIMB)
	LapSpy_room_exits.lap("room_exits:258")
	if "FALL" in flags:
		LapSpy_room_exits.lap("room_exits:259")
		signs.append(SIGN_FALL)
	LapSpy_room_exits.lap("room_exits:260")
	if "DAMAGE" in flags:
		LapSpy_room_exits.lap("room_exits:261")
		signs.append(SIGN_DAMAGE)
	LapSpy_room_exits.lap("room_exits:262")
	if "NO_FLEE" in flags:
		LapSpy_room_exits.lap("room_exits:263")
		signs.append(SIGN_NO_FLEE)
	LapSpy_room_exits.lap("room_exits:264")
	if not onward:
		LapSpy_room_exits.lap("room_exits:265")
		return signs
	LapSpy_room_exits.lap("room_exits:266")
	if BakedRooms.exit_flag(catalogue, id, direction, "into_noride") and not HouseReach.in_house(catalogue, taken):
		LapSpy_room_exits.lap("room_exits:267")
		signs.append(SIGN_NO_RIDE)
	LapSpy_room_exits.lap("room_exits:268")
	if DiscoveryPolicy.of(catalogue).troll and str(catalogue.field(id, "sundeath", "")) != "SUNDEATH" \
			and str(catalogue.field(taken, "sundeath", "")) == "SUNDEATH":
		LapSpy_room_exits.lap("room_exits:270")
		signs.append(SIGN_SUNDEATH)
	LapSpy_room_exits.lap("room_exits:271")
	if DiscoveryPolicy.of(catalogue).portal_signs and str(catalogue.field(id, "portable", "")) != "NOT_PORTABLE" \
			and str(catalogue.field(taken, "portable", "")) == "NOT_PORTABLE":
		LapSpy_room_exits.lap("room_exits:273")
		signs.append(SIGN_NO_PORTAL)
	LapSpy_room_exits.lap("room_exits:274")
	return signs

static func has_signs(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	LapSpy_room_exits.lap("room_exits:277")
	return not sign_kinds(catalogue, id, direction).is_empty()

const HOUSE_CLEAR: float = 0.3

static func front_reach(layout: MapLayout, id: String, side: int) -> float:
	LapSpy_room_exits.lap("room_exits:282")
	var house: Dictionary = SpaceRead.house_front(layout, id, side)
	LapSpy_room_exits.lap("room_exits:283")
	if house.is_empty():
		LapSpy_room_exits.lap("room_exits:284")
		return INF
	LapSpy_room_exits.lap("room_exits:285")
	var towards: Vector3i = Grid.OFFSETS[side]
	LapSpy_room_exits.lap("room_exits:286")
	var at: Vector2 = house["at"]
	LapSpy_room_exits.lap("room_exits:287")
	var size: Vector2 = house["size"]
	LapSpy_room_exits.lap("room_exits:288")
	return at.x * towards.x + at.y * towards.y - (size.x if towards.x != 0 else size.y) * 0.5

static func way_reach(catalogue: MapCatalogue, id: String, side: int, free: float) -> float:
	LapSpy_room_exits.lap("room_exits:291")
	if catalogue.layout == null:
		LapSpy_room_exits.lap("room_exits:292")
		return free
	LapSpy_room_exits.lap("room_exits:293")
	var near: float = front_reach(catalogue.layout, id, side) - HOUSE_CLEAR
	LapSpy_room_exits.lap("room_exits:294")
	if near >= free or near < -Grid.SIZE * 0.5 or HouseDoor.kept_from(catalogue, WayRecords.side_row(catalogue, id, Grid.SIDES[side]), id):
		LapSpy_room_exits.lap("room_exits:295")
		return free
	LapSpy_room_exits.lap("room_exits:296")
	return near

static func before_house(view: MapRoomView, side: int, free: float) -> float:
	LapSpy_room_exits.lap("room_exits:299")
	var build: RoomBuild = view.room_build
	LapSpy_room_exits.lap("room_exits:300")
	if side < 0 or build == null or build.catalogue == null or not build.catalogue.room_table.has(view.id):
		LapSpy_room_exits.lap("room_exits:301")
		return free
	LapSpy_room_exits.lap("room_exits:302")
	return way_reach(build.catalogue, view.id, side, free)

static func held_back(view: MapRoomView, side: int, at: Vector3, half_length: float) -> Vector3:
	LapSpy_room_exits.lap("room_exits:305")
	var normal: Vector3 = view.normals[side]
	LapSpy_room_exits.lap("room_exits:306")
	var far: float = at.dot(normal) + half_length
	LapSpy_room_exits.lap("room_exits:307")
	return at - normal * (far - before_house(view, side, far))

const POST_HEIGHT: float = 1.4
const SIGN_CLEAR: float = 0.63
const POST_ASIDE: float = SIGN_CLEAR + SignKit.BOARD_WIDTH * 0.5
const POST_INSET: float = 0.6
const POST_FROM_MOUTH: float = 1.3
const POST_NAME: String = "DeathPost"

static func stand_death_post(view: MapRoomView, marks: Node3D, direction: String, point: Vector3) -> Node3D:
	LapSpy_room_exits.lap("room_exits:317")
	var side: int = Grid.SIDES.find(direction)
	LapSpy_room_exits.lap("room_exits:318")
	var half: float = Grid.SIZE * 0.5
	LapSpy_room_exits.lap("room_exits:319")
	var at := Vector3(point.x, 0.0, point.z)
	LapSpy_room_exits.lap("room_exits:320")
	var inward := Vector3.BACK
	LapSpy_room_exits.lap("room_exits:321")
	if side >= 0:
		LapSpy_room_exits.lap("room_exits:322")
		var normal: Vector3 = view.normals[side]
		LapSpy_room_exits.lap("room_exits:323")
		var along := Vector3(-normal.z, 0, normal.x)
		LapSpy_room_exits.lap("room_exits:324")
		var aside: float = at.dot(along) + POST_ASIDE
		LapSpy_room_exits.lap("room_exits:325")
		if aside > half - POST_INSET:
			LapSpy_room_exits.lap("room_exits:326")
			aside = at.dot(along) - POST_ASIDE
		LapSpy_room_exits.lap("room_exits:327")
		at = normal * before_house(view, side, half - POST_INSET) + along * aside
		LapSpy_room_exits.lap("room_exits:328")
		inward = -normal
	else:
		LapSpy_room_exits.lap("room_exits:330")
		at.x += POST_FROM_MOUTH if at.x + POST_FROM_MOUTH <= half - POST_INSET else -POST_FROM_MOUTH
		LapSpy_room_exits.lap("room_exits:331")
		inward = Vector3.RIGHT if at.x < point.x else Vector3.LEFT
	LapSpy_room_exits.lap("room_exits:332")
	at = on_floor(view, at)
	LapSpy_room_exits.lap("room_exits:333")
	var post: Node3D = death_post((view.id + ":" + direction).hash())
	LapSpy_room_exits.lap("room_exits:334")
	post.name = POST_NAME
	LapSpy_room_exits.lap("room_exits:335")
	post.position = at + Vector3.UP * DrawnGround.in_room(view, at)
	LapSpy_room_exits.lap("room_exits:336")
	post.rotation.y = atan2(inward.x, inward.z)
	LapSpy_room_exits.lap("room_exits:337")
	marks.add_child(post)
	LapSpy_room_exits.lap("room_exits:338")
	return post

const POST_DROP: float = 1.0

static func on_floor(view: MapRoomView, at: Vector3) -> Vector3:
	LapSpy_room_exits.lap("room_exits:343")
	var build: RoomBuild = view.room_build
	LapSpy_room_exits.lap("room_exits:344")
	if build == null or build.catalogue == null or build.catalogue.layout == null or not build.catalogue.room_table.has(view.id):
		LapSpy_room_exits.lap("room_exits:345")
		return at
	LapSpy_room_exits.lap("room_exits:346")
	var layout: MapLayout = build.catalogue.layout
	LapSpy_room_exits.lap("room_exits:347")
	var stand: float = layout.ground.stand_height(view.id) - RectIndex.room_transform(layout, view.id, layout.frame_of(view.id)).origin.y
	LapSpy_room_exits.lap("room_exits:348")
	var spot: Vector3 = at
	LapSpy_room_exits.lap("room_exits:349")
	for step: int in range(8):
		LapSpy_room_exits.lap("room_exits:350")
		if DrawnGround.in_room(view, spot) >= stand - POST_DROP:
			LapSpy_room_exits.lap("room_exits:351")
			return spot
		LapSpy_room_exits.lap("room_exits:352")
		spot = spot.lerp(Vector3(0.0, spot.y, 0.0), 0.3)
	LapSpy_room_exits.lap("room_exits:353")
	return spot

static func death_post(seed: int = 0) -> Node3D:
	LapSpy_room_exits.lap("room_exits:356")
	return warning(SignKit.DEATH, seed)

static func warning(kind: String, seed: int) -> Node3D:
	LapSpy_room_exits.lap("room_exits:359")
	return SignKit.warning_sign(kind, seed, NatureMeshes.installed(SignKit.WARNING_MODEL))

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_room_exits.lap("room_exits:362")
	var drawn: Array[Dictionary] = []
	LapSpy_room_exits.lap("room_exits:363")
	for kind: String in SignKit.WARNINGS:
		LapSpy_room_exits.lap("room_exits:364")
		drawn.append({"piece": warning(kind, 0)})
	LapSpy_room_exits.lap("room_exits:365")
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
	LapSpy_room_exits.lap("room_exits:381")
	var side: int = Grid.SIDES.find(direction)
	LapSpy_room_exits.lap("room_exits:382")
	var half: float = Grid.SIZE * 0.5
	LapSpy_room_exits.lap("room_exits:383")
	var mouth := Vector3(point.x, 0.0, point.z)
	LapSpy_room_exits.lap("room_exits:384")
	for i: int in signs.size():
		LapSpy_room_exits.lap("room_exits:385")
		var at: Vector3
		LapSpy_room_exits.lap("room_exits:386")
		var inward: Vector3
		LapSpy_room_exits.lap("room_exits:387")
		if side >= 0:
			LapSpy_room_exits.lap("room_exits:388")
			var normal: Vector3 = view.normals[side]
			LapSpy_room_exits.lap("room_exits:389")
			var along := Vector3(-normal.z, 0, normal.x)
			LapSpy_room_exits.lap("room_exits:390")
			var line: float = mouth.dot(along)
			LapSpy_room_exits.lap("room_exits:391")
			var aside: float = line - SIGN_ASIDE - SIGN_SPACING * i
			LapSpy_room_exits.lap("room_exits:392")
			if aside < -(half - SIGN_INSET):
				LapSpy_room_exits.lap("room_exits:393")
				aside = line + POST_ASIDE + SIGN_SPACING * (i + 1)
			LapSpy_room_exits.lap("room_exits:394")
			at = normal * before_house(view, side, half - SIGN_INSET) + along * aside
			LapSpy_room_exits.lap("room_exits:395")
			inward = -normal
		else:
			LapSpy_room_exits.lap("room_exits:397")
			var dx: float = -(POST_FROM_MOUTH + SIGN_SPACING * i)
			LapSpy_room_exits.lap("room_exits:398")
			if mouth.x + dx < -(half - POST_INSET):
				LapSpy_room_exits.lap("room_exits:399")
				dx = POST_FROM_MOUTH + SIGN_SPACING * (i + 1)
			LapSpy_room_exits.lap("room_exits:400")
			at = mouth + Vector3(dx, 0.0, 0.0)
			LapSpy_room_exits.lap("room_exits:401")
			inward = Vector3.RIGHT if dx > 0.0 else Vector3.LEFT
		LapSpy_room_exits.lap("room_exits:402")
		var road: Node3D = warning(signs[i], (view.id + ":" + direction + ":" + signs[i]).hash())
		LapSpy_room_exits.lap("room_exits:403")
		road.name = SIGN_PREFIX + signs[i]
		LapSpy_room_exits.lap("room_exits:404")
		road.set_meta("sign", signs[i])
		LapSpy_room_exits.lap("room_exits:405")
		road.position = at + Vector3.UP * DrawnGround.in_room(view, at)
		LapSpy_room_exits.lap("room_exits:406")
		road.rotation.y = atan2(inward.x, inward.z)
		LapSpy_room_exits.lap("room_exits:407")
		marks.add_child(road)

static func mark_piece(parent: Node3D, shape: Mesh, at: Vector3, paint: Material, turn: float = 0.0) -> MeshInstance3D:
	LapSpy_room_exits.lap("room_exits:410")
	var piece := MeshInstance3D.new()
	LapSpy_room_exits.lap("room_exits:411")
	piece.mesh = shape
	LapSpy_room_exits.lap("room_exits:412")
	piece.material_override = paint
	LapSpy_room_exits.lap("room_exits:413")
	piece.set_meta("opaque_material", paint)
	LapSpy_room_exits.lap("room_exits:414")
	DrawReach.none(piece)
	LapSpy_room_exits.lap("room_exits:415")
	piece.position = at
	LapSpy_room_exits.lap("room_exits:416")
	piece.rotation.y = turn
	LapSpy_room_exits.lap("room_exits:417")
	parent.add_child(piece)
	LapSpy_room_exits.lap("room_exits:418")
	return piece

const MARK_COLORS: Dictionary = {
	"DEATH": Color("ea8070"), "NOT MAPPED": Color("9eaab0"),
	"climb": Color("c8b47e"), "fall": Color("d49068"), "hurts": Color("d49068"),
	"climb, may fall": Color("d49068"), "climb, hurts": Color("d49068"),
}

static func mark_color(kind: String) -> Color:
	LapSpy_room_exits.lap("room_exits:427")
	return MARK_COLORS.get(kind, MARK_COLORS["NOT MAPPED"])

static func in_piece(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	LapSpy_room_exits.lap("room_exits:430")
	if not direction in MapLayout.VERTICAL:
		LapSpy_room_exits.lap("room_exits:431")
		return false
	LapSpy_room_exits.lap("room_exits:432")
	if catalogue.layout.ground != null and catalogue.layout.ground.land.surface != null and catalogue.layout.ground.land.surface.floor_gem_is_way(id, direction):
		LapSpy_room_exits.lap("room_exits:433")
		return true
	LapSpy_room_exits.lap("room_exits:434")
	var portal: Dictionary = BakedEdges.portal_on(catalogue, id, direction)
	LapSpy_room_exits.lap("room_exits:435")
	return not str(portal.get("in_piece", "")).is_empty() and str(catalogue.layout.space_of(id)) != str(portal.get("space", ""))

static func leaf_replaces_hatch(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	LapSpy_room_exits.lap("room_exits:438")
	return direction == "up" and WayRecords.stood(catalogue, id, direction)

static func build_vertical_door(view: MapRoomView, catalogue: MapCatalogue, entry: Dictionary, direction: String) -> void:
	LapSpy_room_exits.lap("room_exits:441")
	var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
	LapSpy_room_exits.lap("room_exits:442")
	if not "DOOR" in entry.get("flags", []) or WayShape.arrow_only(anchor): return
	LapSpy_room_exits.lap("room_exits:443")
	if leaf_replaces_hatch(catalogue, view.id, direction): return
	LapSpy_room_exits.lap("room_exits:444")
	if direction == "up" and catalogue != null and catalogue.layout.is_bridge(KnownWays.far_end(catalogue, view.id, "up", DiscoveryPolicy.of(catalogue))): return
	LapSpy_room_exits.lap("room_exits:445")
	if not anchor.has("border") and not anchor.has("ground_way") and not view.stair_frames.has(direction): return
	LapSpy_room_exits.lap("room_exits:446")
	var border: bool = anchor.has("border")
	LapSpy_room_exits.lap("room_exits:447")
	var place: Dictionary = {} if border else WayMouth.cover(WayMouth.stamped(view, direction, anchor), direction)
	LapSpy_room_exits.lap("room_exits:448")
	if not border and place.is_empty(): return
	LapSpy_room_exits.lap("room_exits:449")
	var hatch := Node3D.new()
	LapSpy_room_exits.lap("room_exits:450")
	hatch.name = HATCH + direction
	LapSpy_room_exits.lap("room_exits:451")
	view.add_child(hatch)
	LapSpy_room_exits.lap("room_exits:452")
	InsideOnly.face_exit(hatch, catalogue, view.id, direction)
	LapSpy_room_exits.lap("room_exits:453")
	if border:
		LapSpy_room_exits.lap("room_exits:454")
		var text: String = KnownExits.label(catalogue, view.id, direction) if direction == "up" else ""
		LapSpy_room_exits.lap("room_exits:455")
		if not text.is_empty():
			LapSpy_room_exits.lap("room_exits:456")
			var top: Vector3 = WayShape.in_room(direction, anchor, WayShape.mouth(anchor)) \
				+ Vector3.UP * (maxf(float(anchor.get("rise", 0.0)), 0.0) + 0.9)
			LapSpy_room_exits.lap("room_exits:458")
			marker_label(text, top, Color("aad6d5") if KnownWays.secret_of(catalogue, view.id, direction) else Color("d0c9ae"), hatch)
		LapSpy_room_exits.lap("room_exits:459")
		return
	LapSpy_room_exits.lap("room_exits:460")
	if anchor.has("ground_way"):
		LapSpy_room_exits.lap("room_exits:461")
		hatch.transform = RoomGroundFrame.ground_node(view).transform * Transform3D(WayShape.turned(direction, anchor), WayShape.point(anchor))
	else:
		LapSpy_room_exits.lap("room_exits:463")
		var well: Node3D = view.stair_frames[direction].get_parent() as Node3D
		LapSpy_room_exits.lap("room_exits:464")
		hatch.transform = RoomGroundFrame.ground_node(view).transform * well.transform
	LapSpy_room_exits.lap("room_exits:465")
	var head: MeshInstance3D = null if anchor.has("ground_way") else WayModel.head_of(view, direction)
	LapSpy_room_exits.lap("room_exits:466")
	if head != null:
		LapSpy_room_exits.lap("room_exits:467")
		var mouth: Dictionary = WayModel.mouth(view, head)
		LapSpy_room_exits.lap("room_exits:468")
		hatch.transform = mouth["frame"]
		LapSpy_room_exits.lap("room_exits:469")
		place = {"center": Vector3.ZERO, "size": mouth["size"]}
	LapSpy_room_exits.lap("room_exits:470")
	var on_land: bool = WayModel.is_way(view, direction)
	LapSpy_room_exits.lap("room_exits:471")
	var secret: bool = KnownWays.secret_of(catalogue, view.id, direction)
	LapSpy_room_exits.lap("room_exits:472")
	var material: StandardMaterial3D = view.trim
	LapSpy_room_exits.lap("room_exits:473")
	var center: Vector3 = place["center"]
	LapSpy_room_exits.lap("room_exits:474")
	var opening: Vector2 = place["size"]
	LapSpy_room_exits.lap("room_exits:475")
	var seamless: bool = BakedEdges.seamless(catalogue, view.id, direction)
	LapSpy_room_exits.lap("room_exits:476")
	var door_lid: Dictionary = WayLid.lid_of(view, direction)
	LapSpy_room_exits.lap("room_exits:477")
	if str(door_lid.get("leaf", "")).is_empty():
		LapSpy_room_exits.lap("room_exits:478")
		WayLid.count(view, WayLid.UNBAKED)
	LapSpy_room_exits.lap("room_exits:479")
	var lidless: bool = str(door_lid.get("leaf", "")) == "none"
	LapSpy_room_exits.lap("room_exits:480")
	if not lidless and not hang_lid(view, hatch, door_lid, direction, center, opening) and (WayMouth.stand_in_lid(anchor) or not KnownExits.covered(catalogue, view.id, direction)):
		LapSpy_room_exits.lap("room_exits:481")
		for edge: float in ([] if seamless else [-1.0, 1.0]):
			LapSpy_room_exits.lap("room_exits:482")
			view.box(hatch, center + Vector3.RIGHT * edge * (opening.x / 2.0 + 0.07), Vector3(0.14, 0.16, opening.y), material)
		LapSpy_room_exits.lap("room_exits:483")
		var stony: Material = stone_lid(view, catalogue, door_lid, direction, seamless)
		LapSpy_room_exits.lap("room_exits:484")
		var leaf: MeshInstance3D = PlankLid.leaf(view, hatch, opening) if stony == null else view.box(hatch, Vector3.ZERO, lid_size("", opening), stony)
		LapSpy_room_exits.lap("room_exits:485")
		leaf.name = "DoorLeaf"
		LapSpy_room_exits.lap("room_exits:486")
		WayLid.hang_leaf(view, leaf, Transform3D.IDENTITY, Vector3.FORWARD, center + Vector3(opening.x / 2.0, 0.08, 0.0), Vector3.ONE,
			Transform3D(Basis(), Vector3(-opening.x / 2.0, 0.05, 0.0)), HATCH_SWING)
	LapSpy_room_exits.lap("room_exits:488")
	if on_land and head == null:
		LapSpy_room_exits.lap("room_exits:489")
		lay_lid(view, hatch)
	LapSpy_room_exits.lap("room_exits:490")
	if BakedEdges.delayed(catalogue, view.id, direction):
		LapSpy_room_exits.lap("room_exits:491")
		WayLid.slow_leaves([hatch])
	LapSpy_room_exits.lap("room_exits:492")
	var text: String = KnownExits.label(catalogue, view.id, direction)
	LapSpy_room_exits.lap("room_exits:493")
	if not text.is_empty():
		LapSpy_room_exits.lap("room_exits:494")
		door_name_label(text, center + Vector3.UP * 0.6, Color("aad6d5") if secret else Color("d0c9ae"), hatch,
			view.find_child(WAY_ARROW + direction, true, false) as SteadyLabel)

static func lay_lid(view: MapRoomView, hatch: Node3D) -> void:
	LapSpy_room_exits.lap("room_exits:498")
	var box := AABB()
	LapSpy_room_exits.lap("room_exits:499")
	var found: bool = false
	LapSpy_room_exits.lap("room_exits:500")
	for piece: Node in hatch.find_children("*", "MeshInstance3D", true, false):
		LapSpy_room_exits.lap("room_exits:501")
		var mesh: MeshInstance3D = piece as MeshInstance3D
		LapSpy_room_exits.lap("room_exits:502")
		if mesh.mesh == null:
			LapSpy_room_exits.lap("room_exits:503")
			continue
		LapSpy_room_exits.lap("room_exits:504")
		var to_hatch: Transform3D = mesh.transform
		LapSpy_room_exits.lap("room_exits:505")
		var up: Node = mesh.get_parent()
		LapSpy_room_exits.lap("room_exits:506")
		while up != hatch and up is Node3D:
			LapSpy_room_exits.lap("room_exits:507")
			to_hatch = (up as Node3D).transform * to_hatch
			LapSpy_room_exits.lap("room_exits:508")
			up = up.get_parent()
		LapSpy_room_exits.lap("room_exits:509")
		var piece_box: AABB = to_hatch * mesh.mesh.get_aabb()
		LapSpy_room_exits.lap("room_exits:510")
		box = piece_box if not found else box.merge(piece_box)
		LapSpy_room_exits.lap("room_exits:511")
		found = true
	LapSpy_room_exits.lap("room_exits:512")
	if not found:
		LapSpy_room_exits.lap("room_exits:513")
		return
	LapSpy_room_exits.lap("room_exits:514")
	Placement.lay_on_land(hatch, AABB(Vector3(box.position.x, 0.0, box.position.z), Vector3(box.size.x, 0.0, box.size.z)),
		func(at: Vector3) -> float: return DrawnGround.in_room(view, at * Vector3(1, 0, 1)))

static func stone_lid(view: MapRoomView, catalogue: MapCatalogue, lid: Dictionary, direction: String, seamless: bool) -> Material:
	LapSpy_room_exits.lap("room_exits:518")
	var found: bool = bool(lid.get("secret", false)) and catalogue != null and not DiscoveryPolicy.of(catalogue).way_unknown(catalogue, view.id, direction)
	LapSpy_room_exits.lap("room_exits:519")
	return view.stone[0] if lid_of_stone(lid, found, seamless) else null

static func lid_of_stone(lid: Dictionary, found: bool, seamless: bool) -> bool:
	LapSpy_room_exits.lap("room_exits:522")
	return seamless or str(WayLid.state_look(lid, found).get("material", "")) in STONE_LIDS

const STONE_LIDS: Array[String] = ["stone", "marble", "granite", "rock"]

const CARPET_SWING: float = PI - 0.12

const LID_MADE: Dictionary = {"growth": "growth", "boulder": "rock", "coffin": "furniture", "altar": "furniture", "carpet": "cloth"}

static func lid_size(lid_leaf: String, opening: Vector2) -> Vector3:
	LapSpy_room_exits.lap("room_exits:531")
	match str(LID_MADE.get(lid_leaf, "")):
		"growth":
			LapSpy_room_exits.lap("room_exits:533")
			return Vector3(opening.x + 0.3, 0.55, opening.y + 0.3)
		"rock":
			LapSpy_room_exits.lap("room_exits:535")
			return Vector3(opening.x + 0.3, 0.7, opening.y + 0.3)
		"furniture":
			LapSpy_room_exits.lap("room_exits:537")
			return Vector3(opening.x + 0.2, 0.55 if lid_leaf == "coffin" else 0.8, opening.y + 0.2)
		"cloth":
			LapSpy_room_exits.lap("room_exits:539")
			return Vector3(opening.x + 0.5, 0.03, opening.y + 0.5)
	LapSpy_room_exits.lap("room_exits:540")
	return Vector3(opening.x, 0.1, opening.y)

static func hang_lid(view: MapRoomView, hatch: Node3D, lid: Dictionary, direction: String, center: Vector3, opening: Vector2) -> bool:
	LapSpy_room_exits.lap("room_exits:543")
	var lid_leaf: String = str(lid.get("leaf", ""))
	LapSpy_room_exits.lap("room_exits:544")
	var made: String = str(LID_MADE.get(lid_leaf, ""))
	LapSpy_room_exits.lap("room_exits:545")
	var mesh: Mesh = null
	LapSpy_room_exits.lap("room_exits:546")
	var turn := Basis()
	LapSpy_room_exits.lap("room_exits:547")
	var size: Vector3 = lid_size(lid_leaf, opening)
	LapSpy_room_exits.lap("room_exits:548")
	var material: Material = null
	LapSpy_room_exits.lap("room_exits:549")
	var swing: float = HATCH_SWING
	LapSpy_room_exits.lap("room_exits:550")
	var rng := RandomNumberGenerator.new()
	LapSpy_room_exits.lap("room_exits:551")
	rng.seed = (view.id + ":" + direction + ":lid").hash()
	LapSpy_room_exits.lap("room_exits:552")
	if made in ["growth", "rock"]:
		LapSpy_room_exits.lap("room_exits:553")
		if not NatureKit.available():
			LapSpy_room_exits.lap("room_exits:554")
			return false
		LapSpy_room_exits.lap("room_exits:555")
		var pool: Array[String] = NatureKit.HEDGE_PLANTS if made == "growth" else NatureKit.BANK_ROCKS
		LapSpy_room_exits.lap("room_exits:556")
		mesh = NatureMeshes.mesh(pool[rng.randi() % pool.size()])
		LapSpy_room_exits.lap("room_exits:557")
		if mesh != null:
			LapSpy_room_exits.lap("room_exits:558")
			material = view.shaded_material(mesh, rng.randi() % view.SHADES.size())
	elif made == "furniture":
		LapSpy_room_exits.lap("room_exits:560")
		var piece: String = "coffin" if lid_leaf == "coffin" else "altar_stone"
		LapSpy_room_exits.lap("room_exits:561")
		if not NatureKit.available():
			LapSpy_room_exits.lap("room_exits:562")
			return false
		LapSpy_room_exits.lap("room_exits:563")
		mesh = NatureMeshes.mesh(piece)
		LapSpy_room_exits.lap("room_exits:564")
		turn = Basis(Vector3.UP, PI / 2.0) if piece == "coffin" else Basis()
	elif made == "cloth":
		LapSpy_room_exits.lap("room_exits:566")
		var shape := ShapeLibrary.make_box(Vector3(1.0, 1.0, 1.0))
		LapSpy_room_exits.lap("room_exits:567")
		mesh = shape
		LapSpy_room_exits.lap("room_exits:568")
		material = WayObject.hanging_dress(str(lid.get("cloth", "folded")), view.id + ":" + direction)
		LapSpy_room_exits.lap("room_exits:569")
		if direction == "down":
			LapSpy_room_exits.lap("room_exits:570")
			swing = CARPET_SWING
	LapSpy_room_exits.lap("room_exits:571")
	if mesh == null:
		LapSpy_room_exits.lap("room_exits:572")
		return false
	LapSpy_room_exits.lap("room_exits:573")
	var leaf := MeshInstance3D.new()
	LapSpy_room_exits.lap("room_exits:574")
	leaf.name = "DoorLeaf"
	LapSpy_room_exits.lap("room_exits:575")
	leaf.mesh = mesh
	LapSpy_room_exits.lap("room_exits:576")
	if material != null:
		LapSpy_room_exits.lap("room_exits:577")
		leaf.material_override = material
	else:
		LapSpy_room_exits.lap("room_exits:579")
		for surface: int in range(mesh.get_surface_count()):
			LapSpy_room_exits.lap("room_exits:580")
			leaf.set_surface_override_material(surface, view.kit_surface_material(mesh, surface))
	LapSpy_room_exits.lap("room_exits:581")
	leaf.set_meta("made", made)
	LapSpy_room_exits.lap("room_exits:582")
	hatch.add_child(leaf)
	LapSpy_room_exits.lap("room_exits:583")
	var foot: float = 0.0 if direction == "down" else 0.1 - size.y
	LapSpy_room_exits.lap("room_exits:584")
	var rest := Transform3D(Basis(), center + Vector3.UP * foot) * WayLid.fitted(mesh.get_aabb(), turn, size)
	LapSpy_room_exits.lap("room_exits:585")
	var hinge: Vector3 = center + Vector3(size.x * 0.5, 0.0 if direction == "down" else 0.1, 0.0)
	LapSpy_room_exits.lap("room_exits:586")
	WayLid.hang_leaf(view, leaf, Transform3D.IDENTITY, Vector3.FORWARD, hinge, Vector3.ONE, Transform3D(Basis(), -hinge) * rest, swing)
	LapSpy_room_exits.lap("room_exits:587")
	return true

static func in_stairwell(view: MapRoomView, point: Vector3, radius: float) -> bool:
	LapSpy_room_exits.lap("room_exits:590")
	return KeptClear.in_wells(stairwells(view), point, radius)

static func stairwells(view: MapRoomView) -> Array[Rect2]:
	LapSpy_room_exits.lap("room_exits:593")
	return KeptClear.wells(view.vertical_exits, view.anchors, view.kept_clear)

static func keep_clear_of_spaces(view: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_room_exits.lap("room_exits:596")
	view.kept_clear = KeptClear.of(catalogue, view.id, view.miniature, view.vertical_exits, view.anchors)

static func stair_hole(view: MapRoomView) -> Rect2:
	LapSpy_room_exits.lap("room_exits:599")
	var anchor: Dictionary = view.anchors.get("exit:down", {})
	LapSpy_room_exits.lap("room_exits:600")
	if not WayShape.has_down_opening(anchor):
		LapSpy_room_exits.lap("room_exits:601")
		return Rect2()
	LapSpy_room_exits.lap("room_exits:602")
	if WayModel.is_way(view, "down"):
		LapSpy_room_exits.lap("room_exits:603")
		return Rect2()
	LapSpy_room_exits.lap("room_exits:604")
	return RoomSpots.hole_rect(anchor)

static func set_exit_labels_visible(view: MapRoomView, value: bool) -> void:
	LapSpy_room_exits.lap("room_exits:607")
	for label: Label3D in view.exit_labels:
		LapSpy_room_exits.lap("room_exits:608")
		label.visible = value and (not label.has_meta(SHOWN_WHEN) or bool((label.get_meta(SHOWN_WHEN) as Callable).call()))
		LapSpy_room_exits.lap("room_exits:609")
		InsideOnly.look_again(label)

const EXIT_MARKS: StringName = &"exit_marks"

static func set_exit_marks_visible(view: MapRoomView, value: bool) -> void:
	LapSpy_room_exits.lap("room_exits:614")
	for marks: Node3D in view.get_meta(EXIT_MARKS, []) as Array:
		LapSpy_room_exits.lap("room_exits:615")
		marks.visible = value
		LapSpy_room_exits.lap("room_exits:616")
		InsideOnly.look_again(marks)

static func exit_marks_visible(view: MapRoomView) -> bool:
	LapSpy_room_exits.lap("room_exits:619")
	for marks: Node3D in view.get_meta(EXIT_MARKS, []) as Array:
		LapSpy_room_exits.lap("room_exits:620")
		if marks.visible:
			LapSpy_room_exits.lap("room_exits:621")
			return true
	LapSpy_room_exits.lap("room_exits:622")
	return false
