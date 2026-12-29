class_name WindowRoofs
extends RefCounted
## The window this belongs to: what it draws (`views`, `desired`, `pending`, `current`, the frame and storey), the
## cache, the budget, the plans and the other subsystems are the window's, reached through it.
var window: MapWindow

## The window's other subsystems this one works with, set once by MapWindow._init() (link_subsystems()) and let go of when
## the window is freed; the window is no longer the way to them (ARCH.14).
var local_spaces: LocalSpaces

func _init(owner_window: MapWindow) -> void:
	window = owner_window

## Lets go of the links so the subsystems do not hold each other alive.
func unlink() -> void:
	let_go_draft()
	end_dropped(true)
	local_spaces = null

const SEEN_AS: StringName = &"roof_seen_as"

var roofs: Dictionary[String, MapRoof] = {}

## Whether roofed and underground rooms show a ceiling, which only the first-person view wants.
var ceilings: bool = false

## The lids such a reload kept (`roofs`' keys): each built again the first time its building is synced
## (sync_roofs_near(), as a room of it is built again; roof_stale()), the rest once every room is (settle_stale_roofs()).
var stale_roofs: Dictionary[String, bool] = {}

## Once nothing waits to be built (`pending` empty: every room a reload left is built again), the lids it kept that no
## room of theirs has synced since -- a building gone, or keyed anew by the overlay -- are synced in the frames after
## (sync_dirty_roofs()): built again or taken down.
func settle_stale_roofs() -> void:
	# Old rooms nothing is waiting to build again (none but a room no longer drawn since the reload) go now.
	window.drop_stale_rooms()
	if stale_roofs.is_empty():
		return
	for key: String in stale_roofs:
		roofs_dirty[key] = true

var roofs_dirty: Dictionary[String, bool] = {}

func renew_roof(roof: MapRoof) -> bool:
	var key: Variant = roofs.find_key(roof)
	if key == null:
		return false
	stale_roofs[key] = true
	roofs_dirty[key] = true
	return true

class LidJob:
	extends RefCounted

	var key: String = ""
	var root: LocalSpaceRoot = null
	var spaced: bool = false
	var ring: float = INF
	var order: int = 0

	func before(other: LidJob) -> bool:
		return ring < other.ring if ring != other.ring else order < other.order

	func waits(dirty: Dictionary[String, bool]) -> bool:
		if spaced:
			return is_instance_valid(root) and root.lids_waiting.has(key)
		return dirty.has(key)

var draft: HouseDraft = null
var drafted: LidJob = null
var dropped: Array[HouseDraft] = []

var longest_lid_usec: int = 0
var longest_lid: String = ""

func lids_waiting() -> bool:
	return not roofs_dirty.is_empty() or local_spaces.space_roots.values().any(func(root: LocalSpaceRoot) -> bool: return not root.lids_waiting.is_empty())

func lids_missing() -> bool:
	return lidded(window.views).size() < window.views.size() \
		or local_spaces.space_roots.values().any(func(root: LocalSpaceRoot) -> bool: return root.lacks_lid())

func waiting_lids() -> Array[LidJob]:
	var jobs: Array[LidJob] = []
	for key: String in roofs_dirty:
		jobs.append(lid_job(key, null, jobs.size()))
	for root: LocalSpaceRoot in local_spaces.space_roots.values():
		for key: String in root.lids_waiting:
			jobs.append(lid_job(key, root, jobs.size()))
	if jobs.size() > 1:
		jobs.sort_custom(func(a: LidJob, b: LidJob) -> bool: return a.before(b))
	return jobs

func lid_job(key: String, root: LocalSpaceRoot, order: int) -> LidJob:
	var job := LidJob.new()
	job.key = key
	job.root = root
	job.spaced = root != null
	job.order = order
	if window.catalogue.room_table.has(window.current):
		var body: Vector2 = window.catalogue.layout.centre_of(window.current)
		for room: String in TypedRead.arr(window.buildings.building(key), "rooms"):
			if window.catalogue.room_table.has(room):
				var apart: Vector2 = (window.catalogue.layout.centre_of(room) - body).abs()
				job.ring = minf(job.ring, maxf(apart.x, apart.y))
	return job

func sync_dirty_roofs(until: int) -> int:
	var done: int = 0
	if until >= 0:
		if drafting(until):
			return done
		done += stand_draft()
	for job: LidJob in waiting_lids():
		if until >= 0 and done > 0 and Time.get_ticks_usec() >= until:
			return done
		if until >= 0 and begin_draft(job):
			return done
		stand(job)
		done += 1
	return done

