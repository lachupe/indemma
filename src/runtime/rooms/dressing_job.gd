class_name DressingJob
extends PlanJob
const LapSpy_dressing_job = preload("res://tools/lap_spy.gd")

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
var ready: ReadyDressing = null
var key: Array = []

func deferrable(_plans: RoomPlans) -> bool:
	LapSpy_dressing_job.lap("dressing_job:18")
	return row < 0 or not RoomFill.of(catalogue).dressing_ready(row, key)

func compute(_frozen: bool) -> void:
	LapSpy_dressing_job.lap("dressing_job:21")
	ready = RoomFill.of(catalogue).dressing(row, key, catalogue) if row >= 0 else null
	LapSpy_dressing_job.lap("dressing_job:22")
	if ready != null:
		LapSpy_dressing_job.lap("dressing_job:23")
		site.on_dial = ready.on_dial
		LapSpy_dressing_job.lap("dressing_job:24")
		marks = ready.marks
		LapSpy_dressing_job.lap("dressing_job:25")
		feature_plan = ready.features if features_on else null
		LapSpy_dressing_job.lap("dressing_job:26")
		plan = ready.own
		LapSpy_dressing_job.lap("dressing_job:27")
		return
	LapSpy_dressing_job.lap("dressing_job:28")
	var made: Dictionary = site.place()
	LapSpy_dressing_job.lap("dressing_job:29")
	var own: DressingPlan = made["own"]
	LapSpy_dressing_job.lap("dressing_job:30")
	own.lay_out(site.dial, site.on_dial)
	LapSpy_dressing_job.lap("dressing_job:31")
	var features: DressingPlan = made.get("features") if features_on else null
	LapSpy_dressing_job.lap("dressing_job:32")
	if features != null:
		LapSpy_dressing_job.lap("dressing_job:33")
		features.lay_out(site.dial, false)
	LapSpy_dressing_job.lap("dressing_job:34")
	marks = DressingStore.marks_of(site)
	LapSpy_dressing_job.lap("dressing_job:35")
	feature_plan = features
	LapSpy_dressing_job.lap("dressing_job:36")
	plan = own

func usable() -> bool:
	LapSpy_dressing_job.lap("dressing_job:39")
	return plan != null

func lay_order() -> int:
	LapSpy_dressing_job.lap("dressing_job:42")
	return 2

func budget() -> StringName:
	LapSpy_dressing_job.lap("dressing_job:45")
	return &"dress.lay"

func lay(view: MapRoomView, _shift: int) -> int:
	LapSpy_dressing_job.lap("dressing_job:48")
	var tone: RoomTone = RoomTone.of_view(view)
	LapSpy_dressing_job.lap("dressing_job:49")
	FrameBudget.begin(&"dress.lay.mesh")
	LapSpy_dressing_job.lap("dressing_job:50")
	var prepared: bool = ready != null and not ready.looks.is_empty()
	LapSpy_dressing_job.lap("dressing_job:51")
	var own_looks: Array = ready.looks[DressingStore.OWN] if prepared else DressingJob.looks_of(plan, tone, site.deep or site.canopy_tier != Canopy.NONE, ground_tint)
	LapSpy_dressing_job.lap("dressing_job:52")
	var feature_looks: Array = [] if feature_plan == null else ready.looks[DressingStore.FEATURES] if prepared else DressingJob.looks_of(feature_plan, tone, false, ground_tint)
	LapSpy_dressing_job.lap("dressing_job:53")
	FrameBudget.end(&"dress.lay.mesh")
	LapSpy_dressing_job.lap("dressing_job:54")
	for k: int in plan.rows.size():
		LapSpy_dressing_job.lap("dressing_job:55")
		lay_rows(view, plan.rows[k], own_looks[k], "Terrain_", site.on_dial)
	LapSpy_dressing_job.lap("dressing_job:56")
	if feature_plan != null:
		LapSpy_dressing_job.lap("dressing_job:57")
		for k: int in feature_plan.rows.size():
			LapSpy_dressing_job.lap("dressing_job:58")
			lay_rows(view, feature_plan.rows[k], feature_looks[k], FeatureDressing.BATCH_PREFIX, false)
	LapSpy_dressing_job.lap("dressing_job:59")
	mark(view)
	LapSpy_dressing_job.lap("dressing_job:60")
	FrameBudget.begin(&"dress.close")
	LapSpy_dressing_job.lap("dressing_job:61")
	var rng: RandomNumberGenerator = site.closers_rng()
	LapSpy_dressing_job.lap("dressing_job:62")
	if site.canopy_tier != Canopy.NONE:
		LapSpy_dressing_job.lap("dressing_job:63")
		CanopyWood.close(view, rng, catalogue, site.canopy_tier, plan.settled)
	LapSpy_dressing_job.lap("dressing_job:64")
	if site.deep:
		LapSpy_dressing_job.lap("dressing_job:65")
		TerrainDressing.close_canopy(view, rng, patch, catalogue, plan.settled)
		LapSpy_dressing_job.lap("dressing_job:66")
		TerrainDressing.hang_webs(view, rng, plan.settled, int(patch.get("cobwebs", 0)), site.area, site.roads)
		LapSpy_dressing_job.lap("dressing_job:67")
		TerrainDressing.watch_eyes(view, rng, float(patch.get("eyes", 0.0)))
	LapSpy_dressing_job.lap("dressing_job:68")
	FrameBudget.end(&"dress.close")
	LapSpy_dressing_job.lap("dressing_job:69")
	return 0

