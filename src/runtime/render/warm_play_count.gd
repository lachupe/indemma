class_name WarmPlayCount
extends RefCounted

const KINDS: Dictionary[String, int] = {
	"canvas": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS,
	"surface": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
	"draw": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
	"mesh": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
	"specialization": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION}
const COUNTED_ONLY: Array[String] = ["canvas", "mesh", "specialization"]
const PREFIX: String = "SHADER phase=play_compile"
const NAMED_MOST: int = 8
const RED: Array[String] = ["draw", "surface"]

var running: bool = false
var counts: Dictionary[String, int] = {"draw": 0, "draw_long": 0, "surface": 0, "surface_long": 0, "canvas": 0,
	"mesh": 0, "specialization": 0}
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


static func is_long(frame_ms: float, long_usec: int) -> bool:
	return frame_ms * 1000.0 > long_usec


static func explained_by(warming: bool) -> bool:
	return warming


static func escapes_of(rose: Dictionary[String, int], explained: bool, frame_ms: float, long_usec: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for kind: String in RED:
		var count: int = rose.get(kind, 0)
		if count <= 0 or (kind == "surface" and explained):
			continue
		found.append({"kind": kind, "count": count, "long": is_long(frame_ms, long_usec)})
	return found


static func line_of(escape: Dictionary, frame_ms: float, so_far: int) -> String:
	var kind: String = escape["kind"]
	var long: bool = escape["long"]
	var count: int = escape["count"]
	return "Shader warm-up: %s pipelines compiled in play: %d in a %.0f ms frame (%s; %d this run)." % [kind.to_upper(), count,
		frame_ms, "a freeze" if long else "a warn", so_far]


func count_rise(rose: Dictionary[String, int], explained: bool, frame_ms: float, long_usec: int) -> PackedStringArray:
	var lines: PackedStringArray = []
	for source: String in COUNTED_ONLY:
		var asked: int = rose.get(source, 0)
		if asked > 0:
			counts[source] += asked
			FrameBudget.tally(StringName("play_" + source), counts[source])
	for escape: Dictionary in escapes_of(rose, explained, frame_ms, long_usec):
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
	return "draw=%d draw_long=%d draw_ms=%.0f surface=%d surface_long=%d surface_ms=%.0f canvas=%d mesh=%d specialization=%d running=%d" % [counts["draw"],
		counts["draw_long"], worst_ms["draw"], counts["surface"], counts["surface_long"], worst_ms["surface"], counts["canvas"],
		counts["mesh"], counts["specialization"], int(running)]


static func rose_any(rose: Dictionary[String, int]) -> bool:
	for source: String in rose:
		if rose[source] > 0:
			return true
	return false


static func catalogue_line(rose: Dictionary[String, int], frame_ms: float, room: String, scene: String, pieces: int,
		named: PackedStringArray) -> String:
	var sources: PackedStringArray = []
	for source: String in KINDS:
		sources.append("%s=%d" % [source, maxi(rose.get(source, 0), 0)])
	return "%s ms=%d frame=%d room=%s frame_ms=%.1f %s %s arrived=%d kinds=%s" % [PREFIX, Time.get_ticks_msec(),
		Engine.get_process_frames(), room.replace(" ", "_") if not room.is_empty() else "-", frame_ms, " ".join(sources), scene,
		pieces, ";".join(named.slice(0, NAMED_MOST)) if not named.is_empty() else "none"]


static func piece_words(piece: GeometryInstance3D, id: String, unseen: bool) -> String:
	var at: Node = piece
	var by: String = "no_script"
	while at != null:
		var script: Script = at.get_script()
		if script != null and not script.resource_path.is_empty():
			by = script.resource_path.get_file()
			break
		at = at.get_parent()
	return "%s[new=%d,shadow=%d,fade=%d,mirrored=%d,by=%s]" % [id.replace(" ", "_"), int(unseen), piece.cast_shadow,
		int(piece.transparency > 0.0), int(piece.is_inside_tree() and piece.global_transform.basis.determinant() < 0.0), by]
