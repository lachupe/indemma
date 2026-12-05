class_name RoomExits
extends RefCounted
## The ways out of a built room that are not doors in a wall, moved out of MapRoomView (the architecture plan's
## phase 3, map_room_view split 2): the scramble up a side, the guide and the exit markers with their labels, the
## door and the lid of a way up or down, and the stairwell and the space kept clear for it. Each function takes the
## room it builds in as `view`; MapRoomView keeps the state (`exit_labels`, `kept_clear`) and set_ceiling().

## How far a hatch's leaf lifts, from lying shut over the way down: past upright, so that it
## leans back on its hinge as a trapdoor does.
const WAY_ARROW: String = "WayArrow_"        # the name of a way's arrow node, its direction after it (MapRoomView)
const HATCH_SWING: float = PI / 2.0 + 0.18

## A way across a side that MUME wants climbed (MapPresentation.climb_side()) is a scramble, not a way walked
## (docs/current/props-and-figures.md, "Doors and climbs read from names and flags"): bare rock across the side where the way crosses it -- low slabs
## of scree the way goes over and a boulder or two standing out of the ground either side -- or, in a wood or brush,
## roots: fallen logs low across the way and old stumps either side. Never a gap in a wall: of the 1,069 climbs
## across a side of adra.xml, 1,067 were open ground with nothing on the side at all, the other two a cave's mouth.
## In the side's wall group, so that it fades with it and one copy shows (MapWindow.update_owners()), seeded by the
## edge so that both rooms build the same; `lift` is the side's (build_side()). Nothing without the nature pack.
static func build_scramble(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, lift: float) -> void:
	if not NatureKit.available():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(side) + ":climb").hash()
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var wooded: bool = view.terrain in ["FOREST", "BRUSH"]
	# [piece, along, across, height, lying along the side]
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
			# Past STEEP_BANK the slope is the scramble: the outer stones or logs are left out and the inner ones kept
			# smaller, as a bank on such a slope keeps a third of its stones (build_natural_boundary(), FIX.20).
			if absf(float(spec[1])) > 2.4:
				continue
			height *= 0.7
		var node := MeshInstance3D.new()
		node.mesh = mesh
		var size: float = height / maxf(NatureKit.height_of(piece), 0.01)
		node.scale = Vector3.ONE * size
		# A log lies along the side, across the way: its long axis turned onto the side's X (CaveKit.facing()).
		var long_x: bool = mesh.get_aabb().size.x >= mesh.get_aabb().size.z
		var yaw: float = CaveKit.facing(normal) + (0.0 if long_x else PI * 0.5) + jitter if bool(spec[4]) else turn
		node.rotation = Vector3(0.0, yaw, 0.0)
		node.position = at
		var reach: float = NatureKit.width_of(piece) * size * 0.5
		var standing: bool = piece == "stump"
		if slope.length() > RoomBands.SLOPED_BANK:
			# Leaning with the ground, its base nowhere off it (FIX.20): a stump, which stands, by up to MAX_HEDGE_LEAN;
			# a stone, or a log lying on the ground, by MAX_BANK_LEAN (held to MAX_HEDGE_LEAN a log across a steep
			# side was buried whole).
			# Bedded in by a fifth of its height; a slab or a log lying across the way, a few hundredths: bedded deeper, on
			# the lowest ground round it, it was buried whole.
			Placement.settle(node, RoomGroundFrame.lie_on_slope(view, node, slope, reach, tangent, normal, RoomBands.MAX_HEDGE_LEAN if standing else RoomBands.MAX_BANK_LEAN),
				-lift - height * (0.05 if low else 0.2), view, surface)
		else:
			Placement.settle(node, RoomGroundFrame.lowest_ground(view, node.position, reach, tangent, normal), -lift - height * (0.05 if low else 0.2), view, surface)
		var material: ShaderMaterial = view.kit_material(mesh) if wooded else view.shaded_material(mesh, shade)
		node.material_override = material
		node.set_meta("opaque_material", material)
		node.set_meta("scramble", piece)
		surface.add_child(node)

## The grid guide's dashes along each side, by side, and the one material they are drawn in.
## They are the same in every room, so they are made once and shared: building them again, four
## meshes and four materials in every room with the grid on or off, cost 0.3-0.8 ms a room.
static var _guide_meshes: Dictionary[int, Mesh] = {}
static var _guide_material: StandardMaterial3D
## The guides' alpha with the grid full, and soft (FEAT.385: a hint, not a net).
const GUIDE_ALPHA: float = 0.27
const GUIDE_ALPHA_SOFT: float = 0.13

## The guides' one material, made on first asking: its own copy, since set_guides_soft() changes its alpha, which a shared
## library material must never see.
static func guide_material() -> StandardMaterial3D:
	if _guide_material == null:
		_guide_material = MaterialLibrary.standard(Color(0.78, 0.79, 0.7, GUIDE_ALPHA), Chamber.PLAIN_ROUGHNESS,
			MaterialLibrary.UNSHADED | MaterialLibrary.ALPHA | MaterialLibrary.CULL_OFF).duplicate()
	return _guide_material

## The grid's soft mode on the guides (MapWindow.set_grid_mode()): fainter, the same dashes; the state is the material's.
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

## A few words over a way out or a door, the same size on the screen from any distance (SteadyLabel):
## drawn in world units they filled the first-person view a step from a climb.
static func marker_label(view: MapRoomView, text: String, point: Vector3, color: Color, parent: Node3D) -> Label3D:
	var label := SteadyLabel.make(text, point, color, 15.0)
	DrawReach.camera_end(label, 65.0)
	parent.add_child(label)
	return label

## FIX.833 (Fable's calls A, D): the marker of a way the wall stands over (the bake's `over_wall`): the room it leads to by name after an arrow
## that says "leads to", over the window, as every exit's words (marker_label()), kept with the view's exit labels. The one drawer of an exit's
## marker; WayObject decides a way is one and calls it.
## FIX.902 (the user, 2026-12-04: "open side, arrow and random exit fog for randoms"): the fog at a RANDOM exit is not drawn
## here: MazeMist (src/runtime/world/maze_mist.gd) is its one drawer, along every side whose exit is RANDOM, wherever it leads.
const WAY_MARKER_COLOR: Color = Color("d0c9ae")

