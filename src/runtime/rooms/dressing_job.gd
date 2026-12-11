class_name DressingJob
extends PlanJob

const OWN_COLOURS: String = ":own-colours"
const FEATURE_COLOURS: String = ":features-v1"

var facts: RoomDressingFacts = null
var groups: Dictionary[String, Array] = {}
var features: Dictionary[String, Array] = {}
var catalogue: MapCatalogue = null
var patch: Dictionary = {}
var rng: RandomNumberGenerator = null
var tier: StringName = &""
var deep: bool = false
var wood: bool = false
var ground_tint := Color.WHITE
var plan: DressingPlan = null
var feature_plan: DressingPlan = null

func deferrable(_plans: RoomPlans) -> bool:
	return facts.threaded

func compute(_frozen: bool) -> void:
	var made: DressingPlan = DressingPlan.of(facts, groups, OWN_COLOURS, false)
	made.lay_out(facts, false)
	var made_features: DressingPlan = null
	if not features.is_empty():
		made_features = DressingPlan.of(facts, features, FEATURE_COLOURS, true)
		made_features.lay_out(facts, true)
	feature_plan = made_features
	plan = made

func usable() -> bool:
	return plan != null

func lay_order() -> int:
	return 2

func budget() -> StringName:
	return &"dress.lay"

func lay(view: MapRoomView, _shift: int) -> int:
	for rows: DressingRows in plan.rows:
		lay_rows(view, rows, wood, "Terrain_", facts.on_dial)
	if feature_plan != null:
		for rows: DressingRows in feature_plan.rows:
			lay_rows(view, rows, false, FeatureDressing.BATCH_PREFIX, false)
	FrameBudget.begin(&"dress.close")
	if tier != Canopy.NONE: CanopyWood.close(view, rng, catalogue, tier, plan.settled)
	if deep:
		TerrainDressing.close_canopy(view, rng, patch, catalogue, plan.settled)
		TerrainDressing.hang_webs(view, rng, plan.settled, int(patch.get("cobwebs", 0)), facts.area, facts.roads)
		TerrainDressing.watch_eyes(view, rng, float(patch.get("eyes", 0.0)))
	FrameBudget.end(&"dress.close")
	return 0

func reset(_kit: Dictionary) -> PlanJob:
	var again := DressingJob.new()
	again.facts = facts
	again.groups = groups
	again.features = features
	again.catalogue = catalogue
	again.patch = patch
	again.rng = rng
	again.tier = tier
	again.deep = deep
	again.wood = wood
	again.ground_tint = ground_tint
	return again

func lay_rows(view: MapRoomView, rows: DressingRows, from_above: bool, prefix: String, dial: bool) -> void:
	var kind: String = rows.kind
	FrameBudget.begin(&"dress.lay.mesh")
	var mesh: Mesh = TerrainDressing.mesh_for(kind)
	var toned: bool = mesh.get_surface_count() > 1 and not kind in TerrainDressing.GROUND_PIECES
	var crown: bool = kind.begins_with("tree_")
	var shown: Mesh = TerrainDressing.canopy_mesh(view, mesh, from_above) if crown else TerrainDressing.toned_mesh(view, mesh) if toned else mesh
	var material: Material = DressingLook.material_of(view, kind, mesh, toned, crown, from_above, ground_tint)
	var on: bool = dial and DialRanks.palette_drawn(shown, material)
	FrameBudget.end(&"dress.lay.mesh")
	var count: int = rows.count if on else rows.own
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	instances.use_custom_data = dial
	instances.mesh = shown
	instances.instance_count = count
	var laid: PackedFloat32Array = rows.laid if count == rows.count else rows.laid.slice(0, count * rows.stride)
	if count > 0:
		instances.buffer = laid
	var batch := MultiMeshInstance3D.new()
	batch.name = prefix + kind
	batch.multimesh = instances
	batch.material_override = material
	batch.set_meta("decorative", true)
	BatchPoses.keep_rows(batch, laid, rows.stride)
	DrawReach.levels(batch, rows.bias if on else rows.own_bias)
	batch.set_meta(DialRanks.BASE, rows.own)
	if on: DialRanks.keep(view, batch, rows.custom, rows.starts, rows.feet)
	if NatureKit.is_rock(kind):
		batch.set_meta("tones", TerrainDressing.rock_tone(facts.terrain, tone_rng()))
	if NatureKit.is_kit_tree(kind) and not crown and not on:
		DrawReach.decor(batch, shown.get_aabb().size.y if shown != null else 0.0)
	if NatureKit.is_tree(kind):
		DrawReach.tree(batch)
	view.add_child(batch)

func tone_rng() -> RandomNumberGenerator:
	var made := RandomNumberGenerator.new()
	made.seed = (facts.key + ":rock-tone").hash()
	return made
