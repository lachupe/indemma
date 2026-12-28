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
var row: int = -1
var packed_plan: bool = false
var key: Array = []
var looks: Dictionary = {}

func deferrable(_plans: RoomPlans) -> bool:
	return row < 0 or not RoomFill.of(catalogue).dressing_ready(row, key)

func compute(_frozen: bool) -> void:
	var ready: ReadyDressing = RoomFill.of(catalogue).dressing(row, key, catalogue) if row >= 0 else null
	packed_plan = ready != null
	if ready != null:
		site.on_dial = ready.on_dial
		looks = ready.looks
		marks = ready.marks
		feature_plan = ready.features if features_on else null
		plan = ready.own
		return
	var made: Dictionary = site.place()
	var own: DressingPlan = made["own"]
	own.lay_out(site.dial, site.on_dial)
	var features: DressingPlan = made.get("features") if features_on else null
	if features != null:
		features.lay_out(site.dial, false)
	marks = DressingStore.marks_of(site)
	feature_plan = features
	plan = own

func usable() -> bool:
	return plan != null

func lay_order() -> int:
	return 2

func budget() -> StringName:
	return &"dress.lay"

func lay(view: MapRoomView, _shift: int) -> int:
	var tone: RoomTone = RoomTone.of_view(view)
	FrameBudget.begin(&"dress.lay.mesh")
	var own_looks: Array = looks.get(DressingStore.OWN, []) if not looks.is_empty() else DressingJob.looks_of(plan, tone, site.deep or site.canopy_tier != Canopy.NONE, ground_tint)
	var feature_looks: Array = [] if feature_plan == null else looks.get(DressingStore.FEATURES, []) if not looks.is_empty() else DressingJob.looks_of(feature_plan, tone, false, ground_tint)
	FrameBudget.end(&"dress.lay.mesh")
	for k: int in plan.rows.size():
		lay_rows(view, plan.rows[k], own_looks[k], "Terrain_", site.on_dial)
	if feature_plan != null:
		for k: int in feature_plan.rows.size():
			lay_rows(view, feature_plan.rows[k], feature_looks[k], FeatureDressing.BATCH_PREFIX, false)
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

static func looks_of(laid: DressingPlan, tone: RoomTone, from_above: bool, tint: Color) -> Array:
	var out: Array = []
	for rows: DressingRows in laid.rows:
		out.append(DressingLook.of(tone, rows.kind, from_above, tint))
	return out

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
	again.row = row
	again.key = key
	return again

func lay_rows(view: MapRoomView, rows: DressingRows, look: Array, prefix: String, dial: bool) -> void:
	var kind: String = rows.kind
	var shown: Mesh = look[DressingLook.SHOWN]
	var material: Material = look[DressingLook.MATERIAL]
	var on: bool = dial and bool(look[DressingLook.PALETTE])
	var count: int = rows.count if on else rows.own
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	instances.use_custom_data = dial
	instances.mesh = shown
	instances.instance_count = count
	var laid: PackedFloat32Array = rows.laid if count == rows.count else rows.laid.slice(0, count * rows.stride)
	if count > 0:
		if packed_plan and view.surfaced and prefix == "Terrain_" and NatureKit.is_plant(kind, site.light):
			laid = laid.duplicate()
			var layout: MapLayout = catalogue.layout
			var ground: Callable = LandPoints.ground_through(layout, Vector3i.ZERO, RectIndex.room_transform(layout, view.id))
			for offset: int in range(0, laid.size(), rows.stride):
				var at := Vector3(laid[offset + 3], laid[offset + 7], laid[offset + 11])
				var height: float = ground.call(at)
				if roundi(height * TileStore.QUANTUM) == roundi(at.y * TileStore.QUANTUM):
					laid[offset + 7] = height
		instances.buffer = laid
	var largest: float = rows.bias if on else rows.own_bias
	var batch: MultiMeshInstance3D = DrawReach.batch(instances, maxf(1.0, largest))
	batch.name = prefix + kind
	batch.material_override = material
	batch.set_meta("decorative", true)
	BatchPoses.keep_rows(batch, laid, rows.stride)
	batch.set_meta(DialRanks.BASE, rows.own)
	if on:
		DialRanks.keep(view, batch, rows.custom, rows.starts, rows.feet)
		if largest < 1.0 and batch.has_meta(DialLevels.FAR) and prefix == "Terrain_" and (NatureKit.is_tree(kind, site.light) or NatureKit.is_plant(kind, site.light)):
			batch.set_meta(DialLevels.PLANT_SCALE, largest)
	if NatureKit.is_rock(kind, site.light):
		batch.set_meta("tones", TerrainPlacing.rock_tone(site.terrain, tone_rng()))
	if NatureKit.is_kit_tree(kind, site.light) and not kind.begins_with("tree_") and not on:
		DrawReach.decor(batch, shown.get_aabb().size.y if shown != null else 0.0)
	if NatureKit.is_tree(kind, site.light):
		DrawReach.tree(batch)
	view.add_child(batch)

func tone_rng() -> RandomNumberGenerator:
	var made := RandomNumberGenerator.new()
	made.seed = (site.key + ":rock-tone").hash()
	return made
