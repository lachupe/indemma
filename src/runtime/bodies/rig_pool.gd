class_name RigPool
extends RefCounted

# The room's built bodies, kept for the next figure of the same model (TODO P.5; archive: perf/figures-2026-10-02.md (git tag docs-archive-2026-10-21)).
#
# A figure's body is its model's scene instantiated and, for a body animated from the library (RetargetedBody),
# the library's rig, the retarget and the hip motion on top: about 1 ms a figure once its model has been used, and
# 12 to 40 ms the first time (the scene read, and the skin read vertex by vertex for the floor, contact_of()). A
# figure leaving took its body with it, and the next orc built another.
#
# Three things, all per RoomOccupants (which owns one of these and frees what it holds; no static state):
#     (RoomOccupants closes it as it is deleted: a RefCounted cannot call its own methods by then.)
#   - give_back() and take(): a body handed back (EntityView.retire() where a figure is taken away, rebody() where
#     its body is swapped) is put back the way it was built and kept out of the tree, PER_MODEL of a model and TOTAL
#     in all at most; the next figure of that model takes it instead of building one. What "the way it was built"
#     means is the Pristine record taken of every body when it is built (adopt()): reset() frees every node that
#     came after (the breathing, the weapons, what is worn, a saddle's hold, a grip's reach), puts back what the
#     wearer changed on the nodes it found (the tints, what was hidden, an overlay, a spirit's material, the root's
#     size, turn and place), stops the players, rests the skeletons and drops every connection made since. A body
#     with no record, one built without a pool, is never kept.
#   - want() and step(): a model's first use made ready over some frames instead of in the frame its figure comes:
#     the scene read on a loader thread, the body built (1 to 2 ms), its skin read a frame's share at a time
#     (RetargetedBody.ContactScan, STEP_USEC), and the body kept as a spare. RoomOccupantsBodies leaves a figure
#     whose model is new without its body until then, as it leaves the third figure of a frame; outside the tree,
#     or with `spread` off, every body is built at once as before.
#   - spare(): with nothing waiting, one body of each model in the room is built ahead, a frame each, so that the
#     next arrival of a kind already here takes it.
#   - warm(): the models of the zones in reach (ZonePreload), made ready before any figure of them comes: the same
#     making as a first use, begun only with nothing waiting and no spare to build, and worked on only in a quiet
#     frame (step()'s `quiet`: no step, the window not filling). The first use is what it pays; its body is kept
#     as that model's spare, WARM of them at the most and within TOTAL, and freed again when the model leaves the
#     list without a figure having taken it. A making for a zone gives way to a model a figure waits for (it is set
#     aside and taken up again), and becomes the figure's own when the figure wants that very model. A model whose
#     first use is behind it is not built again: a zone entered twice builds nothing the second time.
#
# The scenes themselves are MaterialLibrary's to keep (pin(), which RoomOccupantsBodies.keep_looks() and step() call
# with the model's path): the pool holds bodies, not scenes, and nothing twice. The shader warm-up needs nothing from
# here: a spare is out of the tree and draws nothing, and its meshes and materials are the pinned scene's.
#
# Main thread only, like everything that builds nodes.

## The most bodies kept of one model, and in all: a body is 0.3 to 0.5 MB of nodes and skins (the figure probe's
## figure_bytes_later), and on a renderer its skeleton and skinned vertex buffers besides, so the whole pool is
## about 10 MB at the most.
const PER_MODEL: int = 3
const TOTAL: int = 24
## The most bodies kept warm for the zones in reach (warm()), of TOTAL: 12 bodies are 3 to 5 MB.
const WARM: int = 12
## A frame's share of a skin's reading, microseconds.
const STEP_USEC: int = 2000
## The frames a scene may take to load before its figures are built the old way.
const LOAD_FRAMES: int = 600
## The signals a wearer may connect to, watched on a body's root, its skeletons and its players (reset() drops
## what was connected since): named, because asking a node for all its signals cost 0.2 ms a body.
const NODE_SIGNALS: Array[StringName] = [&"tree_entered", &"tree_exiting", &"tree_exited", &"ready", &"visibility_changed",
	&"child_entered_tree", &"child_exiting_tree"]