func stand_space_ahead(root: LocalSpaceRoot, at_once: bool) -> bool:
	if not at_once:
		if drafting(0):
			return false
		if stand_draft() > 0:
			return true
	var job: LidJob = lid_job(root.lids_waiting.keys()[0], root, 0)
	if not at_once and begin_draft(job):
		return false
	stand(job)
	return true

func stand(job: LidJob) -> void:
	if job.spaced:
		stand_space_lid(job.root, job.key)
	else:
		stand_lid(job.key)

func drafting(until: int) -> bool:
	end_dropped(false)
	if draft != null and not drafted.waits(roofs_dirty):
		let_go_draft()
	return draft != null and not draft.step(until)

func stand_draft() -> int:
	if draft == null:
		return 0
	stand(drafted)
	return 1

func begin_draft(job: LidJob) -> bool:
	var cluster: Dictionary = {}
	if job.spaced:
		cluster = job.root.lid_cluster(job.key)
	elif resident(job.key) and (not roofs.has(job.key) or roof_stale(job.key)):
		cluster = lid_cluster(job.key)
	if cluster.is_empty():
		return false
	var asked := MapRoof.new()
	asked.map_catalogue = window.catalogue
	asked.map_overlay = window.overlay
	asked.read(cluster)
	draft = HouseDraft.wanted(asked)
	asked.free()
	if draft == null:
		return false
	drafted = job
	draft.step(0)
	return true

func let_go_draft() -> void:
	if draft != null and draft.task >= 0:
		dropped.append(draft)
	draft = null
	drafted = null

func end_dropped(all: bool) -> void:
	var left: Array[HouseDraft] = []
	for old: HouseDraft in dropped:
		if all or Workers.is_done(old.task):
			old.finish_task()
		else:
			left.append(old)
	dropped = left

func take_draft(key: String, root: LocalSpaceRoot = null) -> HouseDraft:
	if draft == null or drafted.key != key or drafted.spaced != (root != null) or (root != null and drafted.root != root):
		return null
	var taken: HouseDraft = draft if draft.ready() else null
	let_go_draft()
	return taken

func stand_lid(key: String) -> void:
	var began: int = Time.get_ticks_usec()
	roofs_dirty.erase(key)
	var one: Dictionary[String, bool] = {key: true}
	sync_roofs_near(one, take_draft(key))
	var rooms: Array[String] = []
	rooms.assign(TypedRead.arr(window.buildings.building(key), "rooms"))
	window.horizon.sync_rooms(window.shown_near(), rooms)
	note_lid(key, Time.get_ticks_usec() - began)

func stand_space_lid(root: LocalSpaceRoot, key: String) -> void:
	var began: int = Time.get_ticks_usec()
	root.stand_lid(key, take_draft(key, root))
	roof_changes += 1
	if not root.lacks_lid():
		window.horizon.sync_spaces(window.shown_spaces())
	note_lid(key, Time.get_ticks_usec() - began)

var lidless: Dictionary[String, bool] = {}

func stands(key: String) -> bool:
	return roofs.has(key) or lidless.has(key)

func note_lid(key: String, usec: int) -> void:
	if usec > longest_lid_usec:
		longest_lid_usec = usec
		longest_lid = key

func body_key() -> String:
	return window.buildings.key_of(window.current) if window.catalogue.room_table.has(window.current) \
		and not window.catalogue.layout.realised(window.current) else ""

func stand_over_body() -> void:
	var key: String = body_key()
	if roofs_dirty.has(key) and (not roofs.has(key) or roof_stale(key)):
		stand_lid(key)

func lidded(views: Dictionary[String, MapRoomView]) -> Dictionary[String, MapRoomView]:
	if roofs_dirty.is_empty():
		return views
	var whole: Dictionary[String, MapRoomView] = {}
	for id: String in views:
		var key: String = "" if window.catalogue.layout.realised(id) else window.buildings.key_of(id)
		if key.is_empty() or stands(key):
			whole[id] = views[id]
	return whole

