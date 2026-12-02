class_name FenceDoors
extends RefCounted

## Doors built in the country as fences and palisades (the record's leaf "field_gate" or "palisade_gate"), their gates and a palisade gate's towers:
## split out of RoomDoors, whose door look picks them; their sizes and timber stay RoomDoors' (GATE_HALF ...); the fence's height is CourseHeights' (data/course_heights.json, the bake's too).

## A door built in the country (the record's leaf "field_gate" or "palisade_gate"): a post-and-rail fence of timber across the whole side, each post
## stood on the ground where it is and the rails running from post top to post top, so that the fence follows the
## land; for a palisade or a stockade a row of pointed stakes on a rail. Between two stout posts in the middle a timber
## field gate, hung on the +X one. Not a wall of dressed stone with an arch standing in a field, which is what such a
## door was before. A secret one is the fence's own bay across the gap that turns, with no gate posts, so that it reads
## as the fence with a word over it. All of it in the wall group (`surface`), fading with it.
##
## The kit's fence (NatureKit "fence") was tried first: stretched to a man's height it stood as fat bollards with a rope
## sagging between them, and two posts side by side wherever two runs met.
##
## `ring`: a palisaded settlement's gate in its ring (Settlements.palisade_gate() PALISADE_RING_GATE): no stakes, the ring's own
## palisade stands either side of the gate (RoomSides.build_side(), LowWallRun).
## `baked_frame`: SideDraw draws the side, the bake's fence run and posts stand (FEAT.67 P2.2 S2): the gate alone, `gap` wide
## (NAN: its own size).
static func build_fence_doorway(view: MapRoomView, surface: Node3D, turn: Transform3D, side: int, secret: bool, name: String,
		ring: bool = false, baked_frame: bool = false, gap: float = NAN, tall: float = NAN) -> void:
	var palisade: bool = ring or name.to_lower().contains("palisade") or name.to_lower().contains("stockade")
	var height: float = CourseHeights.of("palisade") if palisade else CourseHeights.of("fence")
	var timber: ShaderMaterial = Palette.shade(null, RoomDoors.GATE_TIMBER, 1.0, 0.0, Palette.DETAIL_NONE)
	var half_side: float = Grid.SIZE * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(side) + ":fence").hash()
	var gate_half: float = gap * 0.5 - 0.03 if baked_frame and not is_nan(gap) else RoomDoors.GATE_HALF
	for sign_value: float in ([] if ring or baked_frame else [-1.0, 1.0]):
		var from: float = RoomDoors.GATE_HALF + 0.11
		var length: float = half_side - from
		var bay: float = RoomDoors.PALISADE_STAKE if palisade else RoomDoors.FENCE_BAY
		var count: int = maxi(1, ceili(length / bay))
		var posts: Array[float] = []
		for i: int in range(count + 1):
			posts.append(sign_value * (from + i * length / count))
		var run := MeshInstance3D.new()
		run.name = "Fence"
		run.mesh = fence_mesh(view, surface, turn, posts, height, palisade, rng)
		run.material_override = timber
		run.set_meta("opaque_material", timber)
		run.transform = turn
		surface.add_child(run, true)
	if secret:
		# The fence's own bay across the gap, turning on the +X post.
		var leaf := MeshInstance3D.new()
		leaf.name = "DoorLeaf"
		var across: Array[float] = []
		if not palisade:
			across.assign([gate_half + 0.11, 0.0, -gate_half - 0.11])
		else:
			for i: int in range(9):
				across.append(gate_half + 0.11 - (i + 0.5) * (2.0 * gate_half + 0.22) / 9.0)
		leaf.mesh = fence_mesh(view, surface, turn, across, height, palisade, rng, not palisade)
		leaf.material_override = timber
		leaf.set_meta("opaque_material", timber)
		leaf.set_meta("made", "fence")
		surface.add_child(leaf)
		var hinge := Vector3(gate_half + 0.05, 0.0, 0.0)
		RoomDoors.hang_leaf(view, leaf, turn, Vector3.DOWN, hinge, Vector3.ONE, Transform3D(Basis(), -hinge), RoomDoors.DOOR_SWING)
		return
	for sign_value: float in ([] if baked_frame else [-1.0, 1.0]):
		var post: MeshInstance3D = view.box(surface, Vector3.ZERO, Vector3(0.24, height + 0.55, 0.24), timber)
		post.name = "GatePost"
		var x: float = sign_value * (RoomDoors.GATE_HALF + 0.12)
		post.transform = turn * Transform3D(Basis(), Vector3(x, RoomDoors.ground_at(view, surface, turn, Vector3(x, 0.0, 0.0)) + (height + 0.55) * 0.5 - 0.25, 0.0))
	var gate := MeshInstance3D.new()
	gate.name = "DoorLeaf"
	var leaf_height: float = minf(height, CourseHeights.of("fence") + 0.2) - 0.1 if is_nan(tall) else tall
	var piece: String = leaf_piece(palisade, name)
	var model: Mesh = leaf_model(piece, 2.0 * gate_half - 0.06, height - 0.1 if palisade and is_nan(tall) else leaf_height)
	if model != null:
		# The model set's leaf (PERF.35) in its own colours.
		gate.mesh = model
		gate.material_override = Palette.shade(model.surface_get_material(0) as StandardMaterial3D, Color.WHITE, 1.0)
		gate.set_meta("leaf_model", piece)
	else:
		gate.mesh = gate_mesh(2.0 * gate_half - 0.06, leaf_height)
		gate.material_override = timber
	gate.set_meta("opaque_material", gate.material_override)
	gate.set_meta("made", "fence")
	surface.add_child(gate)
	var foot: float = RoomDoors.ground_at(view, surface, turn, Vector3.ZERO) + 0.08
	RoomDoors.hang_leaf(view, gate, turn, Vector3.DOWN, Vector3(gate_half - 0.03, foot, 0.0), Vector3.ONE, Transform3D.IDENTITY, RoomDoors.DOOR_SWING)

