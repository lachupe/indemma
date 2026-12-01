extends SceneTree
## How long the land shader's variants take to compile (FIX.572): each variant on a hidden piece, one at a time, the
## way the start's warm-up and LandBake.warm_step() make them: Godot compiles a material's pipelines on the worker
## threads once a piece of it exists, drawn or not. Timed until the worker threads stand still (WorkerClock), or
## CAP_S. Not drawn: with no real inputs the land's shader hangs the GPU (2026-11-20). Needs a real window (the
## headless renderer compiles nothing); with an empty user dir and no Mesa cache for a cold measure:
##
##   XDG_DATA_HOME=<empty dir> MESA_SHADER_CACHE_DISABLE=true tools/godot_slot.sh <godot> --path . \
##     --rendering-method mobile --resolution 640x480 --script tools/land_compile_probe.gd -- [VARIANT...]
##
## VARIANT: LAND_BAKE, LAND_SAMPLED or PLAIN (the shader as it is); all three when none is named. A line per variant:
## the seconds until the workers stood still, the worker CPU seconds spent, the pipelines compiled.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")
## How long a variant is waited for at the most (s); LAND_PROBE_CAP_S in the environment sets it.
var CAP_S: int = int(OS.get_environment("LAND_PROBE_CAP_S")) if OS.has_environment("LAND_PROBE_CAP_S") else 1800
## Still for this long counts as done (a pipeline's compile keeps a worker busy throughout).
const STILL_MS: int = 3000
## Still: the worker threads together ran less than this share of the time.
const IDLE_SHARE: float = 0.08

var _wanted: Array[String] = []
var _index: int = -1
var _piece: MeshInstance3D = null
var _clock := WorkerClock.new()
var _began_ms: int = 0
var _ran0: int = 0
var _pipelines0: int = 0
var _last_ran: int = 0
var _last_at_ms: int = 0
var _still_since_ms: int = -1
var _said_ms: int = 0

func _initialize() -> void:
	_wanted.assign(HeadlessWorld.positional())
	if _wanted.is_empty():
		_wanted = ["LAND_BAKE", "LAND_SAMPLED", "PLAIN"]
	var camera := Camera3D.new()
	root.add_child(camera)
	print("land_compile_probe: %s, %s; worker clocks readable: %s" % [RenderingServer.get_video_adapter_name(),
		RenderingServer.get_current_rendering_method(), _clock.readable()])
	_next()

func _pipelines() -> int:
	var sum: int = 0
	for info: int in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		sum += int(RenderingServer.get_rendering_info(info))
	return sum

func _next() -> void:
	if _piece != null:
		_piece.queue_free()
		_piece = null
	_index += 1
	if _index >= _wanted.size():
		quit(0)
		return
	# VARIANT:DEFINE,DEFINE also defines those (a bisect's switches)
	var parts: PackedStringArray = _wanted[_index].split(":")
	var define: String = parts[0]
	var code: String = LandBakeScript.SHADER.code
	var extra: PackedStringArray = parts[1].split(",") if parts.size() > 1 else PackedStringArray()
	if define != "PLAIN":
		extra.append(define)
	for each: String in extra:
		code = code.replace("shader_type spatial;", "shader_type spatial;\n#define %s" % each)
	if define == "TRIVIAL":
		# the control: what compiling any spatial shader costs on top of the renderer's own
		code = "shader_type spatial;\nvoid fragment() {\n\tALBEDO = vec3(0.5);\n}\n"
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = code
	_piece = MeshInstance3D.new()
	_piece.mesh = PlaneMesh.new()
	_piece.material_override = material
	_piece.visible = false
	_piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_began_ms = Time.get_ticks_msec()
	_ran0 = _clock.ran_usec()
	_last_ran = _ran0
	_last_at_ms = _began_ms
	_pipelines0 = _pipelines()
	_still_since_ms = -1
	_said_ms = _began_ms
	root.add_child(_piece)

func _process(_delta: float) -> bool:
	if _piece == null:
		return false
	var now: int = Time.get_ticks_msec()
	var ran: int = _clock.ran_usec()
	var busy: bool = now > _last_at_ms and float(ran - _last_ran) / 1000.0 / float(now - _last_at_ms) > IDLE_SHARE
	_last_ran = ran
	_last_at_ms = now
	if busy or _still_since_ms < 0:
		_still_since_ms = now if not busy else -1
	if now - _said_ms > 60000:
		_said_ms = now
		print("land_compile_probe: %s still compiling after %d s (%.0f worker CPU s)" % [_wanted[_index],
			(now - _began_ms) / 1000, (ran - _ran0) / 1.0e6])
	var still: bool = _still_since_ms >= 0 and now - _still_since_ms >= STILL_MS
	if still or now - _began_ms > CAP_S * 1000:
		print("land_compile_probe: %s %s after %.1f s (%.1f worker CPU s), %d pipelines compiled" % [_wanted[_index],
			"done" if still else "NOT DONE (cap)", (now - _began_ms - (STILL_MS if still else 0)) / 1000.0,
			(ran - _ran0) / 1.0e6, _pipelines() - _pipelines0])
		if not still:
			# A compile cannot be stopped, and quitting waits for it: the probe ends here, the next variant needs a run
			# of its own.
			OS.kill(OS.get_process_id())
		_next()
	return false
