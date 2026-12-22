class_name WarmPlayCount
extends RefCounted

const KINDS: Dictionary[String, int] = {
	"canvas": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS,
	"surface": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
	"draw": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW}
const RED: Array[String] = ["draw", "surface"]
const PIECE_FRAMES: int = 3

var running: bool = false
var counts: Dictionary[String, int] = {"draw": 0, "draw_long": 0, "surface": 0, "surface_long": 0, "canvas": 0}
var worst_ms: Dictionary[String, float] = {"draw": 0.0, "surface": 0.0}
var _seen: Dictionary[String, int] = {}


func start() -> void:
	if running:
		return
	running = true
	for kind: String in KINDS:
		_seen[kind] = RenderingServer.get_rendering_info(KINDS[kind])


func read() -> Dictionary[String, int]:
	var rose: Dictionary[String, int] = {}
	for kind: String in KINDS:
		var now: int = RenderingServer.get_rendering_info(KINDS[kind])
		var before: int = _seen.get(kind, now)
		rose[kind] = now - before
		_seen[kind] = now
	return rose


static func is_long(frame_ms: float) -> bool:
	return frame_ms * 1000.0 >= FrameBudget.LONG_FRAME_USEC


static func explained_by(warming: bool, frame: int, piece_frame: int) -> bool:
	return warming or frame - piece_frame <= PIECE_FRAMES


static func escapes_of(rose: Dictionary[String, int], explained: bool, frame_ms: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for kind: String in RED:
		var count: int = rose.get(kind, 0)
		if count <= 0 or (kind == "surface" and explained):
			continue
		found.append({"kind": kind, "count": count, "long": is_long(frame_ms)})
	return found


static func line_of(escape: Dictionary, frame_ms: float, so_far: int) -> String:
	var kind: String = escape["kind"]
	var long: bool = escape["long"]
	var count: int = escape["count"]
	return "Shader warm-up: %s pipelines compiled in play: %d in a %.0f ms frame (%s; %d this run)." % [kind.to_upper(), count,
		frame_ms, "a freeze" if long else "a warn", so_far]


func count_rise(rose: Dictionary[String, int], explained: bool, frame_ms: float) -> PackedStringArray:
	var lines: PackedStringArray = []
	var canvas: int = rose.get("canvas", 0)
	if canvas > 0:
		counts["canvas"] += canvas
		FrameBudget.tally(&"play_canvas", counts["canvas"])
	for escape: Dictionary in escapes_of(rose, explained, frame_ms):
		var kind: String = escape["kind"]
		var count: int = escape["count"]
		counts[kind] += count
		if escape["long"]:
			counts[kind + "_long"] += count
		worst_ms[kind] = maxf(worst_ms[kind], frame_ms)
		lines.append(line_of(escape, frame_ms, counts[kind]))
		print(lines[lines.size() - 1])
		FrameBudget.tally(StringName("play_" + kind), counts[kind])
	return lines


func words() -> String:
	return "draw=%d draw_long=%d draw_ms=%.0f surface=%d surface_long=%d surface_ms=%.0f canvas=%d" % [counts["draw"], counts["draw_long"],
		worst_ms["draw"], counts["surface"], counts["surface_long"], worst_ms["surface"], counts["canvas"]]