## The towers either side of a palisade's gate (Settlements.palisade_gate() 2): a timber watchtower each side, just past the
## gate's posts, on the side's line, as tall as GATE_TOWER (the outpost kit's plain one, `outpost_watchtower_low`, general look).
const GATE_TOWER_PIECE: String = "outpost_watchtower_low"
const GATE_TOWER: float = 6.5
const GATE_TOWER_OUT: float = 2.6

static func build_gate_towers(view: MapRoomView, surface: Node3D, turn: Transform3D) -> void:
	var mesh: Mesh = NatureKit.mesh(GATE_TOWER_PIECE)
	if mesh == null:
		return
	var scale: float = NatureKit.scale_for(GATE_TOWER_PIECE, GATE_TOWER)
	# At its own shape and the room's scale where the room is drawn stretched or small (RectIndex.shape_back(), MapRoomView.shape_back),
	# taken into the side's frame.
	var carry: Basis = RoomBorders.frame_to_view(view, surface).basis * turn.basis
	var back: Basis = carry.inverse() * view.shape_back * carry
	for sign_value: float in [-1.0, 1.0]:
		var tower := MeshInstance3D.new()
		tower.name = "GateTower%d" % (1 if sign_value < 0.0 else 2)
		tower.mesh = mesh
		var x: float = sign_value * (RoomDoors.GATE_HALF + GATE_TOWER_OUT)
		tower.transform = turn * Transform3D(back * Basis.from_scale(Vector3.ONE * scale), Vector3(x, RoomDoors.ground_at(view, surface, turn, Vector3(x, 0.0, 0.0)), 0.0))
		tower.material_override = view.kit_material(mesh)
		# It fades with its side (Chamber.update_wall_visibility()), which needs the material it fades from (FIX.318).
		tower.set_meta("opaque_material", tower.material_override)
		surface.add_child(tower)

## A run of fence in the side's frame (`turn` inside `holder`) as one mesh: a post at each of `posts` (along the side),
## stood on the ground there, a little out of plumb and of differing height, and two rails from each post's top to the
## next; for a palisade a pointed stake at each and one rail behind them. `ends` false leaves the first and the last
## post out, for a gate's bay between posts that stand already.
static func fence_mesh(view: MapRoomView, holder: Node3D, turn: Transform3D, posts: Array[float], height: float, palisade: bool,
		rng: RandomNumberGenerator, ends: bool = true) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bar := BoxMesh.new()
	var feet: Array[float] = []
	for x: float in posts:
		feet.append(RoomDoors.ground_at(view, holder, turn, Vector3(x, 0.0, 0.0)))
	for i: int in range(posts.size()):
		if not ends and (i == 0 or i == posts.size() - 1):
			continue
		var tall: float = height + rng.randf_range(-0.08, 0.1) + 0.25
		var thick: float = 0.2 if palisade else 0.14
		var lean := Basis(Vector3.BACK, rng.randf_range(-0.04, 0.04)) * Basis(Vector3.RIGHT, rng.randf_range(-0.04, 0.04))
		tool.append_from(bar, 0, Transform3D(lean * Basis.from_scale(Vector3(thick, tall, thick)),
			Vector3(posts[i], feet[i] - 0.25 + tall * 0.5, 0.0)))
		if palisade:
			# The stake's point: a box turned on its edge over the top.
			tool.append_from(bar, 0, Transform3D(lean * Basis(Vector3.BACK, PI / 4.0) * Basis.from_scale(Vector3(thick * 0.7, thick * 0.7, thick)),
				Vector3(posts[i], feet[i] - 0.25 + tall, 0.0)))
	var levels: Array[float] = [height * 0.45, height * 0.88]
	if palisade:
		levels.assign([height * 0.75])
	for i: int in range(posts.size() - 1):
		for level: float in levels:
			var a := Vector3(posts[i], feet[i] + level, 0.0 if not palisade else -0.16)
			var b := Vector3(posts[i + 1], feet[i + 1] + level, a.z)
			var span: Vector3 = b - a
			var turned := Basis(Vector3.BACK, atan2(span.y, span.x))
			tool.append_from(bar, 0, Transform3D(turned * Basis.from_scale(Vector3(span.length() + 0.1, 0.1, 0.07)), (a + b) * 0.5))
	tool.generate_normals()
	return tool.commit()

