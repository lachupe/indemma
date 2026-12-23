extends RefCounted

const NAMED_MOST: int = 8
const WAIT_MOST_MS: int = ShaderWarmup.SET_CAP_MS + ShaderWarmup.VIEW_CAP_MS

var label: String = ""
var frames: Dictionary[String, int] = {"added": 0, "late": 0, "other": 0, "with_new": 0, "without_new": 0}
var before: int = 0
var look_usec: int = 0
var _root: Node = null
var _warm: ShaderWarmup = null
var _met: Dictionary[String, bool] = {}
var _arrived: Dictionary[int, bool] = {}
var _added: Array[Dictionary] = []
var _new: int = 0
var _surface: int = 0
var _surface_long: int = 0


static func waiting_for(warm: ShaderWarmup, starting: bool) -> String:
	if not warm.done():
		return "the warm-up"
	if warm.seal.running():
		return "the pipeline cache's save"
	return "the start to settle" if starting else ""


static func start_words(warm: ShaderWarmup, settled_ms: int) -> String:
	return "warm_up=%s kinds=%d/%d skipped=%d capped=%d warm_start=%d settled_ms=%d" % ["on" if warm.begun else "off",
		warm.shown, warm.total, warm.skipped, int(warm.capped), int(warm.warm_start), settled_ms]


func begin(root: Node, warm: ShaderWarmup, run_label: String) -> void:
	_root = root
	_warm = warm
	label = run_label
	before = warm.play.counts["surface"]
	_surface = before
	_surface_long = warm.play.counts["surface_long"]
	for id: String in warm.known:
		_met[id] = true
	unmet_standing()
	root.get_tree().node_added.connect(_node_added)
	RenderingServer.frame_pre_draw.connect(before_draw)


func end() -> void:
	_root.get_tree().node_added.disconnect(_node_added)
	RenderingServer.frame_pre_draw.disconnect(before_draw)


func before_draw() -> void:
	var surface: int = _warm.play.counts["surface"]
	var surface_long: int = _warm.play.counts["surface_long"]
	if surface > _surface:
		_tell(surface - _surface, surface_long > _surface_long)
	_surface = surface
	_surface_long = surface_long
	_added.clear()
	_new = 0
	for id: int in _arrived:
		var piece := instance_from_id(id) as GeometryInstance3D
		if piece != null and piece.is_inside_tree():
			_new += 1
			_added.append_array(unmet_of(piece))
	_arrived.clear()


func unmet_of(piece: GeometryInstance3D) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for kind: Dictionary in _warm.kinds_of(piece):
		var id: String = ShaderWarmup.kind_id(kind)
		if not _met.has(id):
			_met[id] = true
			found.append({"kind": kind, "by": script_of(piece)})
	return found


func unmet_standing() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for node: Node in _root.find_children("*", "GeometryInstance3D", true, false):
		if not _arrived.has(node.get_instance_id()):
			found.append_array(unmet_of(node as GeometryInstance3D))
	return found


static func script_of(node: Node) -> String:
	var at: Node = node
	while at != null:
		var script: Script = at.get_script()
		if script != null and not script.resource_path.is_empty():
			return script.resource_path.get_file()
		at = at.get_parent()
	return "no script"


static func cause_of(added: int, late: int) -> String:
	if late > 0:
		return "late"
	return "added" if added > 0 else "other"


func words() -> String:
	var said: PackedStringArray = ["rise_before=%d" % before]
	for word: String in frames:
		said.append("rise_%s=%d" % [word, frames[word]])
	said.append("rise_look_ms=%.0f" % (look_usec / 1000.0))
	return " ".join(said)


func _node_added(node: Node) -> void:
	if node is GeometryInstance3D:
		_arrived[node.get_instance_id()] = true


func _tell(pipelines: int, long: bool) -> void:
	var began: int = Time.get_ticks_usec()
	var late: Array[Dictionary] = unmet_standing()
	var cause: String = cause_of(_added.size(), late.size())
	frames[cause] += 1
	frames["with_new" if _new > 0 else "without_new"] += 1
	var named: PackedStringArray = []
	for found: Dictionary in late + _added:
		var kind: Dictionary = found["kind"]
		_warm.note(kind)
		if named.size() < NAMED_MOST:
			named.append("%s by %s" % [ShaderWarmup.kind_id(kind), found["by"]])
	look_usec += Time.get_ticks_usec() - began
	print("SURFACE_RISE %s cause=%s pipelines=%d long=%d new=%d late_kinds=%d added_kinds=%d %s" % [label, cause, pipelines, int(long),
		_new, late.size(), _added.size(), "; ".join(named) if not named.is_empty() else "no kind the warm-up lacks"])
