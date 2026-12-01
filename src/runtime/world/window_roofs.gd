class_name WindowRoofs
extends RefCounted
## The lids and ceilings of a MapWindow, moved out of MapWindow (R3 of docs/tasks/optimize/PLAN.md): one lid per
## building with any of its rooms drawn (sync_roofs(), sync_roofs_near()), where it stands and how it looks, the
## lids waiting to be synced and those a reload kept, which lids are in the camera's way (update_roofs()), and the
## ceilings of roofed and underground rooms for the first-person view (set_ceilings()). It owns the lids (`roofs`,
## `stale_roofs`, `roofs_dirty`: they go into the cache with their frame, MapWindow.hide_frame(), show_frame()),
## the count of the lids' changes the camera's pass reads, and the ceilings' switch and queue.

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
	local_spaces = null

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

## Syncs the lids waiting (roofs_dirty, sync_roofs_near()), oldest first: one at least and more until the
## microsecond `until` (the lids' share of the frame's budget, _process()); all of them for `until` < 0. How many
## were synced.
func sync_dirty_roofs(until: int) -> int:
	var done: int = 0
	for key: String in roofs_dirty.keys():
		if until >= 0 and done > 0 and Time.get_ticks_usec() >= until:
			return done
		roofs_dirty.erase(key)
		var one: Dictionary[String, bool] = {key: true}
		sync_roofs_near(one)
		done += 1
	return done

## One lid per building with any of its rooms resident.
##
## Kept while any part of it is, and built from the map rather than from the built rooms, so
## a building reaching past the edge of the window still gets the whole of its roof and does
## not grow the rest of it as the character walks closer.
##
## `keep_old` (a frame shown again from the cache, resume_boundaries()) leaves the lids a reload or the frame's return
## marked to be built again (stale_roofs) standing until their building is synced in the frames after, as a reload
## from disk does, rather than building them all again in the step.
func sync_roofs(keep_old: bool = false) -> void:
	roof_changes += 1
	# Not over a miniature's rooms: their lids stand in the miniature's own frame (LocalSpaceRoot.add_lid_for()).
	var layout: MapLayout = window.catalogue.layout
	var wanted: Dictionary[String, bool] = window.buildings.keys_among(window.views.keys().filter(func(id: String) -> bool: return not layout.realised(id)))
	for key: String in roofs.keys():
		if wanted.has(key) and (not roof_stale(key) or (keep_old and stale_roofs.has(key))):
			continue
		var old: MapRoof = roofs[key]
		window.remove_child(old)
		old.queue_free()
		roofs.erase(key)
		stale_roofs.erase(key)
	for key: String in wanted:
		if roofs.has(key):
			continue
		add_roof(key)
	# Each lid clear of what its rooms turned out to be built with, as they are built. A lid
	# only measures a room once, so this costs nothing for the rooms it has already seen.
	for roof: MapRoof in roofs.values():
		roof.fit(window.views, window.catalogue)

## Where a building's lid stands and how wide (FIX.75). The lid is built cell by cell from its anchor room's cell
## (MapRoof.build()), so it stands at that cell, not where the anchor room is drawn: a room a hand put a quarter cell
## off its cell, or drawn smaller, took the whole lid with it, which overhung one side and fell short of the other
## (the Fish Quay, #1723, in the Grey Havens' patch). Then, in the frame drawn, the cells' box is fitted to the box
## of the rooms as drawn (MapLayout.rect_of()), east and north only, so that a building of rooms drawn smaller or
## larger than their cells is covered to its walls.
func lay_lid(roof: MapRoof, cluster: Dictionary) -> void:
	var placed: Transform3D = LidPlacement.lid_transform(window.catalogue.layout, cluster, window.active_frame, window.origin)
	roof.position = placed.origin
	roof.scale = placed.basis.get_scale()

## Builds the lid of one building, unless the building is unknown: over its rooms on the level the
## window draws (MapBuildings.on_level), so that a building whose storeys stand one over another
## is roofed on the storey drawn.
func add_roof(key: String) -> void:
	var level: int = roof_level(key)
	var top: int = top_storey()
	var cluster: Dictionary = MapBuildings.on_level(window.buildings.building(key), level, top, window.catalogue.layout)
	if cluster.is_empty() or walked_over(key, cluster, level):
		return
	var roof := MapRoof.new()
	roof.map_catalogue = window.catalogue
	roof.map_overlay = window.overlay
	window.add_child(roof)
	lay_lid(roof, cluster)
	roof.build(cluster, roof_look(str(cluster["anchor"])))
	MaterialLibrary.keep_under(roof)
	roof.set_meta("level", level)
	roof.set_meta("over_drawn", level + 1 <= top)
	roofs[key] = roof
	roof_changes += 1
	follow_turf_walls(window, roof, window.current in roof.rooms)