## PERF.35 (PERF.29): the gate leaves of the model set of 2026-11-21 (data/props/meshy_kits/models-1121.json): a field gate's five bars, a
## wattle hurdle where the door's name says wattle or hurdle, a palisade's pointed logs. gate_mesh() where the model is not installed.
const LEAF_PIECES: Dictionary = {"field": "m1121_gate_field", "wattle": "m1121_gate_wattle", "palisade": "m1121_gate_palisade"}
const WATTLE_WORDS: Array[String] = ["wattle", "hurdle"]

## The model of a gate's leaf (LEAF_PIECES) for a palisade's gate or a fence's of door name `name`.
static func leaf_piece(palisade: bool, name: String) -> String:
	if palisade:
		return LEAF_PIECES["palisade"]
	var words: String = name.to_lower()
	for word: String in WATTLE_WORDS:
		if words.contains(word):
			return LEAF_PIECES["wattle"]
	return LEAF_PIECES["field"]

## The leaf model `piece` as gate_mesh() shapes a leaf: `width` across along -X from its hinge at the origin, `height` tall from y 0, as
## deep as its width scales it, turned so its long side lies along X; null where the model is not installed.
static func leaf_model(piece: String, width: float, height: float) -> Mesh:
	var whole: Mesh = NatureKit.mesh(piece) if NatureKit.has(piece) else null
	if whole == null:
		return null
	var box: AABB = whole.get_aabb()
	var turn: bool = box.size.z > box.size.x
	var long: float = maxf(box.size.z if turn else box.size.x, 0.001)
	var fit := Vector3(width / long, height / maxf(box.size.y, 0.001), width / long)
	var centre: Vector3 = box.get_center()
	var made := ArrayMesh.new()
	for surface: int in range(whole.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(whole, surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		for i: int in range(vertices.size()):
			var v := Vector3(vertices[i].x - centre.x, vertices[i].y - box.position.y, vertices[i].z - centre.z)
			if turn:
				v = Vector3(v.z, v.y, -v.x)
			vertices[i] = Vector3(v.x * fit.x - width * 0.5, v.y * fit.y, v.z * fit.z)
		for i: int in range(normals.size()):
			var n: Vector3 = Vector3(normals[i].z, normals[i].y, -normals[i].x) if turn else normals[i]
			normals[i] = (n / fit).normalized()
		arrays[Mesh.ARRAY_VERTEX] = vertices
		if not normals.is_empty():
			arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TANGENT] = null
		GpuReadback.add_surface(made, whole.surface_get_primitive_type(surface), arrays)
		made.surface_set_material(surface, whole.surface_get_material(surface))
	return made

## A field gate `width` across and `height` tall, as one mesh hinged at its origin and reaching along -X: two stiles,
## three rails and a brace from the foot of the hinge stile to the top of the far one.
static func gate_mesh(width: float, height: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bar := BoxMesh.new()
	var parts: Array[Transform3D] = []
	var stile: float = 0.12
	for x: float in [-stile * 0.5, -width + stile * 0.5]:
		parts.append(Transform3D(Basis.from_scale(Vector3(stile, height, 0.1)), Vector3(x, height * 0.5, 0.0)))
	for y: float in [0.18, height * 0.55, height - 0.07]:
		parts.append(Transform3D(Basis.from_scale(Vector3(width, 0.11, 0.07)), Vector3(-width * 0.5, y, 0.0)))
	var rise: float = height - 0.25
	var span: float = width - stile
	var long: float = sqrt(rise * rise + span * span)
	parts.append(Transform3D(Basis(Vector3.BACK, -atan2(rise, span)) * Basis.from_scale(Vector3(long, 0.1, 0.06)),
		Vector3(-width * 0.5, 0.18 + rise * 0.5 - 0.06, 0.0)))
	for part: Transform3D in parts:
		tool.append_from(bar, 0, part)
	tool.generate_normals()
	return tool.commit()