static func looks_of(laid: DressingPlan, tone: RoomTone, from_above: bool, tint: Color) -> Array:
	LapSpy_dressing_job.lap("dressing_job:72")
	var out: Array = []
	LapSpy_dressing_job.lap("dressing_job:73")
	for rows: DressingRows in laid.rows:
		LapSpy_dressing_job.lap("dressing_job:74")
		out.append(DressingLook.of(tone, rows.kind, from_above, tint))
	LapSpy_dressing_job.lap("dressing_job:75")
	return out

func mark(view: MapRoomView) -> void:
	LapSpy_dressing_job.lap("dressing_job:78")
	view.remove_meta(DialRanks.COUNTED)
	LapSpy_dressing_job.lap("dressing_job:79")
	var counted: Array = DressingStore.poses_of(marks.get("counted", []))
	LapSpy_dressing_job.lap("dressing_job:80")
	if not counted.is_empty():
		LapSpy_dressing_job.lap("dressing_job:81")
		DialRanks.count(view, counted)
	LapSpy_dressing_job.lap("dressing_job:82")
	if int(marks.get("asked", -1)) >= 0:
		LapSpy_dressing_job.lap("dressing_job:83")
		view.set_meta(ForestStand.ASKED, int(marks["asked"]))
		LapSpy_dressing_job.lap("dressing_job:84")
		view.set_meta(ForestStand.STOOD, int(marks.get("stood", 0)))
	LapSpy_dressing_job.lap("dressing_job:85")
	if not features_on:
		LapSpy_dressing_job.lap("dressing_job:86")
		return
	LapSpy_dressing_job.lap("dressing_job:87")
	var drawn: Array = marks.get("drawn", [])
	LapSpy_dressing_job.lap("dressing_job:88")
	if drawn.is_empty():
		LapSpy_dressing_job.lap("dressing_job:89")
		view.remove_meta(FeatureDressing.DRAWN)
	else:
		LapSpy_dressing_job.lap("dressing_job:91")
		view.set_meta(FeatureDressing.DRAWN, drawn)
	LapSpy_dressing_job.lap("dressing_job:92")
	view.set_meta(DialRanks.FIXED, DressingStore.poses_of(marks.get("fixed", [])))

func reset(_kit: Dictionary) -> PlanJob:
	LapSpy_dressing_job.lap("dressing_job:95")
	var again := DressingJob.new()
	LapSpy_dressing_job.lap("dressing_job:96")
	again.site = site
	LapSpy_dressing_job.lap("dressing_job:97")
	again.catalogue = catalogue
	LapSpy_dressing_job.lap("dressing_job:98")
	again.overlay = overlay
	LapSpy_dressing_job.lap("dressing_job:99")
	again.patch = patch
	LapSpy_dressing_job.lap("dressing_job:100")
	again.features_on = features_on
	LapSpy_dressing_job.lap("dressing_job:101")
	again.ground_tint = ground_tint
	LapSpy_dressing_job.lap("dressing_job:102")
	again.row = row
	LapSpy_dressing_job.lap("dressing_job:103")
	again.key = key
	LapSpy_dressing_job.lap("dressing_job:104")
	return again