## Whether a building roofed on a level under the body's (roof_level(): the town under a wall walk) has rooms of the
## next storey of its frame standing on it, other than its own: its roof is walked, and those rooms are its top, with no
## lid of its own under their floors. The Last Bridge Fortress's gatehouse (MAPEDIT.16): Above the Gatehouse, its roof
## and the Western Battlements stand over its armoury and its second floor, and seen from the tower's top a pitched lid
## over those stood up through them.
func walked_over(key: String, cluster: Dictionary, level: int) -> bool:
	if level >= window.horizon.level:
		return false
	var layout: MapLayout = window.catalogue.layout
	var own: Array = window.buildings.building(key).get("rooms", cluster["rooms"])
	for cell: Variant in cluster["cells"]:
		for room: Variant in layout.rooms_at(window.active_frame, (cell as Vector3i) + Vector3i(0, 0, 1)):
			if not own.has(str(room)):
				return true
	return false

## The highest storey the window draws (window_rooms()): the body's, or the top of its frame through the eyes in a
## space that shows what lies below. A room over a building covers it in place of a lid only on a storey up to this
## (MapBuildings.on_level(), MAPEDIT.33).
func top_storey() -> int:
	if window.eyes and window.catalogue != null and window.catalogue.rooms.has(window.current) \
			and Storeys.below_shown(window.catalogue.layout, window.catalogue.layout.frame_of(window.current)):
		return maxi(window.horizon.level, Storeys.highest_storey(window.catalogue.layout, window.catalogue.layout.frame_of(window.current)))
	return window.horizon.level

## The level a building's lid stands on: the body's (the distant map's level), as a building is cut open at the storey
## the body is on; but a building of the town under a wall walk (FIX.71: the window draws the storeys from
## `lowest_storey` up to the body's) is roofed on its own highest level among them, so that the town seen from its wall
## has its roofs.
func roof_level(key: String) -> int:
	var level: int = window.horizon.level
	if window.lowest_storey >= level:
		return level
	var highest: int = window.lowest_storey - 1
	for cell: Variant in window.buildings.building(key).get("cells", []):
		var z: int = (cell as Vector3i).z
		if z <= level and z >= window.lowest_storey and z > highest:
			highest = z
	return highest if highest >= window.lowest_storey else level

## Whether a lid was built for another level than the one drawn now, or kept by a reload from disk (stale_roofs), or
## while the storey over it was drawn and now is not (or the other way round) where a room of that storey stands over
## one of its cells (MapBuildings.on_level()'s `top`), and has to be built again.
func roof_stale(key: String) -> bool:
	if not roofs.has(key):
		return false
	var level: int = roof_level(key)
	if stale_roofs.has(key) or int(roofs[key].get_meta("level", window.horizon.level)) != level:
		return true
	if bool(roofs[key].get_meta("over_drawn", false)) == (level + 1 <= top_storey()):
		return false
	return (window.buildings.building(key).get("capped", []) as Array).has(true)

## sync_roofs() for only the buildings these keys name, the ones a change in the window came
## next to. The same lids come and go and are fitted as in a pass over every one of them, which
## cost about a millisecond in Bree on every step and every streamed room.
func sync_roofs_near(keys: Dictionary[String, bool]) -> void:
	roof_changes += 1
	for key: String in keys:
		var resident: bool = false
		for room: Variant in window.buildings.building(key).get("rooms", []):
			if window.views.has(str(room)):
				resident = true
				break
		if roof_stale(key):
			var stale: MapRoof = roofs[key]
			window.remove_child(stale)
			stale.queue_free()
			roofs.erase(key)
			stale_roofs.erase(key)
		if resident and not roofs.has(key):
			add_roof(key)
		elif not resident and roofs.has(key):
			var old: MapRoof = roofs[key]
			window.remove_child(old)
			old.queue_free()
			roofs.erase(key)
		if roofs.has(key):
			roofs[key].fit(window.views, window.catalogue)

