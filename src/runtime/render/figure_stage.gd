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
var _making: BodyMaking
var _look: Dictionary = {}
var _stood: Callable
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


func stand(look: Dictionary, stood: Callable) -> void:
	_drop_coming()
	_look = look
	_stood = stood
	_making = BodyMaking.new(ModelTextures.resolve(str(look["model"]), true), self, true)
	set_process(true)


func present(figure: Node3D) -> void:
	_drop_coming()
	coming = figure
	figure.visible = false
	add_child(figure)
	_bind_frames = BIND_FRAMES
	_since_ms = Time.get_ticks_msec()
	_asked_since = CompileWait.pipelines_asked()
	set_process(true)


func clear() -> void:
	_drop_coming()
	if is_instance_valid(shown):
		shown.queue_free()
	shown = null
	set_process(false)


func waiting() -> bool:
	return coming != null or _making != null


func _process(_delta: float) -> void:
	FrameBudget.begin(&"render.figure_stage")
	_step()
	FrameBudget.end(&"render.figure_stage")


func _enter_tree() -> void:
	if _making != null:
		_making = BodyMaking.new(_making.path, self, true)


func _exit_tree() -> void:
	if _making != null:
		_making.drop()


func _drop_making() -> void:
	if _making != null:
		_making.drop()
	_making = null


func _drop_coming() -> void:
	_drop_making()
	_wait.finish()
	if is_instance_valid(coming):
		coming.queue_free()
	coming = null


func _make() -> void:
	_making.step()
	if not _making.ended():
		return
	var figure := EntityView.new()
	figure.high_quality_preview = true
	figure.made = _making.take()
	if figure.made == null:
		push_warning("FigureStage: no body could be made in steps from %s; its figure is built at once" % _making.path)
	_making = null
	present(figure)
	figure.configure_creature(_look, "")
	_stood.call(figure)


func _step() -> void:
	if _making != null:
		_make()
		return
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