static func way_marker(view: MapRoomView, catalogue: MapCatalogue, far: String, point: Vector3, parent: Node3D) -> Label3D:
	var named: String = str((catalogue.rooms[far] as Dictionary).get("name", far)) if catalogue != null and catalogue.rooms.has(far) else far
	var label: Label3D = marker_label(view, "\u2192 " + (named if not named.is_empty() else "?"), point, WAY_MARKER_COLOR, parent)
	if view != null:
		view.exit_labels.append(label)
	return label

## Where each way out of a room stands its marker, {direction: point in the view}, kept for every side and way built
## whether it has a marker or not (meta of the view): where third person shows the letter that walks it (ThirdPersonKeys).
const EXIT_POINTS: StringName = &"exit_points"

## What an exit that is out of the ordinary gets at its side of the room, or over its way up or down:
## a small label in the room the character stands in, and a mark on the floor, which stays readable
## from further off than the text. Two things are shown. What waits beyond (MapPresentation's
## exit_warning()): death, a way with no way back, a way in with no way out, or a way MUME has that
## nobody has mapped, which is named only, with no mark on the floor. And how the way is gone
## (exit_manner()): a climb, a fall or a way that hurts, which MMapper marks by colouring the side's
## wall -- a fall the hachures of a cliff's edge on a map, their ticks towards the drop. A way up or down
## that is climbed already stands as a ladder, a rope, a tree or a climb over rock (RoomWays), so it is
## named only where it falls or hurts.
##
## Warning signs (FEAT.11, exit_signs(), stand_signs(), sign_kinds(); SignKit.warning_sign()) stand beside a climb
## across a side, a fall, a way that hurts or one no one flees by, and at the way into a room no horse is ridden in, the
## sun's reach for a troll or, by option, a room no portal reaches: one diamond on a short post, one symbol each. A way
## with no way back has no sign.
##
## A one-way has no words: one small mark (OneWayMark, the user's Q2 of FEAT.159), the same for every kind of one-way.
## The way out is a cyan "-|->" on the floor pointing out through the exit, or standing over a way up or down; the side
## the way comes in by, in the room beyond, a small red cross "x" (the user's look of 2026-10-29).
##
## A way to death has no bar: a warning post stands beside it (death_post(), stand_death_post()), at the side's edge
## or beside the mouth of a way up or down, under the marker itself, so it shows as far as its room is drawn. Its
## words are as they were.
##
## A climb or a fall across a side says which way it goes, up or down (MapPresentation.climb_way(), from
## the heights the two rooms stand at): ▲ or ▼ after its word, and on the floor the ticks of the edge
## point down the slope, towards the room for a way up and away from it for a way
## down. The label carries no compass arrow: it is turned to face the camera, so an arrow on it pointed
## at the screen's side rather than the way's, which in first person said nothing.
##
## The road signs and the marks on the floor are built hidden, under the marker's "Marks": the window shows them in
## the room the character stands in and the rooms round it (MapWindow.sync_exit_marks(), set_exit_marks_visible()). Shown in
## every room built they were stray chevrons and bars all over the land in a zone seen from above.
static func build_exit_marker(view: MapRoomView, catalogue: MapCatalogue, direction: String, point: Vector3) -> void:
	var points: Dictionary = view.get_meta(EXIT_POINTS, {})
	points[direction] = point
	view.set_meta(EXIT_POINTS, points)
	var warning: String = MapPresentation.exit_warning(catalogue, view.id, direction)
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
	# The words of the way's manner, but those a warning sign stands for: the sign says it (the user, 2026-10-29: "lets try to
	# drop floor labels" beside the warning signs).
	var said: PackedStringArray = unsigned_manner(manner, signs)
	if not said.is_empty():
		words.append(" · ".join(said).to_upper() + {"up": " ▲", "down": " ▼"}.get(way, ""))
	if warning == "NOT MAPPED":
		words.append(warning)
	var text: String = " · ".join(words)
	# A way up or down keeps its arrow: up and down read the same from any side. A way that has only its no-ride sign
	# has no words: the sign says it.
	if side < 0 and way.is_empty() and not text.is_empty():
		text += " " + ("↑" if direction == "up" else "↓")
	if not text.is_empty():
		view.exit_labels.append(marker_label(view, text, point + Vector3.UP * 0.55, color, marker))
	# The post of a way to death stands under the marker itself, not among the marks: it shows as far as its room is
	# drawn, a warning seen in time (FEAT.11, decision 2).
	var deathly: bool = warning == "DEATH"
	if deathly:
		stand_death_post(view, marker, direction, point)
	# The marks shown only near the body (its room and the rooms round it): the warning signs, the one-way's mark (-|->
	# out, a red x on the side it comes in by), and the edge of a rise or a drop. A way nobody has mapped is named only,
	# in the room the character stands in: nothing on the floor.
	var arrow: String = {"ONE WAY": OneWayMark.LEAVE, "NO RETURN": OneWayMark.BLOCKED}.get(warning, "")
	# A one-way up or down is the way's own arrow in the one-way's colour, no second mark beside it (the user, 2026-11-23: "Use the
	# same arrow up down, but in one-way color for the one way exits").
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
		# Flat on the floor on the way's line, its tip out through the side; further in where an edge is drawn there.
		var at: Vector3 = point - normal * (1.3 if edged else 0.0)
		at.y = GroundHeight.in_room(view, Vector3(at.x, 0.0, at.z)) + 0.06
		OneWayMark.stand(marks, arrow, at, normal)
	if not edged:
		return
	# The edge of a rise or a drop as a map draws it: a line across the way with short ticks off it down the slope --
	# away from the room over a drop, towards it under a rise; a way that only hurts is the line alone. A fall with no
	# height to read goes down. (The ladder that lay on the floor of a climb is a road sign now: stand_signs().)
	var ink := MaterialLibrary.standard(mark_color(manner), Chamber.PLAIN_ROUGHNESS, MaterialLibrary.UNSHADED)
	var edge_at: Vector3 = center - normal * 0.2 + normal * (0.75 if manner.begins_with("climb") else 0.0)
	edge_at.y = GroundHeight.in_room(view, Vector3(edge_at.x, 0.0, edge_at.z)) + 0.045
	var downhill: float = -1.0 if way == "up" else 1.0
	mark_piece(marks, shapes.box(Vector3(1.9, 0.035, 0.09)), edge_at, ink, turn)
	if "fall" in manner or not way.is_empty():
		for tick: float in [-0.75, -0.25, 0.25, 0.75]:
			mark_piece(marks, shapes.box(Vector3(0.07, 0.035, 0.5)), edge_at + along * tick + normal * 0.28 * downhill, ink, turn)

