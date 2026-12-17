extends SceneTree
## tools/perf_quick.sh's scene runner: one scene for a few seconds, its frame times summed in one `PERFQ` line.
##
##   godot --script res://tools/perf_quick.gd -- --scene=res://scenes/world.tscn [--seconds=20] [--warmup=3]
##
## The first --warmup seconds (loading, the first shaders) are left out of the numbers; then every frame's time is kept
## for --seconds and the run quits. Engine flags given beside it (--print-fps, --gpu-profile) print on their own.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var _scene: String = ""
var _seconds: float = 20.0
var _warmup: float = 3.0
var _started_usec: int = 0
var _frame_ms := PackedFloat32Array()

func _initialize() -> void:
	_scene = HeadlessWorld.argument("scene", "")
	_seconds = float(HeadlessWorld.argument("seconds", "20"))
	_warmup = float(HeadlessWorld.argument("warmup", "3"))
	if not HeadlessWorld.game_compiles(self, "perf_quick"):
		return
	var packed: PackedScene = load(_scene) as PackedScene if not _scene.is_empty() else null
	if packed == null:
		push_error("perf_quick: no scene to run (--scene=res://...tscn): %s" % _scene)
		quit(2)
		return
	root.add_child(packed.instantiate())
	_started_usec = Time.get_ticks_usec()
	print("PERFQ start scene=%s seconds=%.0f warmup=%.0f renderer=%s" % [_scene, _seconds, _warmup,
		RenderingServer.get_current_rendering_method()])

func _process(delta: float) -> bool:
	if _started_usec == 0:
		return false
	var elapsed: float = (Time.get_ticks_usec() - _started_usec) / 1e6
	if elapsed < _warmup:
		return false
	_frame_ms.append(delta * 1000.0)
	if elapsed < _warmup + _seconds:
		return false
	print(summary(_frame_ms))
	return true

## One line: frames, the mean and percentiles of the frame time, frames over 33 and 50 ms.
static func summary(frames: PackedFloat32Array) -> String:
	if frames.is_empty():
		return "PERFQ frames=0"
	var sorted: PackedFloat32Array = frames.duplicate()
	sorted.sort()
	var total: float = 0.0
	var slow: int = 0
	var hitches: int = 0
	for ms: float in sorted:
		total += ms
		slow += 1 if ms > 33.3 else 0
		hitches += 1 if ms > 50.0 else 0
	var at := func(share: float) -> float: return sorted[mini(sorted.size() - 1, int(share * sorted.size()))]
	return "PERFQ frames=%d mean_ms=%.2f fps=%.1f p50_ms=%.2f p95_ms=%.2f p99_ms=%.2f max_ms=%.2f over33=%d over50=%d" % [
		sorted.size(), total / sorted.size(), 1000.0 * sorted.size() / total, at.call(0.5), at.call(0.95), at.call(0.99),
		sorted[sorted.size() - 1], slow, hitches]