const SKELETON_SIGNALS: Array[StringName] = [&"skeleton_updated", &"pose_updated", &"rest_updated", &"bone_list_changed",
	&"bone_enabled_changed", &"show_rest_only_changed"]
const PLAYER_SIGNALS: Array[StringName] = [&"animation_finished", &"animation_started", &"animation_changed",
	&"current_animation_changed", &"mixer_applied", &"mixer_updated", &"caches_cleared", &"animation_list_changed",
	&"animation_libraries_updated"]
## The meta key of a body's Pristine record.
const PRISTINE: StringName = &"rig_pristine"

## What a body was when it was built: see the header.
class Pristine extends RefCounted:
	var path: String = ""
	var transform := Transform3D.IDENTITY
	## The instance ids of the nodes it was built with, itself included.
	var nodes: Dictionary[int, bool] = {}
	## Each Node3D with whether it was shown.
	var shown: Array[Array] = []
	## Each mesh with its layers, shadow setting, override, overlay, transparency and surface overrides.
	var meshes: Array[Array] = []
	## Each player with its speed and whether it ran; each modifier with whether it was on and how far.
	var players: Array[Array] = []
	var modifiers: Array[Array] = []
	var skeletons: Array[Skeleton3D] = []
	## Each watched signal as its object, its name and the connections it had.
	var watched: Array[Array] = []

## The node spares are built under, for the moment of their building: the RoomOccupants.
var holder: Node
## Whether a model's first use is made ready over frames (want(), first_use()) and spares are built ahead
## (spare()). The game switches it on (MapExplorer); off, the pool only keeps and hands out what figures leave.
var spread: bool = false
## The caps, which a test lowers.
var per_model: int = PER_MODEL
var total: int = TOTAL
var warm_most: int = WARM
## Bodies built from nothing, bodies handed out from the pool, bodies taken back, bodies let go for a cap, and the
## frames step() worked on a model: for the tests and the probe.
var built: int = 0
var reused: int = 0
var returned: int = 0
var dropped: int = 0
var steps: int = 0
## The longest of those steps, microseconds, and what it was: a frame's share is what a step may take.
var worst_step_usec: int = 0
var worst_step: String = ""
## Models made ready for a zone (warm()), the frames step() worked on them, and their bodies freed unused as
## their zone left the reach.
var warmed: int = 0
var warm_steps: int = 0
var let_go: int = 0

var _spare: Dictionary[String, Array] = {}
## The models with a body kept, least lately used first.
var _recent: Array[String] = []
## The models waiting figures need, the models to build a spare of when idle, and the one in the making.
var _wanted: Array[String] = []
var _spares_wanted: Array[String] = []
var _making: Dictionary = {}
## The zones' models still to make ready, most worth having first; all of the list they came in (warm()); the
## models whose kept body was built for a zone and not taken by a figure since; and the making for a zone set
## aside for one a figure waits for.
var _warm_wanted: Array[String] = []
var _warm_keep: Dictionary[String, bool] = {}
var _ahead: Dictionary[String, bool] = {}
var _aside: Dictionary = {}
## The models whose first use is behind them: a body of one costs a millisecond now.
var _known: Dictionary[String, bool] = {}
var _closed: bool = false

# -- Bodies in and out -----------------------------------------------------------------------------

## A kept body of the model at `path`, or null: the caller puts it under its figure and dresses it as a new one.
func take(path: String) -> Node3D:
	var spares: Array = _spare.get(path, [])
	while not spares.is_empty():
		var body: Variant = spares.pop_back()
		if is_instance_valid(body):
			reused += 1
			_touch(path)
			# A figure's now: no longer the zone's to let go.
			_ahead.erase(path)
			return body
	return null

## Takes the record of a body just built, still as built: only a body with one is ever kept.
func adopt(body: Node3D, path: String) -> void:
	if body == null or path.is_empty():
		return
	body.set_meta(PRISTINE, snapshot(body, path))
	built += 1
	_known[path] = true

## Keeps a body a figure has done with, out of the tree, reset to what it was built as. False where it is not
## kept (no record, the caps, the pool closing): the caller frees it.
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