## The parts of an exit's manner ("climb, may fall", "hurts" ...) its label still says: a fall or a hurt whose warning sign
## stands in `signs` is said by the sign alone (FEAT.11, the user 2026-10-29: the fall and damage labels beside the new
## warning signs dropped); a climb keeps its word.
static func unsigned_manner(manner: String, signs: PackedStringArray) -> PackedStringArray:
	var said: PackedStringArray = []
	if manner.is_empty():
		return said
	for part: String in manner.split(", "):
		var sign: String = {"fall": SIGN_FALL, "may fall": SIGN_FALL, "hurts": SIGN_DAMAGE}.get(part, "")
		if sign.is_empty() or not signs.has(sign):
			said.append(part)
	return said

## The road signs at the way `direction` out of room `id` (FEAT.11), in the order they stand from the way's line
## (sign_kinds()), none at a way to death, whose post says more. With Discovery mode on, only once the way is learned
## or while "Exit signs before learning" is on (MapPresentation.exit_signs_known()).
static func exit_signs(catalogue: MapCatalogue, id: String, direction: String, warning: String, manner: String) -> PackedStringArray:
	if warning == "DEATH" or not MapPresentation.exit_signs_known(catalogue, id, direction):
		return PackedStringArray()
	return sign_kinds(catalogue, id, direction, manner)

## The warning signs a way has by the whole map, Discovery aside -- they stand only where exit_signs() lets them, once
## the way was walked and the room beyond entered, or by the player's choice before. Of the way itself, from MMapper's
## exit flags: "climb" where MUME wants it climbed across a side (a climb up or down stands as a ladder, a rope or a
## climb over rock already, RoomWays), "fall" (FALL), "damage" (DAMAGE), "no_flee" (NO_FLEE). Of the room it leads
## into, at the way in from a room without it: "no_ride" from a room a horse can be ridden in to one it cannot
## (MapPresentation.rides_into_noride()), "sundeath" into the sun's reach from out of it while the character is a troll
## (DiscoveryPolicy.troll), "no_portal" into a room no portal reaches while the player shows those
## (DiscoveryPolicy.portal_signs). None into a deathtrap, whose post says more; none for a way with no way back, at
## random, guarded or with a current.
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

