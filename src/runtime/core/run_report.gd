extends RefCounted

const KEEP: int = 12
const LIMIT: int = 16 * 1024
const METRICS: Array[String] = ["frame", "frame_usec", "work_usec", "gpu_usec", "held_usec", "owners_usec",
	"cap_usec", "ran_usec", "queued_usec", "blocked_usec", "nodes", "memory"]
const PHASES: Array[String] = ["before", "nodes", "after", "draw", "other"]

var count: int = 0
var elapsed_usec: int = 0
var over_33ms: int = 0
var over_50ms: int = 0
var over_100ms: int = 0
var slowest: Array[Dictionary] = []

func observe(frame: Dictionary) -> void:
	var duration: int = frame["frame_usec"]
	count += 1
	elapsed_usec += duration
	over_33ms += int(duration > 33000)
	over_50ms += int(duration > 50000)
	over_100ms += int(duration > 100000)
	if slowest.size() == KEEP and duration <= TypedRead.int_of(slowest[-1], "frame_usec"):
		return
	var sample: Dictionary = {}
	for key: String in METRICS:
		if frame.has(key):
			sample[key] = TypedRead.int_of(frame, key)
	var phases: Dictionary = frame.get("phases", {})
	for phase: String in PHASES:
		if phases.has(phase):
			sample[phase + "_usec"] = TypedRead.int_of(phases, phase)
	var index: int = 0
	while index < slowest.size() and TypedRead.int_of(slowest[index], "frame_usec") >= duration:
		index += 1
	slowest.insert(index, sample)
	if slowest.size() > KEEP:
		slowest.pop_back()

func record(view: Viewport, client: String, world: String, telemetry_bytes: int = 0) -> Dictionary:
	var id: String = Crypto.new().generate_random_bytes(16).hex_encode()
	var created: String = Time.get_datetime_string_from_system(true) + "Z"
	var system: Dictionary = SystemReport.collect({"client": client, "world_pack": world})
	var settings: Dictionary = {"max_fps": Engine.max_fps, "vsync": DisplayServer.window_get_vsync_mode(),
		"render_scale": view.scaling_3d_scale, "scaling_mode": view.scaling_3d_mode, "msaa": view.msaa_3d,
		"screen_space_aa": view.screen_space_aa, "taa": view.use_taa}
	var summary: Dictionary = {"frames": count, "elapsed_usec": elapsed_usec, "over_33ms": over_33ms,
		"over_50ms": over_50ms, "over_100ms": over_100ms,
		"average_fps": snappedf(count * 1000000.0 / elapsed_usec, 0.01) if elapsed_usec > 0 else 0.0}
	var payload: Dictionary = {"schema_version": 1, "kind": "run_report", "request_id": id, "created_at": created,
		"description": "Performance report for this run", "system": system, "settings": settings,
		"summary": summary, "slowest": slowest.duplicate(true)}
	if telemetry_bytes > 0:
		payload["telemetry"] = {"format": "gzip", "bytes": telemetry_bytes}
	if JSON.stringify(payload).to_utf8_buffer().size() > LIMIT:
		TypedRead.dict_of(system["graphics"]).erase("limits")
	if id.length() != 32 or JSON.stringify(payload).to_utf8_buffer().size() > LIMIT:
		return {}
	return {"id": id, "kind": "request", "created_at": created, "character": "", "client_version": client,
		"world_key": world, "map_sha256": "", "payload": payload}
