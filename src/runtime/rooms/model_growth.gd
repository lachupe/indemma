class_name ModelGrowth
extends RefCounted
const LapSpy_model_growth = preload("res://tools/lap_spy.gd")

const GROWTH_STEMS: Array[String] = ["m1121_barrier_thorn_hedge", "m1121_barrier_undergrowth"]
const GROWTH_BRAMBLE: String = "m1121_barrier_bramble"
const GROWTH_LOG: String = "m1121_log_fallen"
const WALL_SHARE: float = 0.65
const WALL_TALL := Vector2(2.2, 3.2)
const BRAMBLE_RISE: float = 1.3
const BRAMBLE_TALL := Vector2(1.2, 2.2)
const WALL_TURN: float = 0.35

static func add_growth(site: BorderSite) -> void:
	LapSpy_model_growth.lap("model_growth:14")
	for model: String in GROWTH_STEMS + [GROWTH_BRAMBLE, GROWTH_LOG]:
		LapSpy_model_growth.lap("model_growth:15")
		if NatureKit.has(model):
			LapSpy_model_growth.lap("model_growth:16")
			site.meshes["model:" + model] = NatureMeshes.mesh(model)

static func growth_mesh(site: BorderSite, layer: String, pick: float) -> Mesh:
	LapSpy_model_growth.lap("model_growth:19")
	match layer:
		"stem", "snag":
			LapSpy_model_growth.lap("model_growth:21")
			return site.mesh("model:" + GROWTH_STEMS[int(pick * 997.0) % GROWTH_STEMS.size()])
		"bramble":
			LapSpy_model_growth.lap("model_growth:23")
			return site.mesh("model:" + GROWTH_BRAMBLE)
		"log":
			LapSpy_model_growth.lap("model_growth:25")
			return site.mesh("model:" + GROWTH_LOG)
	LapSpy_model_growth.lap("model_growth:26")
	return null

static func growth_basis(model: Mesh, layer: String, size: float, pick: float, line_turn: float, dir: Vector3) -> Basis:
	LapSpy_model_growth.lap("model_growth:29")
	var box: AABB = model.get_aabb()
	LapSpy_model_growth.lap("model_growth:30")
	var crosswise: float = PI * 0.5 if box.size.z > box.size.x else 0.0
	LapSpy_model_growth.lap("model_growth:31")
	if layer == "log":
		LapSpy_model_growth.lap("model_growth:32")
		return Basis(Vector3.UP, atan2(-dir.z, dir.x) + crosswise).scaled(Vector3.ONE * size / maxf(maxf(box.size.x, box.size.z), 0.01))
	LapSpy_model_growth.lap("model_growth:33")
	var tall: float = clampf(size * BRAMBLE_RISE, BRAMBLE_TALL.x, BRAMBLE_TALL.y) if layer == "bramble" \
		else clampf(size * WALL_SHARE, WALL_TALL.x, WALL_TALL.y)
	LapSpy_model_growth.lap("model_growth:35")
	var wobble: float = (pick - 0.5) * 2.0 * WALL_TURN + (PI if fmod(pick * 7.0, 1.0) < 0.5 else 0.0)
	LapSpy_model_growth.lap("model_growth:36")
	return Basis(Vector3.UP, line_turn + wobble + crosswise).scaled(Vector3.ONE * tall / maxf(box.size.y, 0.01))