## Fits the lids of the miniatures (LocalSpaceRoot.roofs, add_lid_for()) over any of the rooms `ids` as they are built: a
## miniature's lid was measured only when the body's storey changed (LocalSpaceRoot.follow()), before its rooms were built,
## and Gware's Retreat (17531) stood 0.23 into its walls. MapRoof.fit() measures each own room once, when it has its walls.
func fit_space_lids(ids: Array[String]) -> void:
	if ids.is_empty():
		return
	for root: LocalSpaceRoot in local_spaces.space_roots.values():
		if not is_instance_valid(root):
			continue
		for lid: MapRoof in root.roofs.values():
			if is_instance_valid(lid) and ids.any(func(id: String) -> bool: return id in lid.rooms):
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
			if view.sky != RoomSky.OPEN:
				ceilings_pending.append(id)
			continue
		view.set_ceiling(on and not window.turf_walled(id))   # none under a house model while the body is outside (show_ceilings())
	order_ceilings()

## The rooms whose ceilings are still to be built (set_ceilings()), nearest the body first.
var ceilings_pending: Array[String] = []

## The room the body stands in and the rooms its exits lead to, which the eyes see into first.
func ceilings_near() -> Dictionary[String, bool]:
	var near: Dictionary[String, bool] = {window.current: true}
	if window.catalogue == null or not window.catalogue.rooms.has(window.current):
		return near
	for direction: String in ["north", "east", "south", "west", "up", "down"]:
		for target: String in window.catalogue.targets(window.current, direction):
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
	roof_changes += 1

## Which lids are in the way.
##
## The one overhead comes off entirely: you are under it, and a see-through version of it
## would only haze the room you are standing in. Any other fades while it stands between the
## camera and the character, which is the same rule its walls follow and the reason a street
## does not disappear behind the houses on the near side of it -- or while it is simply near
## the character at close framing, because at that range a roof is what you are looking at
## whether or not it is strictly in the line of sight.
func update_roofs(camera: Camera3D, focus: Vector3) -> void:
	var eye: Vector3 = camera.get_camera_transform().origin
	for key: String in roofs:
		var roof: MapRoof = roofs[key]
		var inside: bool = window.current in roof.rooms
		roof.take_off(inside)
		follow_turf_walls(window, roof, inside)
		if inside:
			# What stays of it over the character -- a smial's front -- fades as a wall does.
			roof.set_faded(window.transparent_walls and roof.front_blocks(eye, focus))
			continue
		# A house drawn as a model (a smial's hill, a hand's house_model: Durin's Tower) fades only where its own surface covers the character,
		# as a place's icon does (ModelSight, FIX.624): its box (the tower's wide snow skirt) or its nearness faded it from the room beside it.
		var model: bool = roof.has_meta("turf_model")
		roof.set_faded(window.transparent_walls and (roof.blocks(eye, focus) and ModelSight.covers(roof.pieces, eye, focus) if model
			else roof.blocks(eye, focus) or walls_faded(roof)))
	update_shells(eye)
	# The closed building in a cell a room left (build_mass()) is in the way by the same rule, lid and walls: its lid
	# was no roof of `roofs` and never faded, and the one south of Small Chamber (5620, inside the ruined temple east
	# of the Last Bridge) filled the lower half of the play view (the off-screen pictures of 2026-10-08).
	for cell: Vector3i in window.masses:
		var mass: Node3D = window.masses[cell]
		var lid: MapRoof = mass.get_meta("lid", null) as MapRoof
		var walls: MeshInstance3D = mass.get_node_or_null("Walls") as MeshInstance3D
		if lid == null or walls == null:
			continue
		var in_way: bool = window.transparent_walls and lid.blocks(eye, focus)
		lid.set_faded(in_way)
		if bool(walls.get_meta("faded", false)) != in_way:
			walls.set_meta("faded", in_way)
			var opaque: Material = walls.get_meta("opaque_material") as Material
			walls.material_override = Chamber.translucent_copy(opaque) if in_way else opaque

## The shells (shells_of()) hidden now.
var hidden_shells: Array[Node3D] = []
## How tall over the floor a prop must enclose the room's middle to be a shell: well over a body's head.
const SHELL_HEAD: float = 2.0
const SHELL_TALL: float = 8.0

## A prop that encloses its own room (a mountain carved over a guild's hall, FEAT.285: Zirakzigil, Barazinbar,
## Bundushathur) is opened while the character is in that room, and while the camera is inside it from a room beside:
## from inside, its mesh stood round the camera as dark slabs and tears in every direction and cut the view short (the
## user, 2026-12-01). Hidden whole, the mountain vanished ("I dont like that the mountains in BM fully disappear, when you
## enter them"); so its lid goes and its walls stay, see-through (the user: "remove the \"lid\" and make walls semi
## transparent"): everything of it over LID_OVER above the character's floor is cut, the rest drawn at SHELL_ALPHA.
func update_shells(eye: Vector3) -> void:
	var hidden: Array[Node3D] = []
	var current: MapRoomView = window.view_of(window.current) if not window.current.is_empty() else null
	if current != null:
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
		open_shell(shell, true, floor_y + LID_OVER)
	hidden_shells = hidden

