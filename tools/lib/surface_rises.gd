extends RefCounted

const NAMED_MOST: int = 8
const STILL_MOST_MS: int = ShaderWarmup.SET_CAP_MS + ShaderWarmup.VIEW_CAP_MS
const BETWEEN: String = "between_start_and_first_leg"

var label: String = ""
var frames: Dictionary[String, int] = {"added": 0, "late": 0, "both": 0, "other": 0, "draw": 0, "quiet": 0, "with_new": 0, "without_new": 0}
var before: int = 0
var look_usec: int = 0
var line: String = ""
var place: Callable = func() -> String: return "-"
var reached: Dictionary[String, String] = {}
var held: Dictionary[String, bool] = {}
var clock_usec: Callable = func() -> int: return Time.get_ticks_usec()
var mesh_asked: Callable = func() -> int: return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH)
var special_asked: Callable = func() -> int: return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)
var others: Dictionary[String, Vector3i] = {}
var _root: Node = null
var _warm: ShaderWarmup = null
var _met: Dictionary[String, bool] = {}
var _arrived: Dictionary[int, bool] = {}
var _added: Array[Dictionary] = []
var _new: int = 0
var _surface: int = 0
var _surface_long: int = 0
var _draw: int = 0
var _mesh_before: int = 0
var _mesh: int = 0
var _mesh_rose: int = 0
var _canvas_before: int = 0
var _canvas: int = 0
var _special_before: int = 0
var _special: int = 0
var _still_mark: Vector3i = Vector3i(-1, -1, -1)
var _still_since_ms: int = 0
var _drawn: int = 0
var _tick_usec: int = 0
var _frame_usec: int = 0
var _looked: bool = false
var _own_usec: int = 0
var _begin_usec: int = 0


static func waiting_for(warm: ShaderWarmup, starting: bool) -> String:
	if not warm.done():
		return "the warm-up"
	if warm.seal.running():
		return "the pipeline cache's save"
	return "the start to settle" if starting else ""


func still_ms(warm: ShaderWarmup, starting: bool, now_ms: int) -> int:
	var mark := Vector3i(warm.shown, ShaderWarmup.pipelines_all(), int(warm.stage) * 4 + int(warm.seal.running()) * 2 + int(starting))
	if mark != _still_mark:
		_still_mark = mark
		_still_since_ms = now_ms
	return now_ms - _still_since_ms


static func draws(node: GeometryInstance3D) -> bool:
	if not node.is_visible_in_tree() or node.transparency >= 1.0:
		return false
	if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		return false
	var multi := node as MultiMeshInstance3D
	if multi != null:
		return multi.multimesh != null and multi.multimesh.instance_count > 0 and multi.multimesh.visible_instance_count != 0
	var single := node as MeshInstance3D
	if single != null:
		return single.mesh != null
	return true


static func in_view(node: GeometryInstance3D) -> bool:
	var camera: Camera3D = node.get_viewport().get_camera_3d() if node.is_inside_tree() else null
	if camera == null:
		return false
	if camera.cull_mask & node.layers == 0:
		return false
	var box: AABB = node.global_transform * node.get_aabb()
	var eye: Vector3 = camera.global_position
	var near: float = eye.distance_to(eye.clamp(box.position, box.end))
	var far: float = eye.distance_to(box.get_center()) + box.size.length() * 0.5
	if node.visibility_range_end > 0.0 and near > node.visibility_range_end:
		return false
	if far < node.visibility_range_begin:
		return false
	for plane: Plane in camera.get_frustum():
		if plane.is_point_over(box.get_support(-plane.normal)):
			return false
	return true


static func seen(node: GeometryInstance3D) -> bool:
	return draws(node) and in_view(node)


static func start_words(warm: ShaderWarmup, settled_ms: int) -> String:
	return "warm_up=%s kinds=%d/%d skipped=%d capped=%d warm_start=%d settled_ms=%d" % ["on" if warm.begun else "off",
		warm.shown, warm.total, warm.skipped, int(warm.capped), int(warm.warm_start), settled_ms]


func begin(root: Node, warm: ShaderWarmup, run_label: String) -> void:
	_root = root
	_warm = warm
	label = run_label
	var began: int = Time.get_ticks_usec()
	before = warm.play.counts["surface"]
	_surface = before
	_surface_long = warm.play.counts["surface_long"]
	_draw = warm.play.counts["draw"]
	for id: String in warm.known:
		_met[id] = true
		held[id] = true
	_canvas_before = warm.play.counts["canvas"]
	_canvas = _canvas_before
	_special_before = int(special_asked.call())
	_special = _special_before
	unmet_standing(false)
	_mesh_before = int(mesh_asked.call())
	_mesh = _mesh_before
	_drawn = Engine.get_frames_drawn()
	_tick_usec = int(clock_usec.call())
	_looked = true
	_begin_usec = Time.get_ticks_usec() - began
	root.get_tree().process_frame.connect(frame_began)
	root.get_tree().node_added.connect(_node_added)
	RenderingServer.frame_pre_draw.connect(before_draw)


func end() -> void:
	_root.get_tree().process_frame.disconnect(frame_began)
	_root.get_tree().node_added.disconnect(_node_added)
	RenderingServer.frame_pre_draw.disconnect(before_draw)


func frame_began() -> void:
	var now: int = int(clock_usec.call())
	_frame_usec = now - _tick_usec
	_tick_usec = now


