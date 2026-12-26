extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const KINDS: Array[int] = [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS,
	RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
	RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]
const FEATURES: PackedStringArray = ["none", "ssao", "ssr", "ssil", "sdfgi", "glow", "volumetric_fog", "msaa2", "msaa4",
	"taa", "fxaa", "smaa", "debanding", "shadow_atlas_16", "shadows_off", "sun_shadow"]

var label: String = "run"
var environment: Environment
var sun: DirectionalLight3D
var omni: OmniLight3D


func _initialize() -> void:
	call_deferred("run")


func counts() -> PackedInt32Array:
	var now: PackedInt32Array = []
	for kind: int in KINDS:
		now.append(RenderingServer.get_rendering_info(kind))
	return now


func settle(phase: String, quiet: int, most: int) -> void:
	var start: PackedInt32Array = counts()
	var last: PackedInt32Array = start
	var still: int = 0
	var frames: int = 0
	var worst: float = 0.0
	var began: int = Time.get_ticks_msec()
	var stamp: int = Time.get_ticks_usec()
	while still < quiet and frames < most:
		await process_frame
		frames += 1
		var now: int = Time.get_ticks_usec()
		worst = maxf(worst, (now - stamp) / 1000.0)
		stamp = now
		var seen: PackedInt32Array = counts()
		still = 0 if seen != last else still + 1
		last = seen
	var end: PackedInt32Array = counts()
	print("PHASE %s %s frames=%d ms=%d worst_ms=%.1f canvas=+%d mesh=+%d surface=+%d draw=+%d specialization=+%d" % [label,
		phase, frames, Time.get_ticks_msec() - began, worst, end[0] - start[0], end[1] - start[1], end[2] - start[2],
		end[3] - start[3], end[4] - start[4]])


func toggle(feature: String, on: bool) -> void:
	var view: Viewport = root
	match feature:
		"ssao":
			environment.ssao_enabled = on
		"ssr":
			environment.ssr_enabled = on
		"ssil":
			environment.ssil_enabled = on
		"sdfgi":
			environment.sdfgi_enabled = on
		"glow":
			environment.glow_enabled = on
		"volumetric_fog":
			environment.volumetric_fog_enabled = on
		"msaa2":
			view.msaa_3d = Viewport.MSAA_2X if on else Viewport.MSAA_DISABLED
		"msaa4":
			view.msaa_3d = Viewport.MSAA_4X if on else Viewport.MSAA_DISABLED
		"taa":
			view.use_taa = on
		"fxaa":
			view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if on else Viewport.SCREEN_SPACE_AA_DISABLED
		"smaa":
			view.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if on else Viewport.SCREEN_SPACE_AA_DISABLED
		"debanding":
			view.use_debanding = on
		"shadow_atlas_16":
			view.positional_shadow_atlas_16_bits = not on
		"shadows_off":
			sun.shadow_enabled = not on
			omni.shadow_enabled = not on
		"sun_shadow":
			sun.shadow_enabled = on


func seen_by_view(feature: String, blind: bool = false) -> void:
	var view := SubViewport.new()
	view.size = GraphicsSettings.glow_fit(Vector2i(128, 128), view.scaling_3d_scale)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var eye := Camera3D.new()
	var own := environment.duplicate() as Environment
	match feature:
		"ssao":
			own.ssao_enabled = true
		"ssr":
			own.ssr_enabled = true
		"ssil":
			own.ssil_enabled = true
		"sdfgi":
			own.sdfgi_enabled = true
	eye.environment = own
	if blind:
		eye.cull_mask = 0
	view.add_child(eye)
	eye.look_at_from_position(Vector3(0.0, 14.0, 24.0), Vector3.ZERO, Vector3.UP)
	eye.current = true


func pieces(world: Node3D, materials: Array[Material], offset: float) -> void:
	var box := BoxMesh.new()
	var index: int = 0
	for material: Material in materials:
		var single := MeshInstance3D.new()
		single.mesh = box
		single.material_override = material
		single.position = Vector3(float(index % 12) * 1.5 - 8.0, 0.0, float(index / 12) * 1.5 - 6.0 + offset)
		world.add_child(single)
		index += 1


func run() -> void:
	label = HeadlessWorld.argument("label", "run")
	var feature: String = HeadlessWorld.argument("feature", "none")
	var at: String = HeadlessWorld.argument("at", "play")
	var at_start: bool = at == "start"
	create_timer(float(HeadlessWorld.argument("limit", "600"))).timeout.connect(func() -> void: quit(2))
	if not FEATURES.has(feature):
		print("CHECK %s unknown feature %s; known: %s" % [label, feature, ", ".join(FEATURES)])
		quit(1)
		return
	print("ENV %s method=%s adapter=%s feature=%s at=%s" % [label, RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_name().replace(" ", "_"), feature, at])
	var world := Node3D.new()
	root.add_child(world)
	var holder := WorldEnvironment.new()
	environment = Environment.new()
	holder.environment = environment
	world.add_child(holder)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	world.add_child(sun)
	omni = OmniLight3D.new()
	omni.shadow_enabled = true
	omni.position = Vector3(0.0, 3.0, 0.0)
	world.add_child(omni)
	var camera := Camera3D.new()
	camera.far = 200.0
	world.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 14.0, 24.0), Vector3.ZERO, Vector3.UP)
	camera.current = true
	if feature == "sun_shadow":
		omni.shadow_enabled = false
		sun.shadow_enabled = false
	if at_start or at == "play_off":
		toggle(feature, true)
	if at == "view":
		seen_by_view(feature)
	await settle("empty", 30, 600)
	var materials: Array[Material] = WarmMaterials.made(ShaderCatalogue.spatial())
	materials.append(MaterialLibrary.standard(Color(0.6, 0.6, 0.6), 0.85))
	pieces(world, materials, 0.0)
	await settle("pieces", 60, 20000)
	if at == "late_view" or at == "late_blind":
		seen_by_view(feature, at == "late_blind")
		await settle("late_view", 60, 20000)
	if at == "feature_warm":
		var warm := FeatureWarm.new()
		root.add_child(warm)
		var groups: PackedStringArray = FeatureGroups.groups_of({feature: true})
		var began: int = Time.get_ticks_msec()
		warm.begin(groups, environment)
		var worst: float = 0.0
		var stamp: int = Time.get_ticks_usec()
		while warm.running():
			await process_frame
			var now: int = Time.get_ticks_usec()
			worst = maxf(worst, (now - stamp) / 1000.0)
			stamp = now
		print("PHASE %s feature_warm ms=%d worst_ms=%.1f" % [label, Time.get_ticks_msec() - began, worst])
	if at == "play_off":
		toggle(feature, false)
		await settle("feature_off_first", 60, 20000)
	if not at_start:
		toggle(feature, true)
		await settle("feature_on", 60, 20000)
		toggle(feature, false)
		await settle("feature_off", 60, 20000)
		toggle(feature, true)
		await settle("feature_again", 60, 20000)
	var fresh: Array[Material] = []
	for material: Material in materials:
		fresh.append(material.duplicate())
	pieces(world, fresh, 20.0)
	await settle("new_pieces", 60, 20000)
	var total: PackedInt32Array = counts()
	print("CHECK %s feature=%s at=%s total canvas=%d mesh=%d surface=%d draw=%d specialization=%d" % [label, feature, at, total[0], total[1], total[2], total[3], total[4]])
	quit(0)
