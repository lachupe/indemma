class_name InlayDoor
extends RefCounted
## A hidden door in a smooth rock face with a picture inlaid in it in faint lines (a hand's `door_looks` "inlay";
## MAPEDIT.77 c, the user, 2026-10-24, of the West-gate of Moria east of 14967 Under a Grey Stone Cliff: "It's a hidden,
## just rock type of exit. And it shines and becomes "visible" only when someone says friend in sindarin or also only
## when moon shines on it. Lets just add a grayed out sort of "picture" on the wall for now"). No opening, no frame, no
## leaf: a slab of smooth grey stone across the side, and on its face toward the room thin pale lines barely seen in
## the rock. The lines are our own simple design (an arch on two pillars, a tree by each, a crown under seven stars, an
## eight-rayed star in the middle), drawn from the strokes below, not from Tolkien's drawing or any picture of it.
## Their `glow` (an instance uniform, 0..1, 0 by default) lights them; set_glow() is what a later trigger calls.
## A hand's `door_sizes` on the side (the edge's door "size", MapPresentation.stated_side(), 1 unsaid) scales the whole face: its
## flat, its feathered rim and top fall, the opening and the Doors, and the picture (the user, 2026-10-31, review round 2 of the
## mapedit batch: "The entrances are way too massive."; the West-gate of Moria keeps 1, MAPEDIT.148).

## The `door_looks` word that asks for it (OverlaySchema.DOOR_LOOKS).
const LOOK: String = OverlaySchema.DOOR_LOOK_INLAY
## The words that take this path; "rockdoor" is the face, recess and leaves with no picture (a cave's door in the mountain).
const LOOKS: Array[String] = OverlaySchema.INLAID_LOOKS
const LINE_SHADER: Shader = preload("res://src/runtime/world/shaders/inlay_lines.gdshader")
## The flat of the face the picture is on (MAPEDIT.148: "about as big" as the grey slab it replaced, 9 by 8.5), round the Doors.
const FLAT := Vector2(9.0, 8.5)
## How far the face's sides run on past the flat while falling back into the rock, and how much the edge wanders; how high its
## top runs on over the flat, falling back the same way, steeper: a long fall back read as a pale cushion over the cliff from above.
const FEATHER: float = 3.0
const WANDER: float = 1.1
const TOP_FALL: float = 2.0
## How far back into the rock the face's edge reaches at least and at most (where the land's cliff stands, face_reach()),
## and how far behind the side the land is read for it.
const DEPTH_LEAST: float = 3.0
const DEPTH_MOST: float = 14.0
## How high the face reaches at most, and how far back the land's top over it is read.
const TALL_MOST: float = 18.0
const TOP_SEEK: float = 8.0
## How far in front of the cut's back the face stands.
const INTO_CLIFF: float = 1.0
## The grid the face is built on, in units.
const CELL: float = 0.5
## The face's colours (sRGB): mountain granite in its flat (MAPEDIT.148: "grey mountain rock granite"), and at its rim the land's
## rock as RockMass draws it (Palette.COUNTRY * RockMass.ROCK_TONE), so that its edge goes over into the rock round it.
const GRANITE := Color(0.72, 0.72, 0.7)
## A rockdoor's face is the cliff's own rock, a little lighter (RIM towards GRANITE), and stands this far round its opening
## (sides and above) before it falls back: a door in the mountain, not a face running up the cliff.
const CLIFF_FLAT := Color(0.5, 0.48, 0.44)
const SURROUND: float = 0.6
const RIM := Color(0.43, 0.405, 0.358)
## How far the face stands in the ground.
const SLAB_SINK: float = 0.5
## How wide a stroke is, and how far in front of the slab's face it lies.
const STROKE: float = 0.06
const OFF_FACE: float = 0.02
## The picture's foot over the ground, and its scale (the strokes are in units of about a man's height).
const FOOT: float = 0.4
const SCALE: float = 1.0
## The opening the Doors stand in (the picture's arch reaches 1.85 either side and 5.65 up), how far their faces stand back
## from the face round them, how thick they are, the seam between them, the dark recess behind them, and how far they swing.
const OPENING := Vector2(4.4, 5.9)
const LEAF_IN: float = 0.15
const LEAF_THICK: float = 0.3
const SEAM: float = 0.04
const RECESS: float = 1.0
const DOOR_SWING: float = PI * 80.0 / 180.0
## The node and meta a trigger finds the lines by.
const LINES_NODE: String = "InlayLines"