func sync_roofs(keep_old: bool = false) -> void:
	roof_changes += 1
	var wanted: Dictionary[String, bool] = keys_wanted()
	for key: String in roofs.keys():
		if not wanted.has(key):
			roofs_dirty[key] = true
			continue
		if roof_stale(key) and not (keep_old and stale_roofs.has(key)):
			roofs_dirty[key] = true
	for key: String in wanted:
		if not roofs.has(key):
			roofs_dirty[key] = true
	stand_over_body()
	for roof: MapRoof in roofs.values():
		roof.fit(window.views, window.catalogue)

func keys_of(rooms: Dictionary) -> Dictionary[String, bool]:
	var layout: MapLayout = window.catalogue.layout
	return window.buildings.keys_among(rooms.keys().filter(func(id: String) -> bool: return not layout.realised(id)))

func keys_wanted() -> Dictionary[String, bool]:
	var wanted: Dictionary[String, bool] = keys_of(window.far_rooms)
	wanted.merge(keys_of(window.views))
	var layout: MapLayout = window.catalogue.layout
	for id: String in window.far_houses:
		var key: String = "" if layout.realised(id) else window.buildings.key_held(id)
		if not key.is_empty():
			wanted[key] = true
	return wanted

func follow_far() -> void:
	var wanted: Dictionary[String, bool] = keys_wanted()
	for key: String in wanted:
		if not roofs.has(key):
			roofs_dirty[key] = true
	for key: String in roofs:
		if not wanted.has(key):
			roofs_dirty[key] = true

func stands_in_detail(roof: MapRoof) -> bool:
	for id: String in roof.rooms:
		if window.views.has(id) or window.near_houses.has(id):
			return true
	return false

func lay_lid(roof: MapRoof, cluster: Dictionary) -> void:
	var placed: Transform3D = LidPlacement.of_house(window.catalogue, cluster, window.active_frame, window.origin)
	roof.position = placed.origin
	roof.scale = placed.basis.get_scale()

func add_roof(key: String, made: HouseDraft = null) -> void:
	var level: int = roof_level(key)
	var top: int = top_storey()
	var cluster: Dictionary = lid_cluster(key)
	if cluster.is_empty():
		return
	var roof := MapRoof.new()
	roof.draft = made
	roof.map_catalogue = window.catalogue
	roof.map_overlay = window.overlay
	window.add_child(roof)
	lay_lid(roof, cluster)
	roof.build(cluster, roof_look(str(cluster["anchor"])))
	if window.active_frame == MapLayout.WORLD:
		ModelFooting.support_house(roof, window.catalogue.layout, window.origin)
	MaterialLibrary.keep_under(roof)
	roof.set_meta("level", level)
	roof.set_meta("over_drawn", level + 1 <= top)
	roof.set_meta("covers", covers_of(key))
	roof.set_meta(SEEN_AS, HouseKitRoofs.seen_as(window.catalogue, TypedRead.arr(window.buildings.building(key), "rooms")))
	roofs[key] = roof
	roof_changes += 1
	follow_turf_walls(window, roof, roof.holds(window.current))

func lid_cluster(key: String) -> Dictionary:
	var level: int = roof_level(key)
	var cluster: Dictionary = BuildingIndex.on_level(window.buildings.building(key), level, top_storey(), window.catalogue.layout, window.lids_seen())
	if cluster.is_empty() or BuildingIndex.unwalled(window.catalogue, TypedRead.text(cluster, "anchor")) \
			or BridgeModel.roofs_itself(window.catalogue, TypedRead.arr(cluster, "rooms")) or walked_over(key, cluster, level):
		return {}
	return cluster

## Whether a building roofed on a level under the body's (roof_level(): the town under a wall walk) has rooms of the
## next storey of its frame standing on it, other than its own: its roof is walked, and those rooms are its top, with no
## lid of its own under their floors. The Last Bridge Fortress's gatehouse (MAPEDIT.16): Above the Gatehouse, its roof
## and the Western Battlements stand over its armoury and its second floor, and seen from the tower's top a pitched lid
## over those stood up through them.
func walked_over(key: String, cluster: Dictionary, level: int) -> bool:
	if level >= window.horizon.level or bears_walk(cluster):
		return false
	var layout: MapLayout = window.catalogue.layout
	for cell: Variant in cluster["cells"]:
		for room: Variant in layout.rooms_at(window.active_frame, (cell as Vector3i) + Vector3i(0, 0, 1)):
			if not window.buildings.belongs(str(room), key):
				return true
	return false

func bears_walk(cluster: Dictionary) -> bool:
	var crowns := BuildingIndex.resolved(window.catalogue, "crowns")
	return TypedRead.flag(TypedRead.dict(crowns, TypedRead.text(cluster, "anchor")), "walked")