func lay_rows(view: MapRoomView, rows: DressingRows, look: Array, prefix: String, dial: bool) -> void:
	LapSpy_dressing_job.lap("dressing_job:107")
	var kind: String = rows.kind
	LapSpy_dressing_job.lap("dressing_job:108")
	var shown: Mesh = look[DressingLook.SHOWN]
	LapSpy_dressing_job.lap("dressing_job:109")
	var material: Material = look[DressingLook.MATERIAL]
	LapSpy_dressing_job.lap("dressing_job:110")
	var on: bool = dial and bool(look[DressingLook.PALETTE])
	LapSpy_dressing_job.lap("dressing_job:111")
	var count: int = rows.count if on else rows.own
	LapSpy_dressing_job.lap("dressing_job:112")
	var instances := MultiMesh.new()
	LapSpy_dressing_job.lap("dressing_job:113")
	instances.transform_format = MultiMesh.TRANSFORM_3D
	LapSpy_dressing_job.lap("dressing_job:114")
	instances.use_colors = true
	LapSpy_dressing_job.lap("dressing_job:115")
	instances.use_custom_data = dial
	LapSpy_dressing_job.lap("dressing_job:116")
	instances.mesh = shown
	LapSpy_dressing_job.lap("dressing_job:117")
	instances.instance_count = count
	LapSpy_dressing_job.lap("dressing_job:118")
	var laid: PackedFloat32Array = rows.laid if count == rows.count else rows.laid.slice(0, count * rows.stride)
	LapSpy_dressing_job.lap("dressing_job:119")
	if count > 0:
		LapSpy_dressing_job.lap("dressing_job:120")
		if ready != null and view.surfaced and prefix == "Terrain_" and NatureKit.is_plant(kind, site.light):
			LapSpy_dressing_job.lap("dressing_job:121")
			laid = laid.duplicate()
			LapSpy_dressing_job.lap("dressing_job:122")
			var layout: MapLayout = catalogue.layout
			LapSpy_dressing_job.lap("dressing_job:123")
			var ground: Callable = LandPoints.ground_through(layout, Vector3i.ZERO, RectIndex.room_transform(layout, view.id))
			LapSpy_dressing_job.lap("dressing_job:124")
			for offset: int in range(0, laid.size(), rows.stride):
				LapSpy_dressing_job.lap("dressing_job:125")
				var at := Vector3(laid[offset + 3], laid[offset + 7], laid[offset + 11])
				LapSpy_dressing_job.lap("dressing_job:126")
				var height: float = ground.call(at)
				LapSpy_dressing_job.lap("dressing_job:127")
				if roundi(height * TileStore.QUANTUM) == roundi(at.y * TileStore.QUANTUM):
					LapSpy_dressing_job.lap("dressing_job:128")
					laid[offset + 7] = height
		LapSpy_dressing_job.lap("dressing_job:129")
		instances.buffer = laid
	LapSpy_dressing_job.lap("dressing_job:130")
	var batch: MultiMeshInstance3D = DrawReach.batch(instances, rows.bias if on else rows.own_bias)
	LapSpy_dressing_job.lap("dressing_job:131")
	batch.name = prefix + kind
	LapSpy_dressing_job.lap("dressing_job:132")
	batch.material_override = material
	LapSpy_dressing_job.lap("dressing_job:133")
	batch.set_meta("decorative", true)
	LapSpy_dressing_job.lap("dressing_job:134")
	BatchPoses.keep_rows(batch, laid, rows.stride)
	LapSpy_dressing_job.lap("dressing_job:135")
	batch.set_meta(DialRanks.BASE, rows.own)
	LapSpy_dressing_job.lap("dressing_job:136")
	if on: DialRanks.keep(view, batch, rows.custom, rows.starts, rows.feet)
	LapSpy_dressing_job.lap("dressing_job:137")
	if NatureKit.is_rock(kind, site.light):
		LapSpy_dressing_job.lap("dressing_job:138")
		batch.set_meta("tones", TerrainPlacing.rock_tone(site.terrain, tone_rng()))
	LapSpy_dressing_job.lap("dressing_job:139")
	if NatureKit.is_kit_tree(kind, site.light) and not kind.begins_with("tree_") and not on:
		LapSpy_dressing_job.lap("dressing_job:140")
		DrawReach.decor(batch, shown.get_aabb().size.y if shown != null else 0.0)
	LapSpy_dressing_job.lap("dressing_job:141")
	if NatureKit.is_tree(kind, site.light):
		LapSpy_dressing_job.lap("dressing_job:142")
		DrawReach.tree(batch)
	LapSpy_dressing_job.lap("dressing_job:143")
	view.add_child(batch)

func tone_rng() -> RandomNumberGenerator:
	LapSpy_dressing_job.lap("dressing_job:146")
	var made := RandomNumberGenerator.new()
	LapSpy_dressing_job.lap("dressing_job:147")
	made.seed = (site.key + ":rock-tone").hash()
	LapSpy_dressing_job.lap("dressing_job:148")
	return made