## How far over the character's floor an opened shell is cut (its lid gone above): over a body's head and a hall's door.
const LID_OVER: float = 3.4
## How much of an opened shell's walls shows.
const SHELL_ALPHA: float = 0.35
## One shader for every opened shell, made once (a shader made and dropped as the camera moved made the game wait on its
## compiling, Chamber.translucent_copy()).
static var _shell_shader: Shader

## Opens a shell (open: its own material swapped for a see-through one cut above `cut_y`, kept on each mesh as meta
## "shell_open" and made once) or closes it again (its own materials back).
static func open_shell(shell: Node3D, open: bool, cut_y: float) -> void:
	for node: Node in shell.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if not open:
			if mesh.has_meta("shell_open"):
				mesh.material_override = mesh.get_meta("shell_own") as Material
			continue
		if not mesh.has_meta("shell_open"):
			mesh.set_meta("shell_own", mesh.material_override)
			mesh.set_meta("shell_open", shell_material(mesh))
		var cut := mesh.get_meta("shell_open") as ShaderMaterial
		cut.set_shader_parameter("cut_y", cut_y)
		mesh.material_override = cut

## The see-through, lidless twin of a shell mesh's own look: its first surface's colour and picture.
static func shell_material(mesh: MeshInstance3D) -> ShaderMaterial:
	if _shell_shader == null:
		_shell_shader = Shader.new()
		_shell_shader.code = """shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform bool has_tex = false;
uniform float cut_y = 0.0;
uniform float alpha = 0.35;
varying float world_y;
void vertex() { world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() {
	if (world_y > cut_y) { discard; }
	vec4 colour = albedo_color * (has_tex ? texture(albedo_tex, UV) : vec4(1.0));
	ALBEDO = colour.rgb;
	ALPHA = alpha;
	ROUGHNESS = 0.9;
}
"""
	var cut := ShaderMaterial.new()
	cut.shader = _shell_shader
	cut.set_shader_parameter("alpha", SHELL_ALPHA)
	var own := mesh.get_active_material(0) as BaseMaterial3D
	if own != null:
		cut.set_shader_parameter("albedo_color", own.albedo_color)
		if own.albedo_texture != null:
			cut.set_shader_parameter("albedo_tex", own.albedo_texture)
			cut.set_shader_parameter("has_tex", true)
	return cut

## The props of a room that enclose its middle from the floor to over a body's head and stand SHELL_TALL or more: the
## room is inside them. Found once a view (its meta "shells").
static func shells_of(view: MapRoomView) -> Array[Node3D]:
	var props: Node3D = view.get_node_or_null("Props") as Node3D
	if view.has_meta("shells") and int(view.get_meta("shells_of", 0)) == (props.get_instance_id() if props != null else 0):
		return view.get_meta("shells")
	var found: Array[Node3D] = []
	if props != null:
		var middle: Vector3 = view.global_position
		for holder: Node in props.get_children():
			if not holder is Node3D:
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
	view.set_meta("shells", found)
	view.set_meta("shells_of", props.get_instance_id() if props != null else 0)
	return found

## The rooms with a wall faded, their own (WallFade.faded_rooms) and the bake's kit walls (WallFade.kit_faded_rooms): WallFade hands them over
## before it looks at the lids (update_roofs()).
var faded_rooms: Dictionary = {}
var kit_faded_rooms: Dictionary = {}

## Whether a wall of a room `roof` covers is faded (a room's own, WallFade, or the bake's kit wall, SideKitDraw): its lid fades with it, never
## a solid roof over see-through walls (MAPEDIT.789: "this houses roof is flying in the air").
func walls_faded(roof: MapRoof) -> bool:
	for id: String in roof.rooms:
		if faded_rooms.has(id) or kit_faded_rooms.has(id):
			return true
	return false

## The frame is being put away (MapWindow.hide_frame()): its lids, and those still to be looked at, go into `state`.
func stash(state: FrameState) -> void:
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

static func show_ceilings(window: MapWindow, roof: MapRoof, inside: bool) -> void:
	for id: String in roof.rooms:
		var view: MapRoomView = window.views.get(id) as MapRoomView if window != null else null
		if view != null:
			view.set_ceiling(window.ceilings_on() and inside and not roof.house_inside)     # the model is its ceiling (ADR 0093)
