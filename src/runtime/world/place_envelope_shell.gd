class_name PlaceEnvelopeShell
extends RefCounted
## A vast place whose hollow is a cave shell (FEAT.212): the shell is its rock, floor and dark, and PlaceEnvelope keeps only what lives in the
## air, its mist and its glow. The veils stand on lines the bake laid inside the cavern, and the fire deep in the part that is only seen.

const MazeMistScript = preload("res://src/runtime/world/maze_mist.gd")

## The veils stand this much taller than a rim's: the hall is that much bigger.
const MIST_TALL: float = 2.2
## The mist of a place with a fire in it: lit from within.
const MIST_HOT := Color(0.70, 0.34, 0.25)
const GLOW: float = 3.2
const GLOW_FADE: float = 0.62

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
	return [{"piece": veils, "needs": {"place": ShaderWarmup.UNDERGROUND}}]

## `light` (PlaceEnvelope.glow_of()) moved to a shell's fire: deep in the cavern, its light coming back to the rooms from any of them.
static func lit(light: OmniLight3D, glow: Dictionary) -> OmniLight3D:
	if glow.has("shell_at"):
		light.position = glow["shell_at"]
		light.omni_range = float(glow["shell_range"])
		light.omni_attenuation = GLOW_FADE
		light.set_meta("energy", float(light.get_meta("energy")) * GLOW)
		light.set_meta("whole_place", true)
	return light
