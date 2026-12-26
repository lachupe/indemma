class_name PipelineCacheSeal
extends RefCounted

const IN_FLIGHT_MS: int = 10000
const QUIET_MS: int = 10000
const SETTLE_MS: int = 1000
const CHUNK_SETTING: String = "rendering/rendering_device/pipeline_cache/save_chunk_size_mb"
const SAVE_NOW_MB: float = 0.000001
const NEVER_MB: float = 1.0e18
const VULKAN_MAGIC: int = 869
const VULKAN_HEADER_BYTES: int = 48

enum Step { IDLE, WAIT, TRIGGERED, SEALED }

var file: String = ""
var trigger: Callable = PipelineCacheSeal.make_pipeline
var grow: Callable = PipelineCacheSeal.make_new_pipeline
var grows: bool = false
var clock_ms: Callable = func() -> int: return Time.get_ticks_msec()
var in_flight_ms: int = IN_FLIGHT_MS
var quiet_ms: int = QUIET_MS
var settle_ms: int = SETTLE_MS
var step: Step = Step.IDLE
var bytes: int = -1
var proves: bool = false
var made: Callable = ShaderWarmup.pipelines_all
var asked_at: int = 0
var _made_at_ask: int = 0
var _begun_ms: int = 0
var _triggered_ms: int = 0
var _changed_ms: int = 0
var _seen: Array = []
var _last: Array = []
var _alone: bool = false
var _asks: int = 0
var _saves: int = 0

static func file_of(folder: String) -> String:
	var adapter: String = RenderingServer.get_video_adapter_name().validate_filename().replace(" ", "_").to_lower()
	return folder.path_join("pipelines.%s.%s.cache" % [RenderingServer.get_current_rendering_method(), adapter])

static func set_chunk(mb: float) -> void:
	ProjectSettings.set_setting(CHUNK_SETTING, mb)

func grew() -> bool:
	return int(made.call()) > asked_at

static func state_of(path: String) -> Array:
	if path.is_empty() or not FileAccess.file_exists(path):
		return [-1, 0]
	var opened := FileAccess.open(path, FileAccess.READ)
	var size: int = opened.get_length() if opened != null else -1
	return [size, FileAccess.get_modified_time(path)]

static func cut_off(path: String) -> bool:
	return not QuitExit.cache_state(path) in [QuitExit.CacheState.MISSING, QuitExit.CacheState.WHOLE]

static func written(path: String) -> bool:
	return QuitExit.cache_state(path) in [QuitExit.CacheState.WHOLE, QuitExit.CacheState.LONG]

static func make_pipeline() -> void:
	_make("void main() {}")

static func make_new_pipeline() -> void:
	var nonce: int = int(Time.get_unix_time_from_system() * 1000.0) & 0xffffffff
	_make("layout(set = 0, binding = 0, std430) buffer Nonce { uint value; };\nvoid main() { value = %du; }" % nonce)

static func _make(body: String) -> void:
	var device: RenderingDevice = RenderingServer.get_rendering_device()
	if device == null:
		return
	var source := RDShaderSource.new()
	source.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	source.source_compute = "#version 450\nlayout(local_size_x = 1) in;\n%s\n" % body
	var spirv: RDShaderSPIRV = device.shader_compile_spirv_from_source(source)
	if spirv == null or not spirv.compile_error_compute.is_empty():
		return
	var shader: RID = device.shader_create_from_spirv(spirv, "PipelineCacheSeal")
	if not shader.is_valid():
		return
	var pipeline: RID = device.compute_pipeline_create(shader)
	if pipeline.is_valid():
		device.free_rid(pipeline)
	device.free_rid(shader)

func begin(path: String) -> void:
	file = path
	bytes = -1
	_alone = false
	_asks = 0
	_saves = 0
	step = Step.WAIT
	_begun_ms = int(clock_ms.call())

func running() -> bool:
	return step == Step.WAIT or step == Step.TRIGGERED

func writing() -> bool:
	if step != Step.TRIGGERED:
		return false
	var now_state: Array = state_of(file)
	return now_state != _seen and (not written(file) or now_state != _last or int(clock_ms.call()) - _changed_ms < settle_ms)

func proven() -> bool:
	return bytes > 0 and (_alone or _saves >= 2)

func _ask(now: int) -> void:
	_seen = state_of(file)
	_last = _seen
	_changed_ms = now
	_made_at_ask = int(made.call())
	var held: float = TypedRead.num_of(ProjectSettings.get_setting(CHUNK_SETTING))
	set_chunk(SAVE_NOW_MB)
	if grows:
		grow.call()
	else:
		trigger.call()
	set_chunk(held)
	_alone = state_of(file) == _seen and not cut_off(file)
	_asks += 1
	_triggered_ms = int(clock_ms.call())
	step = Step.TRIGGERED

func sealed() -> bool:
	return step == Step.SEALED

func tick() -> bool:
	var now: int = int(clock_ms.call())
	if step == Step.WAIT:
		if now - _begun_ms < in_flight_ms:
			return false
		_ask(now)
		return false
	if step != Step.TRIGGERED:
		return step == Step.SEALED
	var now_state: Array = state_of(file)
	if now_state != _last:
		_last = now_state
		_changed_ms = now
		if int(now_state[0]) > 0 and written(file):
			_saves += 1
		return false
	var saved: bool = now_state != _seen and now - _changed_ms >= settle_ms and written(file)
	if not saved and now - maxi(_triggered_ms, _changed_ms) < quiet_ms:
		return false
	if proves and not _alone and _saves < 2 and _asks < 2:
		_ask(now)
		return false
	bytes = int(now_state[0]) if _saves > 0 and written(file) else -1
	step = Step.SEALED
	if bytes > 0:
		asked_at = _made_at_ask
	return true