func covers_of(key: String) -> Array[bool]:
	return BuildingIndex.covers(window.buildings.building(key), window.catalogue.layout, window.lids_seen())

func follow_covers() -> void:
	for key: String in roofs.keys():
		if roofs[key].get_meta(SEEN_AS, []) != HouseKitRoofs.seen_as(window.catalogue, TypedRead.arr(window.buildings.building(key), "rooms")):
			roofs_dirty[key] = true
			continue
		var was := TypedRead.arr_of(roofs[key].get_meta("covers", []))
		if was.is_empty() or was == covers_of(key):
			continue
		roofs_dirty[key] = true
		if BuildingIndex.under_rooms(lid_cluster(key)):
			stand_lid(key)

func top_storey() -> int:
	if window.view_regime() == ViewRegime.EYES and window.catalogue != null and window.catalogue.room_table.has(window.current) \
			and StoreyRead.below_shown(window.catalogue.layout, window.catalogue.layout.frame_of(window.current)):
		return maxi(window.horizon.level, StoreyRead.highest_storey(window.catalogue.layout, window.catalogue.layout.frame_of(window.current)))
	return window.house_top()

## The level a building's lid stands on: the body's (the distant map's level), as a building is cut open at the storey
## the body is on; but a building of the town under a wall walk (FIX.71: the window draws the storeys from
## `lowest_storey` up to the body's) is roofed on its own highest level among them, so that the town seen from its wall
## has its roofs.
func roof_level(key: String) -> int:
	var level: int = window.house_top()
	if window.lowest_storey >= level:
		return level
	var highest: int = window.lowest_storey - 1
	var cluster := window.buildings.building(key)
	var cells := TypedRead.arr(cluster, "cells")
	var seen: BuildingIndex.Seen = window.lids_seen() if level > window.horizon.level else null
	for i: int in cells.size():
		var z: int = (cells[i] as Vector3i).z
		if z <= level and z >= window.lowest_storey and z > highest:
			if z > window.horizon.level and seen != null and not seen.shows(window.catalogue.layout, str(cluster["rooms"][i])):
				continue
			highest = z
	return highest if highest >= window.lowest_storey else window.horizon.level

func roof_stale(key: String) -> bool:
	if not roofs.has(key):
		return false
	var level: int = roof_level(key)
	if stale_roofs.has(key) or int(roofs[key].get_meta("level", window.horizon.level)) != level:
		return true
	if roofs[key].get_meta("covers", []) != covers_of(key) or roofs[key].get_meta(SEEN_AS, []) != HouseKitRoofs.seen_as(window.catalogue, TypedRead.arr(window.buildings.building(key), "rooms")):
		return true
	if bool(roofs[key].get_meta("over_drawn", false)) == (level + 1 <= top_storey()):
		return false
	return (window.buildings.building(key).get("capped", []) as Array).has(true) or lid_cluster(key).is_empty()

func resident(key: String) -> bool:
	for room: Variant in window.buildings.building(key).get("rooms", []):
		if window.views.has(str(room)) or window.far_rooms.has(str(room)) or window.far_houses.has(str(room)):
			return true
	return false

func sync_roofs_near(keys: Dictionary[String, bool], made: HouseDraft = null) -> void:
	roof_changes += 1
	for key: String in keys:
		var held: bool = resident(key)
		if roof_stale(key):
			var stale: MapRoof = roofs[key]
			window.remove_child(stale)
			stale.queue_free()
			roofs.erase(key)
			stale_roofs.erase(key)
		if held and not roofs.has(key):
			add_roof(key, made)
		elif not held and roofs.has(key):
			var old: MapRoof = roofs[key]
			window.remove_child(old)
			old.queue_free()
			roofs.erase(key)
		if roofs.has(key):
			roofs[key].fit(window.views, window.catalogue)
		if held and not roofs.has(key):
			lidless[key] = true
		else:
			lidless.erase(key)

func space_lids() -> Array[MapRoof]:
	var lids: Array[MapRoof] = []
	for root: LocalSpaceRoot in local_spaces.space_roots.values():
		if not is_instance_valid(root):
			continue
		for lid: MapRoof in root.roofs.values():
			if is_instance_valid(lid):
				lids.append(lid)
	return lids