## How many bodies are kept, in all and of one model.
func held(path: String = "") -> int:
	if not path.is_empty():
		return TypedRead.arr_of(_spare.get(path, [])).size()
	var count: int = 0
	for spares: Array in _spare.values():
		count += spares.size()
	return count

## Frees every body kept and takes no more: RoomOccupants calls it as it is deleted.
func close() -> void:
	_closed = true
	# A model still loading on a worker is collected first: dropped mid-load, the loaded resource outlives the
	# pool and leaks at exit (console_lines_smoke's intermittent "1 ObjectDB instance was leaked", 2026-10-13).
	# Only here, at the end: load_threaded_get() waits for the worker.
	for entry: Dictionary in [_making, _aside]:
		if str(entry.get("state", "")) == "loading":
			ResourceLoader.load_threaded_get(str(entry["path"]))
	clear()

## Frees every body kept and the one in the making. Every node it holds is out of the tree (give_back() only
## ever keeps one whose parent is null), so a straight free() is what it is; what is kept is that a body freed
## here is dropped from every list that held it first, so that no later step, clear() or _drop_making() frees
## it a second time -- the double free that ended the release build at exit (FIX.118).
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

## Lets go of a body of the model least lately used, other than `keep`: true when one went.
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

## Frees a body the pool held, out of the tree wherever it stands, and once only: a body freed here is
## already out of every list of the pool's, and is_instance_valid() says so of a freed one. The immediate
## free() is what a body out of the tree is freed with -- it has no children left to process and no frame
## that could touch it -- so a queue_free() would only leave it to be freed again by the tree at exit.
static func _free_body(body: Variant) -> void:
	if body is Node and is_instance_valid(body):
		var node: Node = body
		node.free()

# -- A body as built, and back to it ---------------------------------------------------------------

## The record of `body` as it is now.
static func snapshot(body: Node3D, path: String) -> Pristine:
	var pristine := Pristine.new()
	pristine.path = path
	pristine.transform = body.transform
	var nodes: Array[Node] = [body]
	nodes.append_array(body.find_children("*", "", true, false))
	for node: Node in nodes:
		# A skeleton's own physics simulator is the engine's, made and dropped as the skeleton pleases.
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
			pristine.players.append([player, player.speed_scale, player.active])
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

## Puts `body`, out of the tree, back to its record: see the header.
static func reset(body: Node3D, pristine: Pristine) -> void:
	# What came after it was built goes: at once, since a body taken again in this frame must not find the
	# old breathing or the old sword still there under their names.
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
	# Every connection made since, but one of the body's own nodes to another (the engine's): a prop's handler
	# waiting for the body to stand (BodyProps), whatever a figure or a test hung on the player.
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
			# The signal's own list says this connection is there, so the drop finds it -- which a callable
			# kept or made afresh does not, in a release build's export (FIX.118's disconnects).
			node.disconnect(signal_name, made)
	body.transform = pristine.transform

# -- A model made ready ahead ----------------------------------------------------------------------

## Whether a body of the model at `path` built now would pay the model's first use, which step() can spread over
## frames instead: only inside the tree, with `spread` on, for a scene of the project's.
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

## Asks for the model at `path` to be made ready: a figure waits for it.
func want(path: String) -> void:
	path = ModelTextures.resolve(path)
	if str(_making.get("path", "")) == path:
		# What was being made for a zone is the figure's now, and rests in no frame.
		_making["ahead"] = false
	elif not path in _wanted:
		_wanted.append(path)

## The models of the zones in reach, most worth having first: each is made ready when nothing waits, in quiet
## frames (step()), and its body kept warm: `warm_most` bodies at the most and within `total`, a model past them
## having its first use paid and its body freed. It replaces the list before: a body built for a model no longer
## in it, and taken by no figure since, is freed.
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

## How many bodies are kept warm for a zone and not taken by a figure since.
func ahead() -> int:
	return _ahead.size()

## Whether a zone's model is still to make ready or in the making.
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

## Asks for a body of the model at `path` to be built ahead when nothing waits, where none is kept.
func spare(path: String) -> void:
	path = ModelTextures.resolve(path)
	if _closed or path.is_empty() or holder == null or not holder.is_inside_tree() or not spread:
		return
	if held(path) == 0 and not path in _spares_wanted and not path in _wanted and str(_making.get("path", "")) != path:
		_spares_wanted.append(path)

