class_name RigPool
extends RefCounted

const PER_MODEL: int = 3
const TOTAL: int = 24
const WARM: int = 12
const STEP_USEC: int = 2000
const LOAD_FRAMES: int = 600
const NODE_SIGNALS: Array[StringName] = [&"tree_entered", &"tree_exiting", &"tree_exited", &"ready", &"visibility_changed",
	&"child_entered_tree", &"child_exiting_tree"]
const SKELETON_SIGNALS: Array[StringName] = [&"skeleton_updated", &"pose_updated", &"rest_updated", &"bone_list_changed",
	&"bone_enabled_changed", &"show_rest_only_changed"]
const PLAYER_SIGNALS: Array[StringName] = [&"animation_finished", &"animation_started", &"animation_changed",
	&"current_animation_changed", &"mixer_applied", &"mixer_updated", &"caches_cleared", &"animation_list_changed",
	&"animation_libraries_updated"]
const PRISTINE: StringName = &"rig_pristine"

class Pristine extends RefCounted:
	var path: String = ""
	var transform := Transform3D.IDENTITY
	var nodes: Dictionary[int, bool] = {}
	var shown: Array[Array] = []
	var meshes: Array[Array] = []
	var players: Array[Array] = []
	var modifiers: Array[Array] = []
	var skeletons: Array[Skeleton3D] = []
	var watched: Array[Array] = []

var holder: Node
var spread: bool = false
var per_model: int = PER_MODEL
var total: int = TOTAL
var warm_most: int = WARM
var built: int = 0
var reused: int = 0
var returned: int = 0
var dropped: int = 0
var steps: int = 0
var worst_step_usec: int = 0
var worst_step: String = ""
var warmed: int = 0
var warm_steps: int = 0
var let_go: int = 0

var _spare: Dictionary[String, Array] = {}
var _recent: Array[String] = []
var _wanted: Array[String] = []
var _spares_wanted: Array[String] = []
var _making: Dictionary = {}
var _warm_wanted: Array[String] = []
var _warm_keep: Dictionary[String, bool] = {}
var _ahead: Dictionary[String, bool] = {}
var _aside: Dictionary = {}
var _known: Dictionary[String, bool] = {}
var _closed: bool = false

func take(path: String) -> Node3D:
	var spares: Array = _spare.get(path, [])
	while not spares.is_empty():
		var body: Variant = spares.pop_back()
		if is_instance_valid(body):
			reused += 1
			_touch(path)
			_ahead.erase(path)
			return body
	return null

func adopt(body: Node3D, path: String) -> void:
	if body == null or path.is_empty():
		return
	body.set_meta(PRISTINE, snapshot(body, path))
	built += 1
	_known[path] = true

func give_back(body: Node3D) -> bool:
	if _closed or body == null or not is_instance_valid(body) or body.get_parent() != null:
		return false
	var pristine_meta: Variant = TypedRead.meta(body, PRISTINE)
	var pristine: Pristine = pristine_meta if pristine_meta is Pristine else null
	if pristine == null:
		return false
	var spares: Array = _spare.get(pristine.path, [])
	if spares.size() >= per_model or (held() >= total and not _make_room(pristine.path)):
		dropped += 1
		return false
	reset(body, pristine)
	spares.append(body)
	_spare[pristine.path] = spares
	_touch(pristine.path)
	returned += 1
	return true

func held(path: String = "") -> int:
	if not path.is_empty():
		return TypedRead.arr_of(_spare.get(path, [])).size()
	var count: int = 0
	for spares: Array in _spare.values():
		count += spares.size()
	return count

func close() -> void:
	_closed = true
	clear()

func clear() -> void:
	for path: String in _spare.keys():
		for body: Variant in _spare[path]:
			_free_body(body)
	_spare.clear()
	_recent.clear()
	_wanted.clear()
	_spares_wanted.clear()
	_warm_wanted.clear()
	_warm_keep.clear()
	_ahead.clear()
	_drop_making()
	_drop_aside()

func _touch(path: String) -> void:
	_recent.erase(path)
	_recent.append(path)

