class_name TwoLogBridge
extends RefCounted

## Two medium logs pulled across the water and tied together (FIX.525, 1196 On a Small Bridge: "the tree trunks are still rounded"): two
## barked logs side by side, their tops the walk, lashed with rope at three places; no worn flat top, no rail. Walked as wide as the two logs
## are (WALK): at ObjectBridges.NARROW_WIDTH (3.2) its people stood past the logs' sides, over the water (bridge_placeholders_smoke).
const TWO_LOG_RADIUS: float = 0.55
const WALK: float = 4.0 * TWO_LOG_RADIUS * 0.95
static func build(view: RoomObjectView) -> void:
	view.set_meta(ObjectBridges.WIDTH_META, WALK)
	var bark: Material = bark_material()
	var shades: Array[Material] = []
	if bark != null:
		shades.assign([bark, bark])
	else:
		shades.assign([Palette.shade(null, Color(0.36, 0.28, 0.19), Palette.SATURATION, 0.0, Palette.DETAIL_ROCK),
			Palette.shade(null, Color(0.31, 0.25, 0.17), Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)])
	var hemp: StandardMaterial3D = view.material(Color(0.55, 0.47, 0.32))
	var length: float = ObjectBridges.DECK_LENGTH + 1.6
	for k: int in range(2):
		var z: float = (k - 0.5) * 2.0 * TWO_LOG_RADIUS * 0.95
		var log: MeshInstance3D = view.cylinder(Vector3(0.15 * (k - 0.5), -TWO_LOG_RADIUS + 0.02, z), TWO_LOG_RADIUS - 0.04 * k, length, shades[k])
		log.rotation.z = PI / 2
	# The rope round both logs at each lashing: a band over their tops and one under, and a wrap down each outer side.
	for x: float in [-6.0, 0.4, 6.2]:
		for y: float in [-0.03, -2.0 * TWO_LOG_RADIUS + 0.05]:
			var band: MeshInstance3D = view.cylinder(Vector3(x, y, 0.0), 0.04, 4.0 * TWO_LOG_RADIUS - 0.1, hemp)
			band.rotation.x = PI / 2
		for z: float in [-2.0 * TWO_LOG_RADIUS + 0.01, 2.0 * TWO_LOG_RADIUS - 0.01]:
			view.cylinder(Vector3(x, -TWO_LOG_RADIUS + 0.02, z), 0.04, 2.0 * TWO_LOG_RADIUS - 0.1, hemp)

## The bark of the fallen log model (data/props/imported_pieces.json `m1121_log_fallen`, read by its file through KitLoad: the bodies'
## layer reads no room kit), its texture repeated along the logs' length; null where the model is not installed (the plain shades then).
const BARK_MODEL: String = "res://assets/props/meshy-models-1121/Log_Fallen_Small.glb"
static func bark_material() -> Material:
	if not ResourceLoader.exists(BARK_MODEL):
		return null
	var scene: PackedScene = KitLoad.scene(BARK_MODEL)     # (the loader keeps it: a few bridges ask)
	if scene == null:
		return null
	var root: Node = scene.instantiate()
	var bark: Material = null
	for found: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (found as MeshInstance3D).mesh
		if mesh != null and mesh.get_surface_count() > 0 and mesh.surface_get_material(0) != null:
			bark = mesh.surface_get_material(0).duplicate()
			if bark is BaseMaterial3D:
				(bark as BaseMaterial3D).uv1_scale = Vector3(3.0, 6.0, 1.0)
			break
	root.free()
	return bark