## Whether anything is in the making or asked for.
func busy() -> bool:
	return not _making.is_empty() or not _wanted.is_empty() or not _spares_wanted.is_empty()

## A frame's work on the models asked for: one step of one model. `idle` says no figure waits for a body, which
## is when spares are built; `quiet` that the frame has time to give (no step taken, the window not filling), which
## with `idle` is when a zone's models are made ready (warm()).
func step(idle: bool, quiet: bool = true) -> void:
	if _closed or holder == null or not holder.is_inside_tree():
		return
	if TypedRead.flag_of(_making.get("ahead", false)):
		if not _wanted.is_empty():
			# A figure waits for another model: the zone's is set aside.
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
			# The model set aside is the one the figure waits for: taken up where it was, as the figure's.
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
			if ResourceLoader.has_cached(making) or not ResourceLoader.exists(making):
				_making["scene"] = load(making) as PackedScene if ResourceLoader.exists(making) else null
				_making["state"] = "build"
			elif ResourceLoader.load_threaded_request(making) == OK:
				KitLoad.read_after_ready(making)
				_making["state"] = "loading"
			else:
				_give_up()
		"loading":
			_making["frames"] = TypedRead.int_val(_making["frames"]) + 1
			match ResourceLoader.load_threaded_get_status(making):
				ResourceLoader.THREAD_LOAD_LOADED:
					_making["scene"] = ResourceLoader.load_threaded_get(making) as PackedScene
					_making["state"] = "build"
				ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					if TypedRead.int_val(_making["frames"]) > LOAD_FRAMES:
						_give_up()
				_:
					_give_up()
		"build":
			_build_spare()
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

## The body of the model in the making, built: under the holder for a library body, as a figure's is under its
## figure, and out again; then its skin is read, where it has not been.
func _build_spare() -> void:
	var path: String = _making["path"]
	var scene: PackedScene = _making.get("scene")
	var body: Node3D = scene.instantiate() as Node3D if scene != null else null
	if body == null:
		_give_up()
		return
	if RetargetedBody.wants_library(body) and ResourceLoader.exists(path):
		# The scene's own instance was never in a tree: freed at once, and nothing else holds it.
		body.free()
		var rig := RetargetedBody.new()
		holder.add_child(rig)
		var fine: bool = rig.build(path, true)
		holder.remove_child(rig)
		if not fine:
			rig.free()
			_give_up()
			return
		if not RetargetedBody.has_contact(path) and rig.hip_motion != null:
			_making["body"] = rig
			_making["scan"] = RetargetedBody.ContactScan.new(rig.target_skeleton)
			_making["state"] = "scan"
			return
		body = rig
	_keep_spare(body)

func _keep_spare(body: Node3D) -> void:
	var path: String = _making["path"]
	var for_zone: bool = TypedRead.flag_of(_making.get("ahead", false))
	# The making drops the body before anything else: what reaches this from the "scan" state still holds it
	# under "body", and a body freed below must be out of `_making` by then, or the next `_drop_making()` --
	# `_give_up()` a state later, or `clear()` at exit -- frees it a second time. The double free that ended
	# the release build at exit (FIX.118).
	_making = {}
	adopt(body, path)
	# The scene stays for good, as a figure's does (RoomOccupantsBodies.keep_looks()).
	MaterialLibrary.pin(path)
	if for_zone:
		warmed += 1
		# The first use is paid whatever the caps say; the body is kept only within them, and only while its
		# model is still on the list.
		if not _warm_keep.has(path) or held() >= total or _ahead.size() >= warm_most:
			_free_body(body)
			return
		_ahead[path] = true
	var spares: Array = _spare.get(path, [])
	spares.append(body)
	_spare[path] = spares
	_touch(path)

## The model in the making cannot be made ready: its figures are built the old way.
func _give_up() -> void:
	_known[str(_making.get("path", ""))] = true
	_drop_making()

func _drop_making() -> void:
	var body: Variant = _making.get("body")
	_making = {}
	_free_body(body)

## The making set aside goes too: the pool is cleared.
func _drop_aside() -> void:
	var body: Variant = _aside.get("body")
	_aside = {}
	_free_body(body)
