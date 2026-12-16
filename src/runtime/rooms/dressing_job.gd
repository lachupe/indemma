class_name DressingJob
extends PlanJob

var site: DressingSite = null
var catalogue: MapCatalogue = null
var overlay: MapOverlay = null
var patch: Dictionary = {}
var features_on: bool = false
var ground_tint := Color.WHITE
var plan: DressingPlan = null
var feature_plan: DressingPlan = null
var marks: Dictionary = {}
var stored: bool = false

func deferrable(_plans: RoomPlans) -> bool:
	return true

func compute(_frozen: bool) -> void:
	GraphicsWords.with_kit(site.light, made_here)

func made_here() -> void:
	var made: Dictionary = RoomTiles.dressing_of(catalogue, site.id, site.kit_word(), overlay, DiscoveryPolicy.of(catalogue))
	stored = not made.is_empty()
	if not stored:
		made = site.place()
		made["marks"] = DressingStore.marks_of(site)
	var own: DressingPlan = made["own"]
	own.lay_out(site.dial, site.on_dial)
	var features: DressingPlan = made.get("features") if features_on else null
	if features != null:
		features.lay_out(site.dial, false)
	marks = made["marks"]
	feature_plan = features
	plan = own

func usable() -> bool:
	return plan != null

func lay_order() -> int:
	return 2

func budget() -> StringName:
	return &"dress.lay"

func lay(view: MapRoomView, _shift: int) -> int:
	var from_above: bool = site.deep or site.canopy_tier != Canopy.NONE
	for rows: DressingRows in plan.rows:
		lay_rows(view, rows, from_above, "Terrain_", site.on_dial)
	if feature_plan != null:
		for rows: DressingRows in feature_plan.rows:
			lay_rows(view, rows, false, FeatureDressing.BATCH_PREFIX, false)
	mark(view)
	FrameBudget.begin(&"dress.close")
	var rng: RandomNumberGenerator = site.closers_rng()
	if site.canopy_tier != Canopy.NONE:
		CanopyWood.close(view, rng, catalogue, site.canopy_tier, plan.settled)
	if site.deep:
		TerrainDressing.close_canopy(view, rng, patch, catalogue, plan.settled)
		TerrainDressing.hang_webs(view, rng, plan.settled, int(patch.get("cobwebs", 0)), site.area, site.roads)
		TerrainDressing.watch_eyes(view, rng, float(patch.get("eyes", 0.0)))
	FrameBudget.end(&"dress.close")
	return 0

func mark(view: MapRoomView) -> void:
	view.remove_meta(DialRanks.COUNTED)
	var counted: Array = DressingStore.poses_of(marks.get("counted", []))
	if not counted.is_empty():
		DialRanks.count(view, counted)
	if int(marks.get("asked", -1)) >= 0:
		view.set_meta(ForestStand.ASKED, int(marks["asked"]))
		view.set_meta(ForestStand.STOOD, int(marks.get("stood", 0)))
	if not features_on:
		return
	var drawn: Array = marks.get("drawn", [])
	if drawn.is_empty():
		view.remove_meta(FeatureDressing.DRAWN)
	else:
		view.set_meta(FeatureDressing.DRAWN, drawn)
	view.set_meta(DialRanks.FIXED, DressingStore.poses_of(marks.get("fixed", [])))

func reset(_kit: Dictionary) -> PlanJob:
	var again := DressingJob.new()
	again.site = site
	again.catalogue = catalogue
	again.overlay = overlay
	again.patch = patch
	again.features_on = features_on
	again.ground_tint = ground_tint
	return again

func lay_rows(view: MapRoomView, rows: DressingRows, from_above: bool, prefix: String, dial: bool) -> void:
	var kind: String = rows.kind
	FrameBudget.begin(&"dress.lay.mesh")
	var mesh: Mesh = TerrainDressing.mesh_for(kind)
	var toned: bool = mesh.get_surface_count() > 1 and not kind in TerrainPlacing.GROUND_PIECES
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
		batch.set_meta("tones", TerrainPlacing.rock_tone(site.terrain, tone_rng()))
	if NatureKit.is_kit_tree(kind) and not crown and not on:
		DrawReach.decor(batch, shown.get_aabb().size.y if shown != null else 0.0)
	if NatureKit.is_tree(kind):
		DrawReach.tree(batch)
	view.add_child(batch)

func tone_rng() -> RandomNumberGenerator:
	var made := RandomNumberGenerator.new()
	made.seed = (site.key + ":rock-tone").hash()
	return made