## The areas whose inlaid doors carry the picture (pictured_at()): the West-gate's design is Moria's own.
const PICTURE_AREAS: Array[String] = ["moria"]

## Whether the inlaid door on `view`'s side `side` carries the picture: only where the room or the room the door leads to lies in one
## of PICTURE_AREAS (the West-gate, 14967 east into Moria). Anywhere else the face is the plain door in the rock, a "rockdoor" (FIX.526,
## the user, 2026-11-15, of Rocky Deadend 113001 in the Tower Hills: "the stone with moria gate entrance should not be used everywhere").
static func pictured_at(view: MapRoomView, side: int) -> bool:
	var catalogue: MapCatalogue = view.room_build.catalogue if view.room_build != null else null
	if catalogue == null or not catalogue.rooms.has(view.id):
		return false
	var rooms: Array = [view.id]
	rooms.append_array((catalogue.exits_of(view.id).get(MapPresentation.SIDES[side], {}) as Dictionary).get("outgoing", []))
	for room: Variant in rooms:
		var area: String = str(catalogue.field(str(room), "area", "")).to_lower()
		for named: String in PICTURE_AREAS:
			if area.contains(named):
				return true
	return false

## The land stage's row (mouth_seats.json `buildings`) of a door in the rock on `room`'s side `dir`: {} where there is none.
static func baked_row(room: String, dir: String) -> Dictionary:
	var seats: Variant = JsonFile.cached(BakeFolder.named("mouth_seats.json"))
	var row: Variant = ((seats as Dictionary).get("buildings", {}) as Dictionary).get("%s:%s" % [room, dir]) if seats is Dictionary else null
	if not row is Dictionary or str((row as Dictionary).get("piece", "")) != "rockdoor":
		return {}
	return row as Dictionary

## How deep the bake cut the land to the door of `room`'s side `dir` (a laid row of piece "rockdoor": bake/building_fronts.py), 0 where
## it cut none (an unlaid row: the game draws nothing of its own to make up for it, B3 step 2b).
static func baked_cut(room: String, dir: String) -> float:
	var row: Dictionary = baked_row(room, dir)
	return float(row.get("depth", 0.0)) if bool(row.get("laid", false)) else 0.0

## How far along the side the bake slid the door off its doorway to the spot it cut (0 where it did not).
static func baked_along(room: String, dir: String) -> float:
	var row: Dictionary = baked_row(room, dir)
	return float(row.get("along", 0.0)) if bool(row.get("laid", false)) else 0.0