func fit_space_lids(ids: Array[String]) -> void:
	if ids.is_empty():
		return
	for lid: MapRoof in space_lids():
		if ids.any(func(id: String) -> bool: return id in lid.rooms):
			lid.fit(window.views, window.catalogue)

func fit_arrived_lids() -> void:
	for lid: MapRoof in space_lids():
		lid.fit(window.views, window.catalogue)

## What colour a building's lid comes out, in its region's own palette.
##
## `tint` and `saturation` are what the pack's own roof pieces are drawn through; `roof` and
## `gable` are the flat colours the plain geometry falls back on without the pack. Both are
## washed towards white first: a region's palette is chosen for rock and vegetation, and a
## Grey Havens grey straight through a roof leaves a dark slab where a house should be.
func roof_look(id: String) -> Dictionary:
	var colours: Array = Palette.for_room(window.overlay.resolve(window.catalogue, id))
	var wash: Color = (colours[0] as Color).lerp(Color.WHITE, 0.5)
	return {
		"tint": colours[0], "saturation": float(colours[1]),
		"roof": Color(0.63, 0.47, 0.33) * wash, "gable": Color(0.58, 0.53, 0.45) * wash,
	}

## Shows the ceilings over the window's roofed rooms, for the first-person view, or hides them. `lazily` (the view's
## toggle, MapExplorer.set_first_person()) builds at once only those of the room the body stands in and the rooms
## its exits lead to (ceilings_near()), and shows those built before; the rest wait in ceilings_pending, nearest
## first, for the window's frames (build_waiting_ceilings()): all of them at once were 57-63 ms of the toggle's
## frame in Bree. The rooms the window builds meanwhile get theirs as they are built (create_room()).
func set_ceilings(on: bool, lazily: bool = false) -> void:
	ceilings = on
	ceilings_pending.clear()
	var near: Dictionary[String, bool] = {}
	if on and lazily:
		near = ceilings_near()
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		view.overhead = window.over_head(id)
		if on and lazily and view.ceiling == null and not near.has(id):
			if view.ceiled:
				ceilings_pending.append(id)
			continue
		view.set_ceiling(on and not window.turf_walled(id))   # none under a house model while the body is outside (show_ceilings())
	order_ceilings()

## The rooms whose ceilings are still to be built (set_ceilings()), nearest the body first.
var ceilings_pending: Array[String] = []

func ceilings_near() -> Dictionary[String, bool]:
	var near: Dictionary[String, bool] = {window.current: true}
	if window.catalogue == null or not window.catalogue.room_table.has(window.current):
		return near
	for direction: String in ["north", "east", "south", "west", "up", "down"]:
		for target: String in window.catalogue.room_table.leads(window.current, direction):
			near[target] = true
	return near

## Puts the ceilings waiting in the window's order, nearest the body first, and builds the one over the room the body
## stands in now (refresh()).
func order_ceilings() -> void:
	if ceilings_pending.is_empty():
		return
	if window.views.has(window.current) and window.views[window.current].ceiling == null:
		window.views[window.current].set_ceiling(true)
	var waiting: Dictionary[String, bool] = {}
	for id: String in ceilings_pending:
		waiting[id] = true
	var ordered: Array[String] = []
	for id: String in window.desired:
		if waiting.has(id):
			ordered.append(id)
			waiting.erase(id)
	# Rooms the window no longer holds are dropped: they are retired, or kept hidden with a frame left, which
	# show_frame() asks for again.
	ceilings_pending = ordered

## Builds the ceilings waiting (ceilings_pending), one at least and more until the microsecond `until` (the fill's
## share of the frame's budget, _process()); all of them for `until` < 0. How many were built.
func build_waiting_ceilings(until: int) -> int:
	var done: int = 0
	while not ceilings_pending.is_empty() and ceilings:
		if until >= 0 and done > 0 and Time.get_ticks_usec() >= until:
			return done
		var view: MapRoomView = window.views.get(ceilings_pending.pop_front())
		if view == null or not is_instance_valid(view) or view.ceiling != null:
			continue
		view.set_ceiling(true)
		done += 1
	ceilings_pending.clear()
	return done

var roof_changes: int = 0

## The lids changed (another frame drawn, the lids made again): what WallFade looked at them for is stale.
func lids_changed() -> void:
	lidless.clear()
	roof_changes += 1