func _make_room(keep: String) -> bool:
	for path: String in _recent:
		if path == keep:
			continue
		var spares: Array = _spare.get(path, [])
		if spares.is_empty():
			continue
		var body: Variant = spares.pop_back()
		_free_body(body)
		if spares.is_empty():
			_ahead.erase(path)
		dropped += 1
		return true
	return false

static func _free_body(body: Variant) -> void:
	if body is Node and is_instance_valid(body):
		var node: Node = body
		node.free()

static func snapshot(body: Node3D, path: String) -> Pristine:
	var pristine := Pristine.new()
	pristine.path = path
	pristine.transform = body.transform
	var nodes: Array[Node] = [body]
	nodes.append_array(body.find_children("*", "", true, false))
	for node: Node in nodes:
		if node is PhysicalBoneSimulator3D:
			continue
		pristine.nodes[node.get_instance_id()] = true
		var spatial := node as Node3D
		if spatial != null:
			pristine.shown.append([spatial, spatial.visible])
		var mesh := node as MeshInstance3D
		if mesh != null:
			var overrides: Array[Material] = []
			for surface: int in range(mesh.get_surface_override_material_count()):
				overrides.append(mesh.get_surface_override_material(surface))
			pristine.meshes.append([mesh, mesh.layers, mesh.cast_shadow, mesh.material_override, mesh.material_overlay,
				mesh.transparency, overrides])
		var player := node as AnimationPlayer
		if player != null:
			var libraries: Dictionary[StringName, AnimationLibrary] = {}
			for key: StringName in player.get_animation_library_list():
				libraries[key] = player.get_animation_library(key)
			pristine.players.append([player, player.speed_scale, player.active, libraries])
		var modifier := node as SkeletonModifier3D
		if modifier != null:
			pristine.modifiers.append([modifier, modifier.active, modifier.influence])
		var skeleton := node as Skeleton3D
		if skeleton != null:
			pristine.skeletons.append(skeleton)
		if node == body or player != null or skeleton != null:
			for name: StringName in NODE_SIGNALS + (SKELETON_SIGNALS if skeleton != null else PLAYER_SIGNALS if player != null else []):
				var had: Array[Callable] = []
				for connection: Dictionary in node.get_signal_connection_list(name):
					had.append(connection["callable"])
				pristine.watched.append([node, name, had])
	return pristine

static func reset(body: Node3D, pristine: Pristine) -> void:
	var late: Array[Node] = []
	for node: Node in body.find_children("*", "", true, false):
		if not pristine.nodes.has(node.get_instance_id()) and pristine.nodes.has(node.get_parent().get_instance_id()) \
				and not node is PhysicalBoneSimulator3D:
			late.append(node)
	for node: Node in late:
		if is_instance_valid(node):
			node.get_parent().remove_child(node)
			node.free()
	for entry: Array in pristine.players:
		var player: AnimationPlayer = entry[0]
		player.stop()
		player.clear_queue()
		var libraries: Dictionary[StringName, AnimationLibrary] = entry[3]
		for key: StringName in libraries:
			if player.has_animation_library(key):
				if player.get_animation_library(key) == libraries[key]:
					continue
				player.remove_animation_library(key)
			player.add_animation_library(key, libraries[key])
		player.speed_scale = entry[1]
		player.active = entry[2]
	for entry: Array in pristine.modifiers:
		var modifier: SkeletonModifier3D = entry[0]
		modifier.active = entry[1]
		modifier.influence = entry[2]
		var hips := modifier as RetargetedBody.HipMotion
		if hips != null:
			hips.saddle = null
			hips.bent = 0.0
			hips.raised = 0.0
	for skeleton: Skeleton3D in pristine.skeletons:
		skeleton.reset_bone_poses()
	for entry: Array in pristine.shown:
		var shown: Node3D = entry[0]
		shown.visible = entry[1]
	for entry: Array in pristine.meshes:
		var mesh: MeshInstance3D = entry[0]
		mesh.layers = entry[1]
		DrawReach.put_back(mesh, entry[2])
		mesh.material_override = entry[3]
		mesh.material_overlay = entry[4]
		mesh.transparency = entry[5]
		var overrides: Array = entry[6]
		for surface: int in range(mini(overrides.size(), mesh.get_surface_override_material_count())):
			var surface_material: Material = overrides[surface]
			mesh.set_surface_override_material(surface, surface_material)
	for entry: Array in pristine.watched:
		var node: Object = entry[0]
		if not is_instance_valid(node):
			continue
		var had: Array = entry[2]
		var signal_name: StringName = entry[1]
		for connection: Dictionary in node.get_signal_connection_list(signal_name):
			var made: Callable = connection["callable"]
			if made in had:
				continue
			var target: Object = made.get_object()
			if target != null and pristine.nodes.has(target.get_instance_id()):
				continue
			node.disconnect(signal_name, made)
	body.transform = pristine.transform