## Builds the slab and its lines on `side` in `holder`, in the side's frame `turn`; returns the height a label stands at.
static func build(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, pictured: bool = true) -> float:
	var size: float = float(RoomDoors.door_of(view, side).get("size", 1.0))
	var opening: Vector2 = OPENING * size
	var ground: float = RoomDoors.ground_at(view, holder, turn, Vector3.ZERO)
	# Which way the room lies across the side, in the side's frame: the face falls back the other way, into the rock.
	var to_view := Transform3D.IDENTITY
	var node: Node = holder
	while node != null and node != view:
		if node is Node3D:
			to_view = (node as Node3D).transform * to_view
		node = node.get_parent()
	var inward: Vector3 = (to_view * turn).affine_inverse() * Vector3(0.0, (to_view * turn).origin.y, 0.0)
	var room_way: float = 1.0 if inward.z >= 0.0 else -1.0
	# The bake cut the land to the floor from the room's edge to the face (bake/building_fronts.py ROCK_DOOR, FIX.526), at the spot along
	# the side it found free; the face stands at the back of that cut. The game searches no cliff of its own: a door the bake did not lay
	# stands on the side (the land draws the way).
	var set_back: float = NAN
	var cut: float = baked_cut(view.id, MapPresentation.SIDES[side])
	if cut > 0.0:
		set_back = cut + INTO_CLIFF
		turn = turn * Transform3D(Basis(), Vector3(baked_along(view.id, MapPresentation.SIDES[side]), 0.0, 0.0))
	if not is_nan(set_back) and set_back > INTO_CLIFF:
		turn = turn * Transform3D(Basis(), Vector3(0.0, 0.0, -room_way * (set_back - INTO_CLIFF)))
		ground = RoomDoors.ground_at(view, holder, turn, Vector3.ZERO)
	# Grey granite in the land's own rock picture (RockMass): "the smooth grey cliffs" of 14967's words. The Doors' leaves are
	# granite; the face round them takes its colour from the mesh's: granite, the land's rock at the rim.
	var stone: Material = RockMass.shared_material(GRANITE)
	var rock: Material = RockMass.shared_material(Color.WHITE)
	var foot: float = ground - SLAB_SINK
	var bottom: float = ground - 0.1
	# The mountain's own wall round the Doors (MAPEDIT.148, the user, 2026-10-26: "replace the grey piece with an actual wall,
	# preferably grey mountain rock granite and then this exact wall should be flat and then place the drawing onto the about as
	# big part of the wall"): one sheer flat face of granite FLAT wide and tall round the opening, its sides and top falling back
	# into the land's rock over FEATHER along a wandering edge, up to the land's top and back into it.
	var reach: Vector2 = face_reach(func(x: float, z: float) -> float:
		return ground_behind(view, holder, turn, x, -room_way * z) - ground, size)
	var face := MeshInstance3D.new()
	face.name = "InlaySlab"
	var door_top: float = bottom + opening.y - foot
	if pictured:
		face.mesh = face_mesh(reach.y + SLAB_SINK, reach.x, door_top, size)
	else:
		face.mesh = face_mesh(minf(reach.y + SLAB_SINK, door_top + (SURROUND + 1.8) * size), reach.x, door_top, size, true)
	face.material_override = rock
	face.set_meta("opaque_material", rock)
	face.set_meta("made", "inlay")
	holder.add_child(face)
	# The mesh faces +z; where the room lies the other way it is turned half round (a turn, not a mirror, keeps its faces outward).
	face.transform = turn * Transform3D(Basis(Vector3.UP, 0.0 if room_way > 0.0 else PI), Vector3(0.0, foot, 0.0))
	# The dark behind the Doors: a shallow recess, nothing modelled past it.
	var dark := MeshInstance3D.new()
	dark.name = "InlayRecess"
	var hole := BoxMesh.new()
	hole.size = Vector3(opening.x, opening.y, RECESS)
	dark.mesh = hole
	var black: Material = OpeningDark.volume(hole, Vector3.BACK)
	dark.material_override = black
	dark.set_meta("opaque_material", black)
	holder.add_child(dark)
	dark.transform = turn * Transform3D(Basis(), Vector3(0.0, bottom + opening.y / 2.0, -room_way * (LEAF_IN + LEAF_THICK + RECESS / 2.0)))
	# The Doors: two leaves of the smooth stone, hinged at the jambs, swinging into the rock when the door opens (RoomDoors' leaves,
	# opened and shut by the door's state), the picture's faint lines on their faces, split at the seam between them.
	var halves: Array = split_strokes(strokes())
	var leaf_wide: float = opening.x / 2.0 - SEAM / 2.0
	for index: int in range(2):
		var sign_value: float = -1.0 if index == 0 else 1.0
		var leaf := MeshInstance3D.new()
		leaf.name = "DoorLeaf" if index == 0 else "DoorLeafB"
		var slab_mesh := BoxMesh.new()
		slab_mesh.size = Vector3(leaf_wide, opening.y, LEAF_THICK)
		leaf.mesh = slab_mesh
		leaf.material_override = stone
		leaf.set_meta("opaque_material", stone)
		leaf.set_meta("made", "inlay")
		holder.add_child(leaf)
		var centre := Vector3(sign_value * (SEAM / 2.0 + leaf_wide / 2.0), bottom + opening.y / 2.0, -room_way * (LEAF_IN + LEAF_THICK / 2.0))
		var hinge := Vector3(sign_value * opening.x / 2.0, 0.0, 0.0)
		if pictured:
			var lines := MeshInstance3D.new()
			lines.name = LINES_NODE
			lines.mesh = stroke_mesh(halves[index], room_way, size)
			lines.material_override = MaterialLibrary.shaded(LINE_SHADER)
			lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			leaf.add_child(lines)
			lines.transform = Transform3D(Basis(), Vector3(-centre.x, ground + FOOT * size - centre.y, room_way * (LEAF_THICK / 2.0 + OFF_FACE)))
		# Into the rock: the left leaf (from its hinge at -x out to the seam) turns about +Y where the room lies at +z, the right
		# one the other way.
		var axis: Vector3 = (Vector3.UP if sign_value < 0.0 else Vector3.DOWN) * room_way
		RoomDoors.hang_leaf(view, leaf, turn, axis, hinge, Vector3.ONE, Transform3D(Basis(), centre - hinge), DOOR_SWING)
	return ground + FLAT.y * size - SLAB_SINK

