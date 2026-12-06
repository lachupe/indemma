class_name RenderScale
extends RefCounted

const OWNER_META: StringName = &"render_scale"
const FLOOR: float = 0.5
const GPU_SHARE: float = 0.85
const HEADROOM: float = 0.8
const DOWN_SAMPLES: int = 30
const UP_SAMPLES: int = 120
const LAG_FRAMES: int = 3
const LEAST_GAP_MSEC: int = 3000
const FALLBACK_HZ: float = 60.0
const DYNAMIC_ARGUMENT: String = "--dynamic-scale="

var viewport: Viewport = null
var ceiling: float = 1.0
var dynamic: bool = false
var steps: Array[float] = [1.0]
var step: int = 0
var changes: int = 0
var samples: PackedFloat32Array = []
var ready: Callable = Callable()
var gpu_source: Callable = func() -> int:
	var budget: FrameBudget = FrameBudget.shared()
	return budget.gpu_usec() if budget != null else -1
var clock: Callable = func() -> int: return Time.get_ticks_msec()
var _watching: bool = false
var _lag: int = 0
var _changed_at: int = -LEAST_GAP_MSEC

static func mode_for(method: String, scale: float) -> Viewport.Scaling3DMode:
	if method != "forward_plus" or scale >= 1.0:
		return Viewport.SCALING_3D_MODE_BILINEAR
	return Viewport.SCALING_3D_MODE_FSR

static func _write(target: Viewport, scale: float, method: String) -> void:
	if target == null:
		return
	var running: String = method if not method.is_empty() else RenderingServer.get_current_rendering_method()
	target.scaling_3d_mode = mode_for(running, scale)
	target.scaling_3d_scale = scale

static func owner_of(target: Viewport) -> RenderScale:
	if target == null or not target.has_meta(OWNER_META):
		return null
	var owner: RenderScale = target.get_meta(OWNER_META)
	return owner

static func choose(target: Viewport, scale: float, method: String = "") -> void:
	var owner: RenderScale = owner_of(target)
	if owner != null:
		owner.set_ceiling(scale, method)
		return
	_write(target, scale, method)

static func steps_under(top: float) -> Array[float]:
	var found: Array[float] = [top]
	for each: float in RendererChoice.SCALE_CHOICES:
		if each < top and each >= FLOOR and not is_equal_approx(each, top):
			found.append(each)
	found.sort()
	found.reverse()
	return found

static func median(values: PackedFloat32Array) -> float:
	if values.is_empty():
		return -1.0
	var sorted: PackedFloat32Array = values.duplicate()
	sorted.sort()
	return sorted[sorted.size() >> 1]

static func next_step(at: int, ladder: Array[float], gpu_ms: PackedFloat32Array, budget_ms: float) -> int:
	if ladder.is_empty() or budget_ms <= 0.0:
		return at
	var here: int = clampi(at, 0, ladder.size() - 1)
	var aim: float = budget_ms * GPU_SHARE
	if gpu_ms.size() >= DOWN_SAMPLES and here < ladder.size() - 1:
		if median(gpu_ms.slice(gpu_ms.size() - DOWN_SAMPLES)) > aim:
			return here + 1
	if gpu_ms.size() >= UP_SAMPLES and here > 0:
		var ratio: float = ladder[here - 1] / ladder[here]
		if median(gpu_ms.slice(gpu_ms.size() - UP_SAMPLES)) * ratio * ratio < aim * HEADROOM:
			return here - 1
	return here

static func budget_ms(max_fps: int, refresh_hz: float) -> float:
	if max_fps > 0:
		return 1000.0 / max_fps
	return 1000.0 / (refresh_hz if refresh_hz > 0.0 else FALLBACK_HZ)

static func dynamic_from(arguments: PackedStringArray) -> String:
	for argument: String in arguments:
		if argument.begins_with(DYNAMIC_ARGUMENT):
			var word: String = argument.trim_prefix(DYNAMIC_ARGUMENT)
			if word in ["on", "off"]:
				return word
	return ""

static func dynamic_for_run(arguments: PackedStringArray) -> bool:
	var flagged: String = dynamic_from(arguments)
	return flagged == "on" if not flagged.is_empty() else GraphicsSettings.live_dynamic_scale()

func live() -> float:
	return steps[step]

func watch(tree: SceneTree, is_ready: Callable = Callable()) -> bool:
	unwatch()
	var root: Viewport = tree.root if tree != null else null
	if root == null or owner_of(root) != null:
		return false
	ready = is_ready
	viewport = root
	viewport.set_meta(OWNER_META, self)
	ceiling = viewport.scaling_3d_scale
	steps = steps_under(ceiling)
	step = 0
	RenderingServer.frame_post_draw.connect(on_drawn)
	_watching = true
	return true

func unwatch() -> void:
	if _watching and RenderingServer.frame_post_draw.is_connected(on_drawn):
		RenderingServer.frame_post_draw.disconnect(on_drawn)
	_watching = false
	ready = Callable()
	if viewport != null and is_instance_valid(viewport) and owner_of(viewport) == self:
		viewport.remove_meta(OWNER_META)

func set_ceiling(scale: float, method: String = "") -> void:
	ceiling = scale
	steps = steps_under(scale)
	step = 0
	_restart()
	_write(viewport, scale, method)

func set_dynamic(on: bool) -> void:
	if dynamic == on:
		return
	dynamic = on
	if not on and step != 0:
		step = 0
		_restart()
		_write(viewport, live(), "")
	samples = []

func _restart() -> void:
	samples = []
	_lag = LAG_FRAMES
	_changed_at = int(clock.call())

func drawing() -> bool:
	if viewport == null or viewport.disable_3d:
		return false
	return not ready.is_valid() or bool(ready.call())

func on_drawn() -> void:
	if not dynamic or viewport == null:
		return
	var gpu: int = int(gpu_source.call())
	if _lag > 0:
		_lag -= 1
		return
	if not drawing():
		samples = []
		return
	if gpu <= 0:
		return
	samples.append(gpu / 1000.0)
	if samples.size() > UP_SAMPLES:
		samples = samples.slice(samples.size() - UP_SAMPLES)
	if int(clock.call()) - _changed_at < LEAST_GAP_MSEC:
		return
	var next: int = next_step(step, steps, samples, budget_ms(Engine.max_fps, DisplayServer.screen_get_refresh_rate()))
	if next != step:
		step = next
		changes += 1
		_restart()
		_write(viewport, live(), "")
