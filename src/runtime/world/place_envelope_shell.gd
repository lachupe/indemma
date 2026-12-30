class_name PlaceEnvelopeShell
extends RefCounted
## A vast place whose hollow is a cave shell (FEAT.212): the shell is its rock, floor and dark, and PlaceEnvelope keeps only what lives in the
## air, its mist and its glow. The veils stand on lines the bake laid inside the cavern, and the fire deep in the part that is only seen.

const MazeMistScript = preload("res://src/runtime/world/maze_mist.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

## The veils stand this much taller than a rim's: the hall is that much bigger.
const MIST_TALL: float = 2.2
## The mist of a place with a fire in it: lit from within.
const MIST_HOT := Color(0.70, 0.34, 0.25)
const GLOW: float = 3.2
const GLOW_FADE: float = 0.62

const WALL_FOOT: float = 3.75
const WALL_FOOT_WANDER: float = 0.15
const WALL_SET: float = 0.05
const WALL_CLEAR: float = 4.45
const WALL_ROUGH_FULL: float = 12.0
const WALL_FADE_FROM: float = 4.4
const WALL_FADE_OVER: float = 12.0
const WALL_TURN: float = 3.0
const WALL_LIP: float = 0.05
const JAMB_DEPTH: float = 2.0

## `plan` (PlaceEnvelope.gather()) with what a shell gives it, unchanged for a place with no shell.
static func fit(plan: Dictionary, catalogue: MapCatalogue, frame: Variant, rooms: Array, origin: Vector3i) -> Dictionary:
	var shells: TileStore = TileStore.of(catalogue)
	if not shells.owns(str(rooms[0])):
		return plan
	plan["shell"] = true
	var heart: Dictionary = shells.hall_of(str(frame), str(plan["place"]))
	if heart.is_empty():
		return plan
	if bool(plan["mist"]):
		var veils: Array[PackedVector3Array] = []
		for row: Variant in (heart["veils"] as Array):
			var run := PackedVector3Array()   # x and z in the window, y how far the ground stands over the walked level
			for spot: Variant in (row as Array):
				run.append(Vector3(float(spot[0]) - origin.x * Grid.SIZE, float(spot[2]), -(float(spot[1]) - origin.y * Grid.SIZE)))
			veils.append(run)
		plan["shell_veils"] = veils
	var glow: Dictionary = plan["glow"]
	if not glow.is_empty():
		glow["shell_at"] = Vector3(float(heart["x"]) - origin.x * Grid.SIZE, float(glow["floor"]) + float(heart["up"]),
			-(float(heart["y"]) - origin.y * Grid.SIZE))
		glow["shell_range"] = float(heart["range"])
	return plan

## On a worker: PlaceEnvelope.make(), or for a shell's place its mist alone.
static func make(plan: Dictionary) -> Dictionary:
	if not bool(plan.get("shell", false)):
		return PlaceEnvelope.make(plan)
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var group: Array = plan["group"]
	for run: PackedVector3Array in (plan.get("shell_veils", []) as Array):
		veil(run, float(group[0]["floor"]), points, uvs, colours, indices)
	return {"points": PackedVector3Array(), "colours": PackedColorArray(), "normals": PackedVector3Array(), "pieces": {}, "track": {},
		"mist": {"points": points, "uvs": uvs, "colours": colours, "indices": indices, "sides": []}, "canopy": {}, "brows": {}}

## One veil along a line inside the cavern, on the cave's own uneven floor, so that the floor never cuts it in a line.
static func veil(run: PackedVector3Array, walked: float, points: PackedVector3Array, uvs: PackedVector2Array,
		colours: PackedColorArray, indices: PackedInt32Array) -> void:
	var over: float = MazeMistScript.OVERLAP / Grid.SIZE
	var first: int = points.size()
	for step: int in range(run.size()):
		var share: float = lerpf(-over, 1.0 + over, float(step) / (run.size() - 1))
		var ahead: Vector3 = run[mini(step + 1, run.size() - 1)] - run[maxi(step - 1, 0)]
		var along: Vector2 = Vector2(ahead.x, ahead.z).normalized()
		var edge := Vector2(run[step].x, run[step].z)
		var ground: float = walked + run[step].y
		var wobble: Vector3 = MazeMistScript.wobble_at(Vector3(edge.x, 0.0, edge.y))
		var crest: float = MazeMistScript.CREST * MIST_TALL * (1.0 + wobble.y * MazeMistScript.CREST_VARY)
		var reach: float = MazeMistScript.REACH * 1.4 * (1.0 + wobble.z * MazeMistScript.REACH_VARY)
		var out := Vector3(-along.y, 0.0, along.x)
		var foot := Vector3(edge.x, ground - MazeMistScript.SINK, edge.y)
		points.append_array([foot + out * reach, Vector3(edge.x, ground + crest, edge.y), foot - out * reach])
		uvs.append_array([Vector2(share, 0.0), Vector2(share, 1.0), Vector2(share, 0.0)])
		for corner: int in range(3):
			colours.append(Color.WHITE)
	for step: int in range(run.size() - 1):
		var a: int = first + step * 3
		var b: int = a + 3
		indices.append_array([a, b, a + 1, a + 1, b, b + 1, a + 1, b + 1, a + 2, a + 2, b + 1, b + 2])

## Whether `plan`'s mist is the hot one: a shell's place with a fire.
static func hot(plan: Dictionary) -> bool:
	return bool(plan.get("shell", false)) and not (plan["glow"] as Dictionary).is_empty()

static func hot_material() -> Material:
	return MaterialLibrary.shaded_with(MazeMistScript.EDGE_THIN_SHADER, {"colour": Color(MIST_HOT.r, MIST_HOT.g, MIST_HOT.b, 1.0),
		"opacity": PlaceEnvelope.MIST_OPACITY, "overlap": MazeMistScript.OVERLAP / Grid.SIZE, "near_from": MazeMistScript.NEAR_FROM,
		"near_to": MazeMistScript.NEAR_TO, "near_least": MazeMistScript.NEAR_LEAST})

static func warm_drawn() -> Array[Dictionary]:
	var veils := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	MazeMistScript.one_sheet(mesh)
	veils.mesh = mesh
	veils.material_override = hot_material()
	return [{"piece": veils}]

## `light` (PlaceEnvelope.glow_of()) moved to a shell's fire: deep in the cavern, its light coming back to the rooms from any of them.
static func lit(light: OmniLight3D, glow: Dictionary) -> OmniLight3D:
	if glow.has("shell_at"):
		light.position = glow["shell_at"]
		light.omni_range = float(glow["shell_range"])
		light.omni_attenuation = GLOW_FADE
		light.set_meta("energy", float(light.get_meta("energy")) * GLOW)
		light.set_meta("whole_place", true)
	return light

static func open_roofs(catalogue: MapCatalogue, overlay: MapOverlay, id: String, edges: PackedStringArray, ways: PackedInt32Array,
		origin: Vector3i, place: String) -> Dictionary:
	var found: Dictionary = {}
	var baked: BakedEdges = BakedEdges.of(catalogue)
	for side: int in ways:
		if edges[side] != "wall" or str(KnownExits.closure_on(catalogue, id, side)["kind"]) != "none":
			continue
		var edge: EdgeWay = baked.record_at(id, side) if baked != null else null
		if edge == null or edge.kind != EdgeWay.OPEN:
			continue
		for other: String in catalogue.layout.beside(id, side):
			var envelope: Variant = overlay.resolve(catalogue, other).get("envelope")
			if not catalogue.drawn(other) or envelope is Dictionary and str((envelope as Dictionary).get("place", "")) == place:
				continue
			found[side] = maxf(TypedRead.num(found, side, -INF), roof_over(catalogue, overlay, other, origin))
	return found

static func roof_over(catalogue: MapCatalogue, overlay: MapOverlay, id: String, origin: Vector3i) -> float:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var highest: float = -INF
	var room: String = id
	while not room.is_empty():
		var outline: Dictionary = RoomCeiling.outline_of(catalogue, overlay, room)
		var crown: float = (TypedRead.num(outline, "edge") + TypedRead.num(outline, "rise")) * MapLayout.room_scale(layout, room)
		highest = maxf(highest, RectIndex.room_transform(layout, room, frame, origin).origin.y + crown)
		var above: String = KnownWays.far_end(catalogue, room, "up", policy)
		var stacked: bool = not above.is_empty() and catalogue.drawn(above) and layout.frame_of(above) == frame \
			and layout.storey_of(above) > layout.storey_of(room) and layout.rect_of(above).intersects(layout.rect_of(id))
		room = above if stacked else ""
	return highest

static func wall_beside(group: Array[Dictionary], side: int, joint: Vector2, along: Vector2, floor_y: float) -> Dictionary:
	var normal: Vector2 = PlaceEnvelope.SIDE_NORMALS[side]
	for member: Dictionary in group:
		var edges: PackedStringArray = member.get("edges", PackedStringArray())
		if side >= edges.size() or edges[side] != "wall" or not is_equal_approx(TypedRead.num(member, "floor"), floor_y):
			continue
		var rect: Rect2 = member["rect"]
		var line: Vector2 = rect.get_center() + normal * rect.size * 0.5
		if is_zero_approx((joint - line).dot(normal)) and rect.has_point(joint + (along - normal) * 0.01):
			return member
	return {}

static func wall_joint(group: Array[Dictionary], side: int, joint: Vector2, outward: Vector2, floor_y: float) -> Dictionary:
	var normal: Vector2 = PlaceEnvelope.SIDE_NORMALS[side]
	var turns: Array = [[side, outward, 0.0], [PlaceEnvelope.SIDE_NORMALS.find(outward), -normal, 1.0],
		[PlaceEnvelope.SIDE_NORMALS.find(-outward), normal, -1.0]]
	for turn: Array in turns:
		var other: int = turn[0]
		var along: Vector2 = turn[1]
		var member: Dictionary = wall_beside(group, other, joint, along, floor_y)
		if not member.is_empty():
			return {"side": other, "mitre": turn[2], "roof": TypedRead.num(TypedRead.dict(member, "roofs"), other, floor_y) - floor_y}
	return {}

static func wall_rungs(top: float) -> PackedFloat32Array:
	var rows: int = ceili((top - WALL_FOOT) / PlaceEnvelope.BROW_STEP)
	var rungs := PackedFloat32Array()
	for row: int in range(rows + 1):
		rungs.append(lerpf(WALL_FOOT, top, pow(float(row) / rows, 1.5)))
	return rungs

static func first_rung(rungs: PackedFloat32Array, height: float) -> int:
	var row: int = 0
	while row < rungs.size() - 1 and rungs[row] < height:
		row += 1
	return row

static func wall_leans(noise: FastNoiseLite, on: Vector2, rungs: PackedFloat32Array) -> PackedFloat32Array:
	var leans := PackedFloat32Array()
	var lean: float = WALL_SET
	for height: float in rungs:
		var share: float = inverse_lerp(WALL_FOOT, rungs[rungs.size() - 1], height)
		var rough: float = PlaceEnvelope.BROW_ROUGH * smoothstep(WALL_CLEAR, WALL_ROUGH_FULL, height) \
			* noise.get_noise_2d(on.x * 5.0 - 61.0 + on.y * 2.0, height * 5.0)
		lean = maxf(lean, lerpf(WALL_SET, PlaceEnvelope.BROW_BACK, share * share) + rough)
		leans.append(lean)
	return leans

static func wall_tone(noise: FastNoiseLite, on: Vector2, height: float) -> Color:
	var tone: Color = PlaceEnvelope.ROCK_COLOUR * (1.0 + 0.12 * noise.get_noise_2d(on.x * 7.0 + on.y, height * 7.0))
	tone = tone.lerp(CaveLight.FADE, smoothstep(WALL_FADE_FROM, WALL_FADE_FROM + WALL_FADE_OVER, height))
	tone.a = 1.0
	return tone

static func wall_rock(plan: Dictionary, group: Array[Dictionary], member: Dictionary, side: int, noise: FastNoiseLite) -> Dictionary:
	var rect: Rect2 = member["rect"]
	var floor_y: float = member["floor"]
	var normal: Vector2 = PlaceEnvelope.SIDE_NORMALS[side]
	var tangent := Vector2(-normal.y, normal.x)
	var middle: Vector2 = rect.get_center() + normal * rect.size * 0.5
	var half: float = (rect.size.y if side % 2 == 0 else rect.size.x) * 0.5
	var top: float = TypedRead.num(plan, "canopy_top", PlaceEnvelope.CANOPY_TOP) + 1.5
	var rungs: PackedFloat32Array = wall_rungs(top)
	var rows: int = rungs.size() - 1
	var roof: float = minf(TypedRead.num(TypedRead.dict(member, "roofs"), side, floor_y) - floor_y, top - 2.0)
	var head: bool = roof > 0.0
	var before: Dictionary = wall_joint(group, side, middle - tangent * half, -tangent, floor_y)
	var after: Dictionary = wall_joint(group, side, middle + tangent * half, tangent, floor_y)
	var past: Array[float] = [WALL_LIP, PlaceEnvelope.BROW_PAST / 3.0, PlaceEnvelope.BROW_PAST * 2.0 / 3.0, PlaceEnvelope.BROW_PAST]
	var alongs: Array[float] = []
	if before.is_empty():
		for step: int in range(past.size() - 1, -1, -1):
			alongs.append(-half - past[step])
	var body: int = ceili(half * 2.0 / PlaceEnvelope.BROW_STEP)
	for column: int in range(body + 1):
		alongs.append(lerpf(-half, half, float(column) / body))
	if after.is_empty():
		for step: float in past:
			alongs.append(half + step)
	var lattice := PackedVector3Array()
	var tones := PackedColorArray()
	for along: float in alongs:
		var on: Vector2 = middle + tangent * along
		var beyond: float = maxf(absf(along) - half, 0.0)
		var wander: float = noise.get_noise_2d(on.x * 4.0 + 5.0, on.y * 4.0)
		var joined: bool = is_equal_approx(along, -half) and not before.is_empty() or is_equal_approx(along, half) and not after.is_empty()
		var foot: float = WALL_FOOT + WALL_FOOT_WANDER * wander
		if head:
			foot = rungs[first_rung(rungs, roof)] if joined else roof + 2.0 * WALL_FOOT_WANDER * absf(wander)
		if beyond > 0.0:
			foot = maxf(foot, WALL_CLEAR + WALL_FOOT_WANDER * absf(wander))
		var leans: PackedFloat32Array = wall_leans(noise, on, rungs)
		var lowest: int = first_rung(rungs, foot) if foot >= rungs[1] else 0
		var turn: float = WALL_TURN * smoothstep(0.0, PlaceEnvelope.BROW_PAST, beyond)
		var share: float = clampf(inverse_lerp(-half, half, along), 0.0, 1.0)
		for row: int in range(rows + 1):
			var height: float = foot if row == 0 else maxf(rungs[row], foot)
			var lean: float = leans[maxi(row, lowest)]
			var mitre: float = lean * (TypedRead.num(after, "mitre") * share - TypedRead.num(before, "mitre") * (1.0 - share))
			var at: Vector2 = on + normal * (lean + turn) + tangent * mitre
			lattice.append(Vector3(at.x, floor_y + height, at.y))
			tones.append(wall_tone(noise, on, height))
	var facing := Vector3(-normal.x, 0.0, -normal.y)
	var corners: PackedInt32Array = []
	var sums := PackedVector3Array()
	sums.resize(lattice.size())
	for column: int in range(alongs.size() - 1):
		for row: int in range(rows):
			var a: int = column * (rows + 1) + row
			var b: int = a + rows + 1
			for half_quad: PackedInt32Array in [PackedInt32Array([a, b, b + 1]), PackedInt32Array([a, b + 1, a + 1])]:
				var corner: PackedInt32Array = half_quad
				var cross: Vector3 = (lattice[corner[1]] - lattice[corner[0]]).cross(lattice[corner[2]] - lattice[corner[0]])
				if cross.length_squared() < 1e-8:
					continue
				if cross.dot(facing) > 0.0:
					corner = PackedInt32Array([corner[0], corner[2], corner[1]])
					cross = -cross
				for index: int in corner:
					sums[index] -= cross
					corners.append(index)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	for index: int in corners:
		points.append(lattice[index])
		normals.append(sums[index].normalized())
		colours.append(tones[index])
	if head:
		var down := Vector3(normal.x * JAMB_DEPTH, 0.0, normal.y * JAMB_DEPTH)
		for column: int in range(alongs.size() - 1):
			var a: int = column * (rows + 1)
			var b: int = a + rows + 1
			var low_a := Vector3(lattice[a].x, floor_y + roof, lattice[a].z) + down
			var low_b := Vector3(lattice[b].x, floor_y + roof, lattice[b].z) + down
			for soffit: Array in [[lattice[a], lattice[b], low_b], [lattice[a], low_b, low_a]]:
				var first: Vector3 = soffit[0]
				var second: Vector3 = soffit[1]
				var third: Vector3 = soffit[2]
				var cross: Vector3 = (second - first).cross(third - first)
				if cross.y < 0.0:
					var kept: Vector3 = second
					second = third
					third = kept
					cross = -cross
				points.append_array([first, second, third])
				for corner: int in range(3):
					normals.append(-cross.normalized())
					colours.append(tones[a])
	var ends: Array = [[before, 0, -tangent], [after, (alongs.size() - 1) * (rows + 1), tangent]]
	for end: Array in ends:
		var joint: Dictionary = end[0]
		if joint.is_empty():
			continue
		var reaches: int = first_rung(rungs, minf(TypedRead.num(joint, "roof"), top - 2.0))
		if reaches <= (first_rung(rungs, roof) if head else 0):
			continue
		var first: int = end[1]
		var outward: Vector2 = end[2]
		var deep: Vector2 = PlaceEnvelope.SIDE_NORMALS[TypedRead.int_of(joint, "side")] * JAMB_DEPTH
		var toward: Vector2 = outward if TypedRead.int_of(joint, "side") == side else -normal
		var face := Vector3(toward.x, 0.0, toward.y)
		var back := Vector3(deep.x, 0.0, deep.y)
		for row: int in range(reaches):
			var low: Vector3 = lattice[first + row]
			var high: Vector3 = lattice[first + row + 1]
			var quad: Array[Vector3] = [low, high, high + back, low + back]
			var order: Array[int] = [0, 1, 2, 0, 2, 3]
			if (quad[1] - quad[0]).cross(quad[2] - quad[0]).dot(face) > 0.0:
				order = [0, 2, 1, 0, 3, 2]
			for k: int in order:
				points.append(quad[k])
				normals.append(face)
				colours.append(tones[first + row + (1 if k in [1, 2] else 0)])
	return {"points": points, "normals": normals, "colours": colours}