## The height of the land at (x, 0, z) in the side's frame `turn` inside `holder` (RoomDoors.ground_at()).
static func ground_behind(view: MapRoomView, holder: Node3D, turn: Transform3D, x: float, z: float) -> float:
	return RoomDoors.ground_at(view, holder, turn, Vector3(x, 0.0, z))

## How far back and how high the face reaches over the room's ground, Vector2(depth, tall), from the land's rise behind the
## face (`rise`: x across, z back into the rock -> units over the room's ground): up to just under the land's top over it
## (within TOP_SEEK; never lower than the flat and its top's fall back, never over TALL_MOST), and back to where the land
## first holds that height, a unit into it, so that its top goes under the land; where the land never does, to where it stands
## highest. `size` scales the flat and its top's fall (`door_sizes`). Pure.
static func face_reach(rise: Callable, size: float = 1.0) -> Vector2:
	var top: float = -INF
	var seek: float = 0.0
	while seek <= TOP_SEEK:
		top = maxf(top, float(rise.call(0.0, seek)))
		seek += CELL
	var tall: float = clampf(top - 0.3, (FLAT.y + TOP_FALL) * size, TALL_MOST)
	var depth: float = NAN
	var highest: float = -INF
	var z: float = 0.0
	while z <= DEPTH_MOST:
		var here: float = float(rise.call(0.0, z))
		if here >= tall:
			depth = z + 1.0
			break
		if here > highest:
			highest = here
			depth = z + 1.0
		z += CELL
	return Vector2(clampf(depth, DEPTH_LEAST, DEPTH_MOST), tall)

## How far in from the face's edge a point lies once the edge has wandered (0 on the outer rim): its sides and top, not its foot;
## the wander drawn at the face's `size`.
static func edge_in(x: float, y: float, wide: float, tall: float, size: float = 1.0) -> float:
	var plain: float = minf(minf(x + wide / 2.0, wide / 2.0 - x), (tall - y) * (FEATHER + WANDER) / TOP_FALL)
	var u: float = x / size
	var v: float = y / size
	var wander: float = 0.5 + 0.25 * sin(u * 1.7 + v * 0.6) + 0.25 * sin(v * 2.3 - u * 0.9 + 1.3)
	return plain - WANDER * size * wander