func update_roofs(camera: Camera3D, focus: Vector3) -> void:
	var opens: bool = window.transparent_walls and window.view_regime() != ViewRegime.EYES
	var eye: Vector3 = camera.get_camera_transform().origin
	var floor_y: float = storey_floor(window, window.current)
	for key: String in roofs:
		var roof: MapRoof = roofs[key]
		if over_body(roof):
			open_lid(roof, true, roof.holds(window.current), opens, camera, focus, false, floor_y)
			follow_turf_walls(window, roof, true)
			follow_way_lids(window.views, roof, true, window.catalogue)
			continue
		if not stands_in_detail(roof):
			open_lid(roof, false, false, opens, camera, focus, covers_figure(roof, eye, focus), floor_y)
			follow_way_lids(window.views, roof, false, window.catalogue)
			continue
		var inside: bool = roof.holds(window.current)
		open_lid(roof, false, inside, opens, camera, focus, not inside and covers_figure(roof, eye, focus), floor_y)
		follow_turf_walls(window, roof, inside)
		follow_way_lids(window.views, roof, inside, window.catalogue)
	if camera.is_inside_tree():
		for house: Node in camera.get_tree().get_nodes_in_group(MapRoof.STANDING_HOUSE):
			var standing := house as MapRoof
			standing.set_faded(opens and standing.blocks(eye, focus))
	update_shells(eye, opens)
	for cell: Vector3i in window.masses:
		var mass: Node3D = window.masses[cell]
		var lid: MapRoof = TypedRead.meta(mass, &"lid") as MapRoof
		var walls: MeshInstance3D = mass.get_node_or_null("Walls") as MeshInstance3D
		if lid == null or walls == null:
			continue
		var in_way: bool = opens and lid.blocks(eye, focus)
		lid.set_faded(in_way)
		PieceSurfaces.fade(walls, PieceSurfaces.IN_WAY, in_way)

## The shells (shells_of()) hidden now.
var hidden_shells: Array[Node3D] = []
## How tall over the floor a prop must enclose the room's middle to be a shell: well over a body's head.
const SHELL_HEAD: float = 2.0
const SHELL_TALL: float = 8.0

func update_shells(eye: Vector3, opens: bool) -> void:
	var hidden: Array[Node3D] = []
	var current: MapRoomView = window.view_of(window.current) if not window.current.is_empty() else null
	if current != null and opens:
		hidden.append_array(shells_of(current))
		for side: int in range(4):
			for other: String in window.catalogue.layout.beside(window.current, side):
				var view: MapRoomView = window.view_of(other)
				if view == null:
					continue
				for shell: Node3D in shells_of(view):
					if (shell.get_meta("shell_box") as AABB).grow(0.5).has_point(eye):
						hidden.append(shell)
	for shell: Node3D in hidden_shells:
		if is_instance_valid(shell) and not shell in hidden:
			open_shell(shell, false, 0.0)
	var floor_y: float = current.global_position.y if current != null else eye.y
	for shell: Node3D in hidden:
		open_shell(shell, true, floor_y)
	hidden_shells = hidden

const TowerPassages = preload("res://src/runtime/rooms/tower_passages.gd")
const LID_OVER: float = 3.4
const BASE_UNDER: float = 0.25
const SHELL_FLOOR_STEP: float = 0.05
static func open_shell(shell: Node3D, open: bool, floor_y: float) -> void:
	var floor_step: float = snappedf(floor_y, SHELL_FLOOR_STEP)
	var values: Dictionary[StringName, Variant] = {&"cut_y": floor_step + LID_OVER, &"cut_below": floor_step + BASE_UNDER}
	for node: Node in shell.find_children("*", "MeshInstance3D", true, false):
		if not node.has_meta(TowerPassages.LINING):
			PieceSurfaces.claim(node as MeshInstance3D, PieceSurfaces.SHELL, values if open else null)

const SHELLS: StringName = &"shells"
static func shells_of(view: MapRoomView) -> Array[Node3D]:
	var props: Node3D = view.get_node_or_null("Props") as Node3D
	if view.has_meta(SHELLS) and int(view.get_meta("shells_of", 0)) == (props.get_instance_id() if props != null else 0):
		return view.get_meta(SHELLS)
	var found: Array[Node3D] = []
	if props != null:
		var middle: Vector3 = view.global_position
		for holder: Node in props.get_children():
			if not holder is Node3D or holder.name == &"bridge" or holder.has_meta(TreeStand.FOOT):
				continue
			var box := AABB()
			var first: bool = true
			for mesh: Node in (holder as Node3D).find_children("*", "MeshInstance3D", true, false):
				var each: AABB = (mesh as MeshInstance3D).global_transform * (mesh as MeshInstance3D).get_aabb()
				box = each if first else box.merge(each)
				first = false
			if not first and box.size.y >= SHELL_TALL and box.has_point(middle + Vector3.UP * SHELL_HEAD) \
					and box.has_point(middle + Vector3.UP * 0.5):
				holder.set_meta("shell_box", box)
				found.append(holder as Node3D)
	view.set_meta(SHELLS, found)
	view.set_meta("shells_of", props.get_instance_id() if props != null else 0)
	return found