## Whether the way `direction` out of room `id` has any road sign to stand, Discovery's learning aside: for the
## step that uses it, which builds its room again only where a sign may come of it.
static func has_signs(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return not sign_kinds(catalogue, id, direction).is_empty()

## The warning post of a way to death (the user, 2026-10-07, of a deathtrap drawn as a red plane: "Make it a little bar
## next to the exit? Or may be make it a 'post sign' at the exit border in each room? Something more lore valid"): how
## high its stake stands, how far to the side of the way's line it is driven in -- to the right of one who leaves, every
## time --, how far in from the room's edge, and how far from the mouth of a way up or down, to the room's east.
const POST_HEIGHT: float = 1.4
const POST_ASIDE: float = 1.0
const POST_INSET: float = 0.6
const POST_FROM_MOUTH: float = 1.3
## The post's name under its marker's "Marks".
const POST_NAME: String = "DeathPost"

## Stands the post of the way to death `direction` under `marks`: `point` is the marker's place, on the way's line
## (1.5 in from the side) or over the mouth of a way up or down. On the ground there, its skull facing the room.
static func stand_death_post(view: MapRoomView, marks: Node3D, direction: String, point: Vector3) -> Node3D:
	var side: int = Grid.SIDES.find(direction)
	var half: float = Grid.SIZE * 0.5
	var at := Vector3(point.x, 0.0, point.z)
	var inward := Vector3.BACK
	if side >= 0:
		var normal: Vector3 = view.normals[side]
		var along := Vector3(-normal.z, 0, normal.x)
		# Kept inside the room where the way leaves by a corner: the other side of it there.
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
	post.position = at + Vector3.UP * GroundHeight.in_room(view, at)
	# Its front, the skull's face, is its +Z (RoomObjectView): turned to the room, or to the mouth of a way up or down.
	post.rotation.y = atan2(inward.x, inward.z)
	marks.add_child(post)
	return post

## How far the land under a post may lie below the floor the figure stands on before the post moves in towards the room's middle.
const POST_DROP: float = 1.0

## `at` where a post stands on the room's floor (FIX.623): a room on the rim of a drop (6573 Canyon Trail on the canyon's edge) has the
## drop's floor under its side's edge, 12 below where one walks; the post goes in towards the middle until the land there is the floor.
static func on_floor(view: MapRoomView, at: Vector3) -> Vector3:
	var build: RoomBuild = view.room_build
	if build == null or build.catalogue == null or build.catalogue.layout == null or not build.catalogue.rooms.has(view.id):
		return at
	var layout: MapLayout = build.catalogue.layout
	var stand: float = layout.ground.stand_height(view.id) - RectIndex.room_transform(layout, view.id, layout.frame_of(view.id)).origin.y
	var spot: Vector3 = at
	for step: int in range(8):
		if GroundHeight.in_room(view, spot) >= stand - POST_DROP:
			return spot
		spot = spot.lerp(Vector3(0.0, spot.y, 0.0), 0.3)
	return spot

## The warning post itself, standing at its origin with its front at +Z: the warnings' diamond (SignKit) with a skull
## painted on it, on a taller, thicker, nearly black post (the user, 2026-10-29: one warning shape for all, the death
## trap's on "a stronger, darker post"; before, a Meshy skull on a stake). `seed` leans it a little its own way.
static func death_post(seed: int = 0) -> Node3D:
	return SignKit.warning_sign(SignKit.DEATH, seed)

## The warning signs of FEAT.11 (the user, 2026-10-17: "Medieval signs? Like road signs"; 2026-10-29: the warnings
## "special and instantly recognisable", unlike the trade boards and signposts): one shape for all, SignKit's
## (SignKit.warning_sign()): a short sturdy post with a diamond board, one big symbol. At its exit: a climb across a
## side, a fall, a way that hurts, a way no one flees by. At the way into the room it warns of: no riding there, the
## sun's death (shown only to a troll), no portal (a display option, off). A deathtrap's is its post (death_post()).
const SIGN_CLIMB: String = SignKit.CLIMB
const SIGN_NO_RIDE: String = SignKit.NO_RIDE
const SIGN_FALL: String = SignKit.FALL
const SIGN_DAMAGE: String = SignKit.DAMAGE
const SIGN_NO_FLEE: String = SignKit.NO_FLEE
const SIGN_SUNDEATH: String = SignKit.SUNDEATH
const SIGN_NO_PORTAL: String = SignKit.NO_PORTAL
## A sign's node under its marker's "Marks" is SIGN_PREFIX and its kind.
const SIGN_PREFIX: String = "Sign_"
## How far in from the side's edge a sign's post is driven in (the one-way's board reaches out from it towards the
## exit and ends inside the room); how far to the left of the way's line (of one who leaves) the first sign stands, the
## death post standing to the right; and how far apart the signs of one way stand when it has several.
const SIGN_INSET: float = 1.0
const SIGN_ASIDE: float = 1.0
const SIGN_SPACING: float = 0.8

## Stands the road signs `signs` of the way `direction` under `marks` (exit_signs()): beside the way, at the side's
## edge like the death post but to the left of one who leaves, the next ones further along; where the room's corner
## leaves no room, on the far side of the death post's place. Beside the mouth of a way up or down, to its west (the
## death post stands to its east). Each faces the room, a one-way's arrow pointing out through the exit, or at the
## mouth.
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
		road.position = at + Vector3.UP * GroundHeight.in_room(view, at)
		# Its front (+Z), the diamond's face, to the room.
		road.rotation.y = atan2(inward.x, inward.z)
		marks.add_child(road)

## One piece of a mark on the floor: a shared shape (ShapeLibrary) in a shared paint, turned about the vertical.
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

## The colours of the exit marks: deadly ways in the warning red, the rest muted, so that a climb or
## a fall reads as something to know rather than an alarm. A way with no way back is a violet, the one hue far
## from every other mark and from the ground (the user's choice of three looks, 2026-10-02): death, a fall, a
## climb and the ochre lines of the ways (the palette's map_exit_line) are all between red and yellow, the secret doors'
## labels a pale blue-green, grass green and water blue. The minimap's rust for a one-way stood between the red
## of death and the orange of a fall. A one-way's own mark has its colours (OneWayMark.COLOURS).
const MARK_COLORS: Dictionary = {
	"DEATH": Color("ea8070"), "NOT MAPPED": Color("9eaab0"),
	"climb": Color("c8b47e"), "fall": Color("d49068"), "hurts": Color("d49068"),
	"climb, may fall": Color("d49068"), "climb, hurts": Color("d49068"),
}

## The colour of a mark and of its label, by its warning or its manner.
static func mark_color(kind: String) -> Color:
	return MARK_COLORS.get(kind, MARK_COLORS["NOT MAPPED"])

## Whether room `id`'s way `direction` up or down is the door of an outside piece standing for the place it enters (the bake's portal
## `in_piece`, the edge bake's in_piece_of(); FEAT.224 package 3, "one place, one piece"), seen from outside that place: no hatch, stair head or
## shaft rim is drawn for it. A room of the place itself keeps its own way.
static func in_piece(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String) -> bool:
	if not direction in MapLayout.VERTICAL:
		return false
	# A model on the room's floor that is itself this way (a gem row's `is_way`: the orc guard tower, whose stair is the way up): only the arrow.
	if catalogue.layout.ground != null and catalogue.layout.ground.surface != null and catalogue.layout.ground.surface.floor_gem_is_way(id, direction):
		return true
	var portal: Dictionary = BakedEdges.portal_on(catalogue, id, direction)
	return not str(portal.get("in_piece", "")).is_empty() and str(catalogue.layout.space_of(id)) != str(portal.get("space", ""))

## Whether the lid of the secret way `direction` up or down out of `view`'s room is left undrawn: a secret the character has not found
## shows nothing, no lid and no rails (ADR 0039: invisible until found; MAPEDIT.1239, the user, 2026-11-26, at 11214: "secret exit down
## pegs", the hidden trapdoor of the sentry house 93651), in either mode, unless its room's words describe it openly (ADR 0145: the
## baked record's `described`, BakedEdges). A found one is drawn as before (lid_material(): its found look).
static func hidden_hatch(view: MapRoomView, entry: Dictionary, direction: String) -> bool:
	var catalogue: MapCatalogue = view.room_build.catalogue if view.room_build != null else null
	if catalogue == null or not BakedRooms.secret(catalogue, view.id, direction):
		return false
	if catalogue.discovery != null and catalogue.discovery.secret_found(view.id, direction):
		return false
	var owner: BakedEdges = BakedEdges.of(catalogue)
	return owner == null or not owner.described(view.id, direction)

## Whether the way down `direction` of `view`'s room is hidden and not found (hidden_hatch(), a way down only): it is drawn as its cover
## alone until found (MapRoomView.build_vertical_exit(), cover_until_found()).
static func hidden_down(view: MapRoomView, entry: Dictionary, direction: String) -> bool:
	return direction == "down" and "DOOR" in entry.get("flags", []) and hidden_hatch(view, entry, direction)

## `found_lid`: the lid's record once a hidden way down is found after its room was built (cover_until_found(): the view no longer holds
## its build), drawn found.
static func build_vertical_door(view: MapRoomView, entry: Dictionary, direction: String, found_lid: Dictionary = {}) -> void:
	# The door lies on the way, at the end that draws it: an end that is only the way's arrow (WayShape.arrow_only(), the far room draws
	# the way and its lid) has no lid of its own (MAPEDIT.1147: a hatch box stood on the Last Bridge's deck, 5549 down to 5774).
	if not "DOOR" in entry.get("flags", []) or WayShape.arrow_only(view.anchors.get("exit:" + direction, {})): return
	# Nor under a bridge's deck: a way up to a deck would lay its lid on the deck itself, the bridge's own (5774 Under the Last Bridge up to
	# 5549: a brown lid on the showcase bridge's stones). The way's arrow is all a deck shows of it.
	var catalogue: MapCatalogue = view.room_build.catalogue if view.room_build != null else null
	if direction == "up" and catalogue != null and catalogue.layout.is_bridge(BakedRooms.far_end(catalogue, view.id, "up")): return
	var hidden: bool = found_lid.is_empty() and hidden_hatch(view, entry, direction)
	# A hidden way up has nothing drawn until found; a hidden way down's cover lies over its opening (below).
	if hidden and direction != "down": return
	var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
	# The lid lies on the way where the way's record stands it, in the way's own frame (its well, MapRoomView.build_vertical_exit()):
	# over the top of a way up, just under the floor above, or in the floor round a way down (WayShape.hatch(), the one place). No
	# spot of its own: with no way built there is no lid (FIX.795 round 3; facts.json way.lid).
	if not anchor.has("border") and not anchor.has("ground_way") and not view.stair_frames.has(direction): return
	var hatch := Node3D.new()
	hatch.name = "Hatch_" + direction
	view.add_child(hatch)
	var place: Dictionary = WayShape.hatch(anchor, direction)
	# A way on a side, up the face to a raised room beside or down it (MapElevation), has no hatch to
	# lift: its door is the way itself, a path or a gap in the rock. Where a wall kit dresses the side,
	# the doorway the way builds hangs that door (WayOpenings.hang_way_door()), and its name is shown
	# with it, as a door on a side's is (build_doorway()).
	if anchor.has("border"):
		# Named once, at the way up, where the two ends of the climb nearly meet.
		var text: String = BakedRooms.label(view.room_build.catalogue, view.id, direction) if direction == "up" else ""
		if not text.is_empty():
			var top: Vector3 = WayShape.in_room(direction, anchor, WayShape.mouth(anchor)) \
				+ Vector3.UP * (maxf(float(anchor.get("rise", 0.0)), 0.0) + 0.9)
			marker_label(view, text, top, Color("aad6d5") if BakedRooms.secret(view.room_build.catalogue, view.id, direction) else Color("d0c9ae"), hatch)
		return
	if anchor.has("ground_way"):
		# A way over the ground (GroundWays): its door lies at this room's end of the way, the way's mouth here, turned along it; not
		# at a default place in a frame the way does not stand in.
		hatch.transform = RoomGroundFrame.ground_node(view).transform * Transform3D(Basis(Vector3.UP, RoomLayout.exit_turn(direction, anchor)), RoomLayout.point(anchor))
	else:
		# The way stands on the ground at the land's scale (MapRoomView.ground, R.3 P2): its lid with it, in the view's frame, set down
		# with the way where it was sunk into the ground (RoomWaysBuilder.sunk(), FIX.231).
		var well: Node3D = view.stair_frames[direction].get_parent() as Node3D
		hatch.transform = (RoomGroundFrame.ground_node(view).transform * well.transform) \
			.translated_local(Vector3.UP * float(view.get_meta(RoomWaysBuilder.WAY_SINK + direction, 0.0)))
	if WayModel.is_way(view, direction):
		# No way drawn for the lid to lie on (a model is the way: the catacomb): it lies on the land at its place, never at the way's
		# anchor height over a slope (13612's rock pile hung 1.1 over the land beside the catacomb, the user, 2026-11-05: "why is the
		# boulder floating?").
		var lid: Vector3 = place["center"]
		Placement.lay_point(hatch, Vector3(lid.x, 0.0, lid.z), func(at: Vector3) -> float: return GroundHeight.in_room(view, at * Vector3(1, 0, 1)))
	var secret: bool = BakedRooms.secret(view.room_build.catalogue, view.id, direction)
	var material: StandardMaterial3D = view.trim
	var center: Vector3 = place["center"]
	var opening: Vector2 = place["size"]
	if hidden:
		# FIX.795 step 5 (the user, 2026-12-02: "The cover of the secret should go away as soon as its discovered"): until found, a
		# hidden way down shows its cover over exactly its opening (WayShape.hatch(): the outline the throat is built on), in the lid's
		# own unfound look, with no rails, no hinge and no name; found, the cover goes at once and the way's lid is hung as any door's.
		cover_until_found(view, hatch, entry, direction, center, opening)
		return
	# A way closed by what its name says -- roots, a boulder, a coffin, a carpet -- has that for a lid and no rails.
	# One nobody can block, break or pick (MapPresentation.seamless_door()) is a slab of stone with no rails either.
	var seamless: bool = BakedRooms.seamless(view.room_build.catalogue, view.id, direction)
	var door_lid: Dictionary = WayLid.lid_of(view, direction) if found_lid.is_empty() else found_lid
	if str(door_lid.get("leaf", "")).is_empty():
		WayLid.count(view, WayLid.UNBAKED)
	if not hang_lid(view, hatch, door_lid, direction, center, opening):
		for edge: float in ([] if seamless else [-1.0, 1.0]):
			view.box(hatch, center + Vector3.RIGHT * edge * (opening.x / 2.0 + 0.07), Vector3(0.14, 0.16, opening.y), material)
		# The leaf lies shut across the two rails, hinged along the far one; open, it stands up and leans
		# back past upright.
		var leaf := view.box(hatch, Vector3.ZERO, Vector3(opening.x, 0.1, opening.y), lid_material(view, door_lid, direction, seamless, not found_lid.is_empty()))
		leaf.name = "DoorLeaf"
		WayLid.hang_leaf(view, leaf, Transform3D.IDENTITY, Vector3.FORWARD, center + Vector3(opening.x / 2.0, 0.08, 0.0), Vector3.ONE,
			Transform3D(Basis(), Vector3(-opening.x / 2.0, 0.05, 0.0)), HATCH_SWING)
	if BakedRooms.delayed(view.room_build.catalogue, view.id, direction):
		WayLid.slow_leaves([hatch])
	var text: String = BakedRooms.label(view.room_build.catalogue, view.id, direction)
	if not text.is_empty():
		marker_label(view, text, center + Vector3.UP * 0.6, Color("aad6d5") if secret else Color("d0c9ae"), hatch)

## The cover's node name (cover_until_found()).
const COVER_NODE: String = "WayCover"

## The cover of a hidden way down (build_vertical_door()) in `hatch`: one slab over the opening `opening` at `center`, in the lid's
## record's unfound look; it follows the character's finds (DiscoveryPolicy.secrets_changed) and, once this way is found, goes and
## the lid is built in its place, without the room built again.
static func cover_until_found(view: MapRoomView, hatch: Node3D, entry: Dictionary, direction: String, center: Vector3, opening: Vector2) -> void:
	var lid: Dictionary = WayLid.lid_of(view, direction)
	# At the floor, not where the way is sunk into the ground (the hatch's frame is set down with it, RoomWaysBuilder.sunk()): the hidden
	# stair of 12926 showed no cover, its cover under the top steps.
	var sink: float = float(view.get_meta(RoomWaysBuilder.WAY_SINK + direction, 0.0))
	var cover := view.box(hatch, center + Vector3.UP * (0.01 - sink), Vector3(opening.x, 0.04, opening.y),
		lid_material(view, lid, direction, BakedRooms.seamless(view.room_build.catalogue, view.id, direction)))
	cover.name = COVER_NODE
	var catalogue: MapCatalogue = view.room_build.catalogue if view.room_build != null else null
	if catalogue == null or catalogue.discovery == null:
		return
	var found_it: Callable = func(id: String, way: String) -> void:
		if id != view.id or way != direction or not is_instance_valid(hatch) or not is_instance_valid(view):
			return
		hatch.get_parent().remove_child(hatch)
		hatch.queue_free()
		# The way was built whole and not shown (hidden_down()): shown now, then its lid.
		if view.stair_frames.has(direction) and view.stair_frames[direction].get_parent() is Node3D:
			(view.stair_frames[direction].get_parent() as Node3D).visible = true
		build_vertical_door(view, entry, direction, lid if not lid.is_empty() else {"found": true})
	catalogue.discovery.secrets_changed.connect(found_it)
	hatch.tree_exiting.connect(func() -> void:
		if catalogue.discovery.secrets_changed.is_connected(found_it):
			catalogue.discovery.secrets_changed.disconnect(found_it))

## The plank lid's leaf in the material the bake recorded for it (FEAT.217: the bake decides the look, the game only the state): its
## `material`, or once its secret is found its `found_material` (WayLid.state_look()); stone where it is of stone or rock, or
## where no lever can lift it (seamless_door(): a slab), else planks. A hidden lid was a grey slab of stone whatever its record said,
## the game's own choice (FIX.430: 12926's "darkness", a timber trapdoor in a field).
static func lid_material(view: MapRoomView, lid: Dictionary, direction: String, seamless: bool, found_now: bool = false) -> Material:
	var catalogue: MapCatalogue = view.room_build.catalogue if view.room_build != null else null
	var found: bool = bool(lid.get("secret", false)) and (found_now or (catalogue != null and catalogue.discovery != null \
		and catalogue.discovery.secret_found(view.id, direction)))
	return view.stone[0] if lid_of_stone(lid, found, seamless) else view.make_material(Color("514334"))

## Whether the plank lid `lid` (its baked record) is drawn in stone (lid_material()): its record's material, found or not, says so.
static func lid_of_stone(lid: Dictionary, found: bool, seamless: bool) -> bool:
	return seamless or str(WayLid.state_look(lid, found).get("material", "")) in STONE_LIDS

## The materials of a lid drawn in the room's stone.
const STONE_LIDS: Array[String] = ["stone", "marble", "granite", "rock"]

## How far a carpet over a way down is turned back when the way opens: over onto the floor beyond its hinge.
const CARPET_SWING: float = PI - 0.12

## The lid of a way up or down the record names (`lid`, BakedEdges.lid_on(): hatch, trapdoor, carpet, growth, boulder, coffin, altar): a clump of the hedge's
## plants for growth and a boulder of the banks' rocks for rock (roots over a hole, a boulder over a shaft), a coffin
## or an altar for furniture, a carpet or a rug for cloth, each lying over the opening with no rails and hinged
## along its far edge as the plank lid is (hang_leaf()), so that DoorState lifts it the same way. False for any
## other name, or where the pieces are missing: the plank lid then. The 18 ways under a boulder, the 17 under roots
## and the 6 under a carpet of adra.xml were a plank trapdoor between two rails.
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
		# A coffin lies along the opening's length; the pack models it along Z.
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
	# Lying over a way down with the middle of its foot at the opening's middle, hinged along its far edge at the
	# floor; over a way up it hangs from where the plank lid's top is, just under the floor above, and is hinged
	# along its top: standing on the plank's place it reached into the lid of a building (buildings_smoke).
	var foot: float = 0.0 if direction == "down" else 0.1 - size.y
	var rest := Transform3D(Basis(), center + Vector3.UP * foot) * WayLid.fitted(mesh.get_aabb(), turn, size)
	var hinge: Vector3 = center + Vector3(size.x * 0.5, 0.0 if direction == "down" else 0.1, 0.0)
	WayLid.hang_leaf(view, leaf, Transform3D.IDENTITY, Vector3.FORWARD, hinge, Vector3.ONE, Transform3D(Basis(), -hinge) * rest, swing)
	return true

## How far before a way on a side the floor is kept clear (in_stairwell()): a stride and a half.
const WAY_APPROACH: float = 2.0

## Whether a footprint here would reach into a stairwell, wherever the room's layout puts it.
## Props and scatter both keep out: a way up or down has to be walkable.
static func in_stairwell(view: MapRoomView, point: Vector3, radius: float) -> bool:
	for direction: String in view.vertical_exits:
		var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
		if anchor.is_empty():
			continue
		var well: Rect2 = RoomLayout.stairwell_rect(direction, anchor)
		# A way on a side, to the raised or lower room beside: the floor before it too, WAY_APPROACH into the room,
		# where the body steps on or off it. A wrecked mine cart stood at the head of the stair down from Sloping
		# Tunnel (109553, the orc mine), before the opening the way goes through.
		if anchor.has("border"):
			var normal: Vector3 = RectIndex.side_normal(int(anchor["border"]))
			var inward: Vector2 = -Vector2(normal.x, normal.z) * WAY_APPROACH
			well = well.merge(Rect2(well.position + inward, well.size))
		if well.grow(radius).has_point(Vector2(point.x, point.z)):
			return true
	# And off the footprint of a space standing inside the room: its model or its little building.
	for rect: Rect2 in view.kept_clear:
		if rect.grow(radius).has_point(Vector2(point.x, point.z)):
			return true
	return false

## How far past a cut footprint (GroundEdges.cuts_land()) the rooms round it keep their props: about a tree's crown.
const CUT_MARGIN: float = 3.0

## Works out kept_clear from the layout: a footprint inside the room against any side; and the stand and the route of each way up or
## down (keep_clear_of_ways()).
static func keep_clear_of_spaces(view: MapRoomView, catalogue: MapCatalogue) -> void:
	view.kept_clear.clear()
	if view.miniature:
		keep_clear_of_buildings(view, catalogue)
		return
	keep_clear_of_ways(view)
	for side: int in range(4):
		var inner: Dictionary = SpaceNesting.inner_footprint(catalogue.layout, view.id, side)
		if inner.is_empty():
			continue
		var at: Vector2 = inner["at"]
		var size: Vector2 = inner["size"]
		view.kept_clear.append(Rect2(Vector2(at.x - size.x * 0.5, -at.y - size.y * 0.5), size))
	# A building the bake stood inside the room (BuildingFront: no seat beyond its side): the strip it cleared (FIX.539).
	view.kept_clear.append_array(inside_fronts(catalogue.layout, view.id))
	view.kept_clear.append_array(mouth_approaches(catalogue.layout, view.id))   # the floor before a cave's mouth (MAPEDIT.606)
	# A space's model drawn larger than its footprint (a hand's `model_scale`, LocalSpaceRoot.build_shell()) reaches past the cell
	# it stands in: what stands in this room keeps off it as well. The Decaying Tower by the camp on the Road to Fornost, twice its
	# footprint (MAPEDIT.28), stood among the border's rocks of Brushy Creekbed (117816) south of the camp (space_shell_smoke).
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(view.id)
	var placed: Transform3D = RectIndex.room_transform(layout, view.id, frame)
	var cell := Rect2(Vector2(-Grid.SIZE * 0.5, -Grid.SIZE * 0.5), Vector2(Grid.SIZE, Grid.SIZE))
	for space: StringName in grown_models(layout):
		# The footprint's placement is in the frame the space stands in (its parent's: the camp's miniature for the tower).
		var parent: StringName = StringName(str(layout.space(space).get("parent", "")))
		if parent.is_empty():
			parent = MapLayout.WORLD
		var reach: Rect2 = grown_model_rect(layout, space, placed.affine_inverse() * RectIndex.frame_in(layout, parent, frame))
		if reach.has_area() and reach.intersects(cell):
			view.kept_clear.append(reach)
	# A place whose model is its ground where the land is cut away under it (GroundEdges.cuts_land(), FIX.308) is kept clear by a
	# tree's crown more (CUT_MARGIN): the pines of Stony Hill and the Forested Valley stood on their own cells by Fornost's tile,
	# their crowns over its walls. What MapProps stands (PropSlots.in_stairwell()) and the borders keep off it so.
	if frame == MapLayout.WORLD:
		var home: Vector3i = layout.cell_of(view.id)
		for foot: Rect2 in GroundEdges.cut_feet_near(layout, home):
			var near := Rect2(Vector2((foot.position.x - home.x) * Grid.SIZE, -(foot.end.y - home.y) * Grid.SIZE), foot.size * Grid.SIZE)
			view.kept_clear.append(near.grow(CUT_MARGIN))

## The buildings the bake stood inside room `room` (mouth_seats.json `buildings` with `inside`: no seat beyond its side; BuildingFront stands
## the model there, its back `back` short of the side line, `depth` into the room, `width` across, `along` off the side's middle), as
## rectangles in the room's own frame (as kept_clear): the strip the bake cleared, kept clear of dressing, border rocks and props (FIX.539: a
## tree of 101718 stood through the hobbit's home). None off the world's land.
static func inside_fronts(layout: MapLayout, room: String) -> Array[Rect2]:
	var found: Array[Rect2] = []
	var seats: Variant = WorldPack.cached(BakeFolder.named(CaveMouth.SEATS))
	if not seats is Dictionary:
		return found
	for side: int in range(4):
		var front: Variant = ((seats as Dictionary).get("buildings", {}) as Dictionary).get("%s:%s" % [room, Grid.SIDES[side]])
		if front is Dictionary and bool((front as Dictionary).get("inside", false)) and (front as Dictionary).has("width") \
				and CaveMouth.front_no_ground(front as Dictionary).is_empty():     # a row with no ground stands no model (FIX.659)
			var row: Dictionary = front
			found.append_array(side_strip(layout, room, side, float(row.get("along", 0.0)), float(row.get("back", 0.0)), float(row["depth"]), float(row["width"])))
	return found

## How wide the floor before a cave's mouth kept clear is (the opening, 4.6, and a stride either side), and how far into the room it reaches
## past the mouth's front (mouth_approaches()).
const MOUTH_CLEAR: float = 7.0
const MOUTH_APPROACH: float = 4.0

## The floor before the cave mouths on room `room`'s sides (mouth_seats.json: a laid mouth's `seats` [out, along], its front `out` past the
## side; the small rock of one the bake laid no pocket for, `unlaid`, at the side's middle), as rectangles in the room's
## frame: MOUTH_CLEAR wide, from the side line to MOUTH_APPROACH inside the mouth's front. Nothing of the room's borders, dressing or props
## stands before an opening (MAPEDIT.606: a grey boulder of 116709's south side stood in front of its mouth's opening).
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

## A strip of room `room`'s floor at its side `side` (Grid.SIDES' order), in the room's own frame (as kept_clear; strip_in()). None off the
## world's land.
static func side_strip(layout: MapLayout, room: String, side: int, along: float, back: float, depth: float, width: float) -> Array[Rect2]:
	if not layout.rooms.has(room) or layout.frame_of(room) != MapLayout.WORLD:
		return []
	return [strip_in(RectIndex.room_transform(layout, room, MapLayout.WORLD), side, along, back, depth, width)]

## A strip of the floor of the room drawn at `placed` (RectIndex.room_transform()) at its side `side`, in the room's own frame (x east, z
## south about its middle): `width` across, centred `along` units off the side's middle (east along a north or south side, north along an
## east or west one), from `back` inside the side line to `back` + `depth` inside it, in world units. Pure.
static func strip_in(placed: Transform3D, side: int, along: float, back: float, depth: float, width: float) -> Rect2:
	var half := Vector2(placed.basis.x.length(), placed.basis.z.length()) * Grid.SIZE * 0.5
	var normal: Vector3 = RectIndex.side_normal(side)
	var tangent := Vector3(absf(normal.z), 0.0, -absf(normal.x))      # east along a north or south side, north along an east or west one
	var line: Vector3 = placed.origin + normal * (half.x if absf(normal.x) > 0.5 else half.y) + tangent * along
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for corner: Vector2 in [Vector2(-0.5, back), Vector2(0.5, back), Vector2(-0.5, back + depth), Vector2(0.5, back + depth)]:
		var at: Vector3 = placed.affine_inverse() * (line + tangent * corner.x * width - normal * corner.y)
		low = low.min(Vector2(at.x, at.z))
		high = high.max(Vector2(at.x, at.z))
	return Rect2(low, high - low)

## A room of a miniature keeps its dressing off the buildings of the miniature beside it (review 2026-10-18 E10: the big rocks of
## Hidden Islet, 4336, stood through the plank wall of Inside the Shanty, 4337, its neighbour in one cell): the rect of every realised
## room within half a cell that is a building (GroundHeight.building(): a built floor or a house model's), in this room's own frame.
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

## The floor of each way up or down of the room kept clear (review 2026-10-18 E17, 8739 Broad Ridge: the border's dry-stone wall stood
## at the way down, "likely thought to stand differently and cover the exit"): what stands on the room's borders (RoomBands'
## accents, by in_kept_clear()) and its hedges keep off it as off a level exit's gap. A way over the ground (GroundWays) keeps its route
## clear, the stretch of its profile in this room, end to end, its arrow alone included (RoomLayout.route_kept()); a way of the room's
## own its stairwell.
static func keep_clear_of_ways(view: MapRoomView) -> void:
	for direction: String in view.vertical_exits:
		var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
		if anchor.is_empty():
			continue
		if anchor.has("ground_route"):
			view.kept_clear.append_array(RoomLayout.route_kept(anchor))
			continue
		if not anchor.has("way") or WayShape.arrow_only(anchor):
			continue
		view.kept_clear.append(RoomLayout.stairwell_rect(direction, anchor))

## The spaces of a layout whose model is drawn larger than their footprint (`model_scale` over 1), kept on the layout (GROWN) while
## its spaces stay as many.
const GROWN: StringName = &"grown_models"

static func grown_models(layout: MapLayout) -> Array[StringName]:
	var ids: Array[StringName] = SpaceNesting.space_ids(layout)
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

## The ground a grown space's model covers (LocalSpaceRoot.build_shell(): the footprint `model_scale` times as wide and deep, its front
## on the footprint's front, -Z of the footprint's frame), as a rectangle (x, z) of the frame `into` takes the placement's frame to.
static func grown_model_rect(layout: MapLayout, space: StringName, into: Transform3D) -> Rect2:
	var record: Dictionary = layout.space(space)
	var size: Vector2 = LayoutPlacement.fit_units(record, Vector2.ONE * Grid.SIZE)
	var quarter: bool = posmod(roundi(LayoutPlacement.fit_facing(record) / 90.0), 2) == 1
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

## The opening a way down cuts in the floor, or nothing when the room has no way down, or its way
## down stands on a side, to a lower room beside it (MapElevation), and goes through no floor.
static func stair_hole(view: MapRoomView) -> Rect2:
	var anchor: Dictionary = view.anchors.get("exit:down", {})
	if anchor.is_empty() or anchor.has("ground_way") or WayShape.arrow_only(anchor):
		return Rect2()
	# A ruin standing as the way down (RoomWaysBuilder.way_head()) is walked into: no hole in the floor under it.
	if WayModel.is_way(view, "down"):
		return Rect2()
	return RoomLayout.hole_rect(anchor)

static func set_exit_labels_visible(view: MapRoomView, value: bool) -> void:
	# Only the current room explains its direction.
	# This prevents opposite-side warnings from drawing over each other.
	for label: Label3D in view.exit_labels: label.visible = value

## The view's meta key for the floor marks of its exit markers, each marker's "Marks" (build_exit_marker()).
const EXIT_MARKS: StringName = &"exit_marks"

## Shows or hides the marks on a room's floor at its exits: shown in the room the character stands in and the
## rooms round it (MapPresentation.mark_rooms()), hidden as built everywhere else.
static func set_exit_marks_visible(view: MapRoomView, value: bool) -> void:
	for marks: Node3D in view.get_meta(EXIT_MARKS, []) as Array:
		marks.visible = value

## Whether a room's floor marks are shown; false for a room with none.
static func exit_marks_visible(view: MapRoomView) -> bool:
	for marks: Node3D in view.get_meta(EXIT_MARKS, []) as Array:
		if marks.visible:
			return true
	return false
