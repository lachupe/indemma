class_name FeatureWarm
extends Node

signal through(groups: PackedStringArray)

const VIEW_SIZE := Vector2i(64, 64)
const MARK_AFTER_FRAMES: int = 2

var seen: Dictionary[String, bool] = {}

var _view: SubViewport = null
var _groups: PackedStringArray = []
var _wait := CompileWait.new()
var _frames: int = 0
var _started_ms: int = 0
var _asked_since: int = 0


func unseen(groups: PackedStringArray) -> PackedStringArray:
	var found: PackedStringArray = []
	for group: String in groups:
		if not seen.get(group, false):
			found.append(group)
	return found


func see(groups: PackedStringArray) -> void:
	for group: String in groups:
		seen[group] = true


func running() -> bool:
	return _view != null


func groups() -> PackedStringArray:
	return _groups if running() else PackedStringArray()


func elapsed_ms() -> int:
	return Time.get_ticks_msec() - _started_ms if running() else 0


func begin(groups: PackedStringArray, base: Environment) -> void:
	if running():
		return
	ShaderWarmup.report_shader("apply", "requested=%s %s" % [",".join(groups), ShaderWarmup.graphics_context()])
	_groups = groups
	_frames = 0
	_started_ms = Time.get_ticks_msec()
	_asked_since = CompileWait.pipelines_asked()
	_view = SubViewport.new()
	_view.name = "FeatureWarmView"
	_view.size = VIEW_SIZE
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var eye := Camera3D.new()
	eye.cull_mask = 0
	eye.environment = environment_of(base, groups)
	_view.add_child(eye)
	eye.current = true
	var index := 0
	for kind: Dictionary in ShaderWarmup.kinds_of_features(groups):
		index += 1
		ShaderWarmup.report_shader("apply_bind", "index=%d kind=%s" % [index, ShaderWarmup.kind_id(kind)], TypedRead.text(kind, "m"))
		var piece: MeshInstance3D = piece_of(kind)
		if piece != null:
			_view.add_child(piece)
		else:
			ShaderWarmup.report_shader("apply_skipped", "index=%d kind=%s" % [index, ShaderWarmup.kind_id(kind)], TypedRead.text(kind, "m"))
	set_process(true)


static func environment_of(base: Environment, groups: PackedStringArray) -> Environment:
	var made: Environment = base.duplicate() as Environment if base != null else Environment.new()
	if FeatureGroups.NORMAL_ROUGHNESS in groups:
		made.ssao_enabled = true
	if FeatureGroups.SDFGI in groups:
		made.sdfgi_enabled = true
	for clouds: Array in [[FeatureGroups.CLOUDS_FLAT, SkyDome.SHADER], [FeatureGroups.CLOUDS_VOLUMETRIC, SkyDome.VOLUME_SHADER]]:
		if clouds[0] in groups:
			ShaderWarmup.report_shader("sky", "feature=%s id=%s" % [clouds[0], (clouds[1] as Shader).resource_path], (clouds[1] as Shader).resource_path)
			made.sky = Sky.new()
			made.sky.sky_material = MaterialLibrary.shaded(clouds[1])
			made.background_mode = Environment.BG_SKY
	for atmosphere: String in [FeatureGroups.ATMOSPHERE_CLASSIC, FeatureGroups.ATMOSPHERE_ENHANCED]:
		if atmosphere in groups:
			GraphicsSettings.apply_atmosphere(made, atmosphere == FeatureGroups.ATMOSPHERE_ENHANCED)
	return made


static func piece_of(kind: Dictionary) -> MeshInstance3D:
	var path: String = str(kind["m"])
	var shader := load(path) as Shader if path.begins_with("res://") and ResourceLoader.exists(path) else null
	var mesh: ArrayMesh = ShaderWarmup.make_mesh(int(kind["f"]), int(kind["p"]))
	if shader == null or shader.get_mode() != Shader.MODE_SPATIAL or mesh == null:
		return null
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = MaterialLibrary.shaded(shader)
	piece.visible = false
	WarmMaterials.compile_only(piece)
	return piece


func _ready() -> void:
	set_process(running())


func _exit_tree() -> void:
	_wait.finish()


func _process(_delta: float) -> void:
	FrameBudget.begin(&"render.feature_warm")
	process_frame_work()
	FrameBudget.end(&"render.feature_warm")


func process_frame_work() -> void:
	if not running():
		set_process(false)
		return
	_frames += 1
	if _frames == MARK_AFTER_FRAMES:
		_wait.begin(_started_ms, _asked_since, Time.get_ticks_msec(), true, false, false)
		return
	if _frames < MARK_AFTER_FRAMES or not _wait.through():
		return
	ShaderWarmup.report_shader("apply_timeout" if _wait.timed_out else "apply_wait_end", "requested=%s elapsed_ms=%d" % [",".join(_groups), elapsed_ms()])
	see(_groups)
	_view.queue_free()
	_view = null
	set_process(false)
	print("FeatureWarm: %s warm-up ended after %d ms." % [FeatureGroups.words(_groups), Time.get_ticks_msec() - _started_ms])
	through.emit(_groups)