static func storey_floor(of_window: MapWindow, current: String) -> float:
	var view: MapRoomView = of_window.view_of(current) if of_window != null and not current.is_empty() else null
	return view.global_position.y if view != null else -INF

var _own: Dictionary[String, float] = {}
var _own_for: Array = []

func own_building() -> Dictionary[String, float]:
	var seen: Array = [window.current, window.view_regime(), roof_changes, window.views_serial, roofs.size()]
	for root: LocalSpaceRoot in local_spaces.space_roots.values():
		if is_instance_valid(root):
			seen.append(root.lids_key())
	if seen != _own_for:
		_own_for = seen
		_own = building_round(window.current)
	return _own

func building_round(current: String) -> Dictionary[String, float]:
	var own: Dictionary[String, float] = {}
	if window.view_regime() == ViewRegime.EYES or current.is_empty():
		return own
	var rooms: Array[String] = []
	var kept: Array[String] = []
	var lids: Array[MapRoof] = space_lids()
	lids.append_array(roofs.values())
	for lid: MapRoof in lids:
		if lid.holds(current):
			var held: Array[String] = kept if lid.keeps_inside else rooms
			held.append_array(lid.rooms)
			held.append_array(lid.capped_by)
			held.append_array(Array(lid.drawn_with))
	for root: LocalSpaceRoot in local_spaces.space_roots.values():
		if is_instance_valid(root) and root.under_shell(current):
			rooms.append_array(root.wanted)
	if window.catalogue != null and BakedRooms.indoor(window.catalogue, current):
		rooms.append(current)
	var floor_y: float = storey_floor(window, current)
	for id: String in rooms:
		if kept.has(id):
			continue
		var view: MapRoomView = window.view_of(id)
		if view != null:
			own[id] = maxf(view.global_position.y, floor_y)
		elif is_finite(floor_y):
			own[id] = floor_y
	return own

var faded_rooms: Dictionary = {}
var kit_faded_rooms: Dictionary = {}
var over_rooms: Dictionary[String, bool] = {}

func over_body(roof: MapRoof) -> bool:
	if over_rooms.is_empty():
		return false
	for id: String in roof.rooms:
		if over_rooms.has(id):
			return true
	return false

static func open_lid(roof: MapRoof, over: bool, inside: bool, see_through: bool, camera: Camera3D, focus: Vector3, in_way: bool,
		floor_y: float) -> void:
	var eye: Vector3 = camera.get_camera_transform().origin
	roof.take_off(over or inside)
	var own: bool = inside and not roof.keeps_inside
	var fade: bool = in_way
	if over:
		fade = not roof.walls_stand() or roof.blocks(eye, focus)
	elif inside:
		fade = roof.front_blocks(eye, focus) or roof.keeps_inside and roof.walls_stand() and roof.blocks(eye, focus)
	roof.set_faded(see_through and fade, roof.low_edge(floor_y) if own else Palette.STOREY_UNCUT)
	roof.open_walls(camera, focus, see_through and own and roof.walls_stand(), floor_y)

func crowned_rooms() -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	for roof: MapRoof in roofs.values():
		for id: String in roof.rooms if roof.walls_room else roof.walled_rooms:
			found[id] = true
	return found

func undrawn(rooms: PackedStringArray) -> bool:
	var housed := false
	for id: String in rooms:
		var lid: MapRoof = window.lid_of(id)
		if lid != null and lid.draws_walls_of(id):
			return false
		if lid == null:
			var key: String = window.buildings.key_of(id)
			if key.is_empty() or BridgeModel.roofs_itself(window.catalogue, TypedRead.arr(window.buildings.building(key), "rooms")):
				continue
		housed = true
	return housed