## The face: a grid over x in [-wide/2, wide/2], y from 0 (its foot) to `tall`, facing +z, flat (z = 0) where it lies FEATHER
## in from its wandering edge and falling back to -`depth` toward its sides and top; the Doors' opening (OPENING wide,
## `opening_top` high) left out, its jambs and lintel running back RECESS past the leaves; all of it but the depth and the
## height scaled by `size` (`door_sizes`), on a grid as fine for its size. Pure.
static func face_mesh(tall: float, depth: float, opening_top: float, size: float = 1.0, compact: bool = false) -> ArrayMesh:
	var wide: float = (FLAT.x + 2.0 * (FEATHER + WANDER)) * size
	if compact:
		wide = (OPENING.x + 2.0 * (SURROUND + FEATHER + WANDER)) * size
	var half: float = OPENING.x * size / 2.0
	var xs: Array[float] = steps(-wide / 2.0, wide / 2.0, [-half, half], CELL * size)
	var ys: Array[float] = steps(0.0, tall, [opening_top], CELL * size)
	var back := func(x: float, y: float) -> Vector3:
		var t: float = clampf(1.0 - edge_in(x, y, wide, tall, size) / (FEATHER * size), 0.0, 1.0)
		return Vector3(x, y, -depth * t * t)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for i: int in range(xs.size() - 1):
		for j: int in range(ys.size() - 1):
			var x0: float = xs[i]
			var x1: float = xs[i + 1]
			var y0: float = ys[j]
			var y1: float = ys[j + 1]
			if (x0 + x1) / 2.0 > -half and (x0 + x1) / 2.0 < half and (y0 + y1) / 2.0 < opening_top:
				continue
			quad(tool, depth, back.call(x0, y1), back.call(x1, y1), back.call(x1, y0), back.call(x0, y0), CLIFF_FLAT if compact else GRANITE)
	# The opening's jambs and lintel, flat-shaded, facing into it.
	tool.set_smooth_group(-1)
	var run: float = LEAF_IN + LEAF_THICK + RECESS
	quad(tool, 0.0, Vector3(-half, opening_top, 0.0), Vector3(-half, opening_top, -run), Vector3(-half, 0.0, -run), Vector3(-half, 0.0, 0.0))
	quad(tool, 0.0, Vector3(half, opening_top, -run), Vector3(half, opening_top, 0.0), Vector3(half, 0.0, 0.0), Vector3(half, 0.0, -run))
	quad(tool, 0.0, Vector3(-half, opening_top, 0.0), Vector3(half, opening_top, 0.0), Vector3(half, opening_top, -run), Vector3(-half, opening_top, -run))
	tool.index()
	tool.generate_normals()
	return tool.commit()

## Even steps of `cell` from `from` to `to` with `keep` among them (the opening's edges). Pure.
static func steps(from: float, to: float, keep: Array, cell: float = CELL) -> Array[float]:
	var out: Array[float] = []
	var count: int = maxi(1, ceili((to - from) / cell))
	for i: int in range(count + 1):
		out.append(lerpf(from, to, float(i) / float(count)))
	for value: Variant in keep:
		var at: float = float(value)
		if at > from and at < to and out.all(func(have: float) -> bool: return absf(have - at) > 0.01):
			out.append(at)
	out.sort()
	return out

## Two triangles a, b, c and a, c, d, the corners given clockwise as seen from the side they face (Godot's front); each corner
## coloured GRANITE going over into RIM as it lies back toward `depth` (none: granite), in sRGB: the renderer reads a vertex's
## colour as sRGB, as it reads the tint (RockMass.encoded()).
static func quad(tool: SurfaceTool, depth: float, a: Vector3, b: Vector3, c: Vector3, d: Vector3, flat: Color = GRANITE) -> void:
	for corner: Vector3 in [a, b, c, a, c, d]:
		var back: float = sqrt(clampf(-corner.z / depth, 0.0, 1.0)) if depth > 0.0 else 0.0
		tool.set_color(flat.lerp(RIM, back))
		tool.add_vertex(corner)

## The strokes split at the seam between the two leaves (x = 0): [the left leaf's, the right leaf's], each stroke cut where it
## crosses the seam. Pure.
static func split_strokes(lines: Array[PackedVector2Array]) -> Array:
	var left: Array[PackedVector2Array] = []
	var right: Array[PackedVector2Array] = []
	for line: PackedVector2Array in lines:
		var run := PackedVector2Array()
		var run_left: bool = line[0].x < 0.0 or (line[0].x == 0.0 and line.size() > 1 and line[1].x < 0.0)
		run.append(line[0])
		for i: int in range(1, line.size()):
			var a: Vector2 = line[i - 1]
			var b: Vector2 = line[i]
			if (run_left and b.x > 0.0) or (not run_left and b.x < 0.0):
				var cut: Vector2 = a.lerp(b, clampf(a.x / (a.x - b.x), 0.0, 1.0))
				run.append(cut)
				(left if run_left else right).append(run)
				run = PackedVector2Array([cut])
				run_left = b.x < 0.0
			run.append(b)
		if run.size() > 1:
			(left if run_left else right).append(run)
	return [left, right]