func first_use(path: String) -> bool:
	path = ModelTextures.resolve(path)
	if not spread or _closed or path.is_empty() or _known.has(path) or holder == null or not holder.is_inside_tree():
		return false
	if held(path) > 0:
		return false
	if not ResourceLoader.exists(path):
		_known[path] = true
		return false
	return true

func want(path: String) -> void:
	path = ModelTextures.resolve(path)
	if str(_making.get("path", "")) == path:
		_making["ahead"] = false
	elif not path in _wanted:
		_wanted.append(path)

func warm(paths: Array[String]) -> void:
	if _closed:
		return
	var keep: Dictionary[String, bool] = {}
	var wanted: Array[String] = []
	for path: String in paths:
		path = ModelTextures.resolve(path)
		if path.is_empty() or keep.has(path):
			continue
		keep[path] = true
		wanted.append(path)
	for path: String in _ahead.keys():
		if not keep.has(path):
			_let_go(path)
	_warm_keep = keep
	_warm_wanted = wanted

func ahead() -> int:
	return _ahead.size()

func warming() -> bool:
	if not _aside.is_empty() or TypedRead.flag_of(_making.get("ahead", false)):
		return true
	for path: String in _warm_wanted:
		if not _known.has(path) and held(path) == 0 and ResourceLoader.exists(path):
			return true
	return false

func _let_go(path: String) -> void:
	_ahead.erase(path)
	var spares: Array = _spare.get(path, [])
	if spares.is_empty():
		return
	var body: Variant = spares.pop_back()
	_free_body(body)
	if spares.is_empty():
		_recent.erase(path)
	let_go += 1

func spare(path: String) -> void:
	path = ModelTextures.resolve(path)
	if _closed or path.is_empty() or holder == null or not holder.is_inside_tree() or not spread:
		return
	if held(path) == 0 and not path in _spares_wanted and not path in _wanted and str(_making.get("path", "")) != path:
		_spares_wanted.append(path)

func busy() -> bool:
	return not _making.is_empty() or not _wanted.is_empty() or not _spares_wanted.is_empty()

func tying() -> bool:
	return _making.has("task")

func step(idle: bool, quiet: bool = true) -> void:
	if _closed or holder == null or not holder.is_inside_tree():
		return
	if TypedRead.flag_of(_making.get("ahead", false)):
		if not _wanted.is_empty():
			_aside = _making
			_making = {}
		elif not quiet:
			return
	if _making.is_empty():
		var path: String = ""
		while path.is_empty() and not _wanted.is_empty():
			path = _wanted.pop_front()
			if _known.has(path) or held(path) > 0:
				path = ""
		if not path.is_empty() and str(_aside.get("path", "")) == path:
			_making = _aside
			_aside = {}
			_making["ahead"] = false
		elif not path.is_empty():
			_making = {"path": path, "state": "load", "frames": 0}
		else:
			while path.is_empty() and idle and not _spares_wanted.is_empty():
				path = _spares_wanted.pop_front()
				if held(path) > 0 or held() >= total:
					path = ""
			if not path.is_empty():
				_making = {"path": path, "state": "load", "frames": 0}
			elif not (idle and quiet and spread):
				return
			elif not _aside.is_empty():
				_making = _aside
				_aside = {}
			else:
				while path.is_empty() and not _warm_wanted.is_empty():
					path = _warm_wanted.pop_front()
					if _known.has(path) or held(path) > 0 or not ResourceLoader.exists(path):
						path = ""
				if path.is_empty():
					return
				_making = {"path": path, "state": "load", "frames": 0, "ahead": true}
	steps += 1
	if TypedRead.flag_of(_making.get("ahead", false)):
		warm_steps += 1
	var making: String = _making["path"]
	var state: String = str(_making["state"])
	var started: int = Time.get_ticks_usec()
	_advance(making, state)
	var took: int = Time.get_ticks_usec() - started
	if took > worst_step_usec:
		worst_step_usec = took
		worst_step = "%s %s" % [state, making.get_file()]