func before_draw() -> void:
	var began: int = Time.get_ticks_usec()
	line = ""
	var mesh: int = int(mesh_asked.call())
	var mesh_rose: int = mesh - _mesh
	var judged: String = "frame=%d after_look=%d look_ms=%.1f frame_ms=%.1f mesh=%d" % [_drawn, int(_looked), _own_usec / 1000.0,
		_frame_usec / 1000.0, _mesh_rose + mesh_rose]
	var surface: int = _warm.play.counts["surface"]
	var surface_long: int = _warm.play.counts["surface_long"]
	var draw: int = _warm.play.counts["draw"]
	var canvas: int = _warm.play.counts["canvas"]
	var special: int = int(special_asked.call())
	if mesh_rose > 0 or canvas > _canvas or special > _special:
		var where: String = str(place.call())
		var sum: Vector3i = others.get(where, Vector3i.ZERO)
		others[where] = sum + Vector3i(mesh_rose, canvas - _canvas, special - _special)
		print("OTHER_RISE %s place=%s mesh=%d canvas=%d specialization=%d" % [label, where, mesh_rose, canvas - _canvas, special - _special])
	_canvas = canvas
	_special = special
	if draw > _draw:
		frames["draw"] += 1
		line = "DRAW_RISE %s place=%s %s pipelines=%d new=%d %s" % [label, str(place.call()), judged, draw - _draw, _new, names_of(_added + standing_unmet())]
		print(line)
	_draw = draw
	_looked = surface > _surface
	if _looked:
		_tell(judged, surface - _surface, surface_long > _surface_long)
	elif not _added.is_empty():
		frames["quiet"] += 1
		line = "SURFACE_QUIET %s %s new=%d added_kinds=%d %s" % [label, judged, _new, _added.size(), names_of(_added)]
		print(line)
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
	_mesh = mesh
	_mesh_rose = mesh_rose
	_drawn = Engine.get_frames_drawn()
	_looked = _looked or _begin_usec > 0
	_own_usec = Time.get_ticks_usec() - began + _begin_usec
	_begin_usec = 0
	look_usec += _own_usec


func unmet_of(piece: GeometryInstance3D, credit: bool = true) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var shown: bool = credit and seen(piece)
	for kind: Dictionary in _warm.kinds_of(piece):
		var id: String = ShaderWarmup.kind_id(kind)
		if shown and held.has(id) and not reached.has(id):
			reached[id] = str(place.call())
		if not _met.has(id):
			_met[id] = true
			found.append({"kind": kind, "by": script_of(piece)})
	return found


func standing_unmet() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for node: Node in _root.find_children("*", "GeometryInstance3D", true, false):
		if _arrived.has(node.get_instance_id()):
			continue
		for kind: Dictionary in _warm.kinds_of(node as GeometryInstance3D):
			if not _met.has(ShaderWarmup.kind_id(kind)):
				found.append({"kind": kind, "by": script_of(node)})
	return found


func reach_standing() -> void:
	for node: Node in _root.find_children("*", "GeometryInstance3D", true, false):
		if not seen(node as GeometryInstance3D):
			continue
		for kind: Dictionary in _warm.kinds_of(node as GeometryInstance3D):
			var id: String = ShaderWarmup.kind_id(kind)
			if held.has(id) and not reached.has(id):
				reached[id] = str(place.call())


func unmet_standing(credit: bool = true) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for node: Node in _root.find_children("*", "GeometryInstance3D", true, false):
		if not _arrived.has(node.get_instance_id()):
			found.append_array(unmet_of(node as GeometryInstance3D, credit))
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
		return "both" if added > 0 else "late"
	return "added" if added > 0 else "other"


static func names_of(found: Array[Dictionary]) -> String:
	var named: PackedStringArray = []
	for each: Dictionary in found.slice(0, NAMED_MOST):
		var kind: Dictionary = each["kind"]
		named.append("%s by %s" % [ShaderWarmup.kind_id(kind), each["by"]])
	return "; ".join(named) if not named.is_empty() else "no kind the warm-up lacks"


func unreached() -> PackedStringArray:
	var left: PackedStringArray = []
	for id: String in held:
		if not reached.has(id):
			left.append(id)
	left.sort()
	return left


static func shader_of(id: String) -> String:
	return id.get_slice("|", 0).get_file().get_slice("#", 0)


func proof_words() -> String:
	return "proof_held=%d proof_reached=%d proof_unreached=%d proof_compiles=%d" % [held.size(), reached.size(),
		held.size() - reached.size(), frames["draw"] + frames["added"] + frames["late"] + frames["both"] + frames["other"]]


func words() -> String:
	var said: PackedStringArray = ["rise_before=%d" % before]
	for word: String in frames:
		said.append("rise_%s=%d" % [word, frames[word]])
	said.append("rise_mesh=%d" % (int(mesh_asked.call()) - _mesh_before))
	said.append("rise_canvas=%d" % (_warm.play.counts["canvas"] - _canvas_before))
	said.append("rise_specialization=%d" % (int(special_asked.call()) - _special_before))
	said.append("rise_look_ms=%.0f" % (look_usec / 1000.0))
	return " ".join(said)


func _node_added(node: Node) -> void:
	if node is GeometryInstance3D:
		_arrived[node.get_instance_id()] = true


func _tell(judged: String, pipelines: int, long: bool) -> void:
	var late: Array[Dictionary] = unmet_standing(false)
	var cause: String = cause_of(_added.size(), late.size())
	frames[cause] += 1
	frames["with_new" if _new > 0 else "without_new"] += 1
	var late_kinds: int = late.size()
	late.append_array(_added)
	for each: Dictionary in late:
		var kind: Dictionary = each["kind"]
		_warm.note(kind)
	line = "SURFACE_RISE %s place=%s cause=%s %s pipelines=%d long=%d new=%d late_kinds=%d added_kinds=%d %s" % [label, str(place.call()), cause, judged, pipelines,
		int(long), _new, late_kinds, _added.size(), names_of(late)]
	print(line)