## Lights the lines of every inlay under `root` (0 faint, 1 shining).
static func set_glow(root: Node, value: float) -> void:
	for found: Node in root.find_children(LINES_NODE, "MeshInstance3D", true, false):
		(found as GeometryInstance3D).set_instance_shader_parameter("glow", clampf(value, 0.0, 1.0))

## The picture's strokes: polylines in the face's plane, x across (0 the middle), y up from the picture's foot.
static func strokes() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	# The arch: two pillars and their round head, an inner and an outer line.
	for radius: float in [1.55, 1.85]:
		var arch := PackedVector2Array([Vector2(-radius, 0.0), Vector2(-radius, 3.4)])
		for i: int in range(1, 24):
			var angle: float = PI - PI * float(i) / 24.0
			arch.append(Vector2(cos(angle) * radius, 3.4 + sin(angle) * radius))
		arch.append(Vector2(radius, 3.4))
		arch.append(Vector2(radius, 0.0))
		out.append(arch)
	# A tree by each pillar, inside the arch: a trunk and a few boughs curving up and out.
	for sign_value: float in [-1.0, 1.0]:
		var x: float = sign_value * 1.2
		out.append(PackedVector2Array([Vector2(x, 0.05), Vector2(x, 2.9)]))
		for bough: Vector3 in [Vector3(1.4, 0.35, 0.6), Vector3(1.9, -0.25, 0.5), Vector3(2.4, 0.3, 0.45), Vector3(2.75, -0.15, 0.3)]:
			var start := Vector2(x, bough.x)
			var reach: float = bough.y * sign_value
			out.append(PackedVector2Array([start, start + Vector2(reach * 0.5, bough.z * 0.6), start + Vector2(reach, bough.z)]))
	# The crown under the arch's head, and seven small stars in an arc over it.
	out.append(PackedVector2Array([Vector2(-0.35, 3.0), Vector2(-0.35, 3.3), Vector2(-0.17, 3.15), Vector2(0.0, 3.38),
		Vector2(0.17, 3.15), Vector2(0.35, 3.3), Vector2(0.35, 3.0), Vector2(-0.35, 3.0)]))
	for i: int in range(7):
		var angle: float = deg_to_rad(155.0 - 130.0 * float(i) / 6.0)
		var at := Vector2(cos(angle) * 0.85, 3.25 + sin(angle) * 0.85)
		out.append(PackedVector2Array([at + Vector2(-0.07, 0.0), at + Vector2(0.07, 0.0)]))
		out.append(PackedVector2Array([at + Vector2(0.0, -0.07), at + Vector2(0.0, 0.07)]))
	# The eight-rayed star in the middle, its long and short rays alternating.
	var middle := Vector2(0.0, 1.75)
	for i: int in range(8):
		var angle: float = PI * float(i) / 4.0
		var length: float = 0.45 if i % 2 == 0 else 0.28
		out.append(PackedVector2Array([middle, middle + Vector2(cos(angle), sin(angle)) * length]))
	return out

## The strokes as thin flat ribbons in the face's plane (z = 0), facing the room (`room_way` across the side), the picture
## scaled by `size` (`door_sizes`), its strokes as thin as ever.
static func stroke_mesh(lines: Array[PackedVector2Array], room_way: float, size: float = 1.0) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var normal := Vector3(0.0, 0.0, room_way)
	for line: PackedVector2Array in lines:
		for i: int in range(line.size() - 1):
			var a: Vector2 = line[i] * SCALE * size
			var b: Vector2 = line[i + 1] * SCALE * size
			var along: Vector2 = (b - a).normalized()
			var across: Vector2 = Vector2(-along.y, along.x) * STROKE / 2.0
			# Each stroke a little past its ends, so that the joins of a polyline close.
			a -= along * STROKE / 2.0
			b += along * STROKE / 2.0
			var corners: Array[Vector2] = [a - across, b - across, b + across, a - across, b + across, a + across]
			for corner: Vector2 in corners:
				points.append(Vector3(corner.x, corner.y, 0.0))
				normals.append(normal)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