func _advance(making: String, state: String) -> void:
	match state:
		"load":
			_making["frames"] = TypedRead.int_val(_making["frames"]) + 1
			var got: Resource = KitLoad.loaded(making)
			if got is PackedScene:
				_making["scene"] = got
				_making["state"] = "build"
			elif got != null or KitLoad.failed(making) or TypedRead.int_val(_making["frames"]) > LOAD_FRAMES:
				_give_up()
		"build":
			_build_spare()
		"ties":
			_tie()
		"scan":
			var scan: RetargetedBody.ContactScan = _making["scan"]
			var body: Variant = _making.get("body")
			if not is_instance_valid(body):
				_give_up()
			elif scan.step(STEP_USEC):
				var contact: Dictionary = scan.result()
				RetargetedBody.keep_contact(making, contact)
				var scanned: Node3D = body
				(scanned as RetargetedBody).take_contact(contact)
				_keep_spare(scanned)

func _build_spare() -> void:
	var path: String = _making["path"]
	var scene: PackedScene = _making.get("scene")
	var body: Node3D = scene.instantiate() as Node3D if scene != null else null
	if body == null:
		_give_up()
		return
	if RetargetedBody.wants_library(body) and ResourceLoader.exists(path):
		body.free()
		var rig := RetargetedBody.new()
		holder.add_child(rig)
		var fine: bool = rig.build(path, true)
		holder.remove_child(rig)
		if not fine:
			rig.free()
			_give_up()
			return
		_making["body"] = rig
		_making["jobs"] = HeadTies.jobs_of(rig.target_skeleton)
		_making["state"] = "ties"
		_tie()
		return
	_keep_spare(body)

func _tie() -> void:
	var held_body: Variant = _making.get("body")
	if not is_instance_valid(held_body):
		_give_up()
		return
	var jobs: Array[HeadTies.Job] = _making["jobs"]
	if not jobs.is_empty():
		if not _making.has("task"):
			_making["task"] = Workers.start(HeadTies.run_all.bind(jobs.duplicate()), null, true, "RigPool ties")
			return
		if not Workers.is_done(TypedRead.int_val(_making["task"])):
			return
		var job: HeadTies.Job = jobs.pop_front()
		job.finish()
		if not jobs.is_empty():
			return
	_end_task(_making)
	var rig: RetargetedBody = held_body
	var path: String = _making["path"]
	if RetargetedBody.has_contact(path) or rig.hip_motion == null:
		_keep_spare(rig)
		return
	_making["scan"] = RetargetedBody.ContactScan.new(rig.target_skeleton)
	_making["state"] = "scan"

static func _end_task(making: Dictionary) -> void:
	if not making.has("task"):
		return
	var task: int = making["task"]
	Workers.wait(task)
	Workers.forget(task)
	making.erase("task")

func _keep_spare(body: Node3D) -> void:
	var path: String = _making["path"]
	var for_zone: bool = TypedRead.flag_of(_making.get("ahead", false))
	_making = {}
	adopt(body, path)
	MaterialLibrary.pin(path)
	if for_zone:
		warmed += 1
		if not _warm_keep.has(path) or held() >= total or _ahead.size() >= warm_most:
			_free_body(body)
			return
		_ahead[path] = true
	var spares: Array = _spare.get(path, [])
	spares.append(body)
	_spare[path] = spares
	_touch(path)

func _give_up() -> void:
	var path: String = str(_making.get("path", ""))
	_known[path] = true
	push_warning("RigPool: no body could be made from %s; its figures are built without the pool" % path)
	_drop_making()

func _drop_making() -> void:
	var body: Variant = _making.get("body")
	_end_task(_making)
	_making = {}
	_free_body(body)

func _drop_aside() -> void:
	var body: Variant = _aside.get("body")
	_end_task(_aside)
	_aside = {}
	_free_body(body)
