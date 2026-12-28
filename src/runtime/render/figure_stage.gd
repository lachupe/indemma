class_name FigureStage
extends SubViewport

signal presented(figure: Node3D)

const BIND_FRAMES: int = 2

var camera := Camera3D.new()
var light := DirectionalLight3D.new()
var environment := Environment.new()
var shown: Node3D = null
var coming: Node3D = null

var _wait := CompileWait.new()
var _bind_frames: int = 0
var _since_ms: int = 0
var _asked_since: int = 0


func _init() -> void:
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_DISABLED
	scaling_3d_scale = 1.0
	render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(camera)
	add_child(light)
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	set_process(false)


func lit(turn: Vector3, energy: float, ambient: Color, ambient_energy: float) -> void:
	light.rotation = turn
	light.light_energy = energy
	environment.ambient_light_color = ambient
	environment.ambient_light_energy = ambient_energy


func present(figure: Node3D) -> void:
	if coming != null:
		coming.queue_free()
	_wait.finish()
	coming = figure
	figure.visible = false
	add_child(figure)
	_bind_frames = BIND_FRAMES
	_since_ms = Time.get_ticks_msec()
	_asked_since = CompileWait.pipelines_asked()
	set_process(true)


func clear() -> void:
	_wait.finish()
	for figure: Variant in [shown, coming]:
		if is_instance_valid(figure):
			(figure as Node3D).queue_free()
	shown = null
	coming = null
	set_process(false)


func waiting() -> bool:
	return coming != null


func _process(_delta: float) -> void:
	FrameBudget.begin(&"render.figure_stage")
	_step()
	FrameBudget.end(&"render.figure_stage")


func _step() -> void:
	if coming == null or not is_instance_valid(coming):
		coming = null
		set_process(false)
		return
	if _bind_frames > 0:
		_bind_frames -= 1
		return
	if not _wait.begun():
		var asked: bool = CompileWait.pipelines_asked() > _asked_since
		var proof: CompileWait.Proof = CompileWait.Proof.STILL if asked else CompileWait.Proof.ONE_ROUND
		_wait.begin(_since_ms, _asked_since, Time.get_ticks_msec(), asked, false, proof)
		return
	if _wait.through():
		_reveal()


func _reveal() -> void:
	if shown != null and is_instance_valid(shown):
		shown.queue_free()
	shown = coming
	coming = null
	shown.visible = true
	set_process(false)
	presented.emit(shown)