func walls_state() -> int:
	var lids: Array[MapRoof] = space_lids()
	lids.append_array(roofs.values())
	var state := 0
	for lid: MapRoof in lids:
		if lid.draws_walls() or (not lid.bodied.is_empty() and lid.visible and not lid.taken_inside):
			state = state * 31 + lid.get_instance_id()
	return state

static func lid_covers(roof: MapRoof, eye: Vector3, focus: Vector3) -> bool:
	return roof.blocks(eye, focus) and (not roof.has_meta("turf_model") or SightCone.Model.covers_figure(roof.pieces, eye, focus))

func covers_figure(roof: MapRoof, eye: Vector3, focus: Vector3) -> bool:
	return lid_covers(roof, eye, focus) or not roof.has_meta("turf_model") and walls_faded(roof)

func walls_faded(roof: MapRoof) -> bool:
	for id: String in roof.rooms:
		if faded_rooms.has(id) or kit_faded_rooms.has(id):
			return true
	return false

## The frame is being put away (MapWindow.hide_frame()): its lids, and those still to be looked at, go into `state`.
func stash(state: FrameState) -> void:
	let_go_draft()
	state.roofs = roofs
	state.stale_roofs = stale_roofs
	state.roofs_dirty = roofs_dirty

## The frame is shown again (MapWindow.show_frame()): its lids are the window's.
func restore(state: FrameState) -> void:
	roofs = state.roofs
	stale_roofs = state.stale_roofs
	roofs_dirty = state.roofs_dirty

## The ceilings of the rooms under a house model (a hobbit-house's, a Dunlending round house's: MapRoof.build_turf_model()), shown
## (where ceilings are: the first-person view) with their walls while the body is in them only: a room's square boards on beams stood round 12998's round hut 13393 under its
## thatch (the user, 2026-11-07). LocalSpaceRoot.update_lids() asks the same for a miniature's lids.
## The walls of the rooms under a house model (MapRoof.build_turf_model()) stand while the body is in them only
## (MapWindow.turf_walled()): when that changes, and once when the lid is built, its rooms and the rooms beside them are
## asked again which walls they show (MapWindow.update_owners()), their ceilings with them. One rule for the window's
## lids and a miniature's (LocalSpaceRoot.add_lid_for(), update_lids()), asked where the lid is built as well as by the
## camera's pass over the lids: a window no camera looks through (the window made afresh in tests/instance_cache_smoke.gd)
## kept the walls its rooms showed before their lid stood, where the game's window hid them (FIX.761).
static func follow_turf_walls(window: MapWindow, roof: MapRoof, inside: bool) -> void:
	if not roof.has_meta("turf_model") or (roof.has_meta("walls_shown") and bool(roof.get_meta("walls_shown")) == inside):
		return
	roof.set_meta("walls_shown", inside)
	show_ceilings(window, roof, inside)
	if window == null or window.catalogue == null:
		return
	var touched: Dictionary[String, bool] = {}
	for id: String in roof.rooms:
		touched[id] = true
		for side: int in range(4):
			for other: Variant in window.catalogue.layout.beside(id, side):
				touched[str(other)] = true
	for id: String in touched:
		if window.views.has(id):
			window.update_owners(id)

static func follow_way_lids(views: Dictionary, roof: MapRoof, inside: bool, catalogue: MapCatalogue = null) -> void:
	var shown: bool = roof.keeps_inside or not inside
	for id: String in roof.rooms:
		var view: MapRoomView = views.get(id) as MapRoomView
		var lid: Node3D = view.get_node_or_null(RoomExits.HATCH + "up") as Node3D if view != null and is_instance_valid(view) else null
		if lid != null:
			lid.visible = shown
		# A model replaces the entire interior outside. Its down hatch can
		# sit beyond the miniature footprint even when the floor is hidden.
		if is_instance_valid(view) and roof.has_meta("turf_model"):
			HouseInside.follow(view, catalogue, inside)
			view.show_shade(inside)
		if is_instance_valid(view) and roof.has_meta("turf_model") and not roof.keeps_inside:
			var hatch := view.get_node_or_null(RoomExits.HATCH + "down") as Node3D
			if hatch != null:
				hatch.visible = inside

static func show_ceilings(window: MapWindow, roof: MapRoof, inside: bool) -> void:
	for id: String in roof.rooms:
		var view: MapRoomView = window.views.get(id) as MapRoomView if window != null else null
		if view != null:
			view.set_ceiling(window.ceilings_shown() and inside and not roof.keeps_inside)
