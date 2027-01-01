# tier: fast
extends "res://tests/test_support.gd"

const FRONTS_MOST: int = 24
const TURNS_MOST: int = 3000

var failed: bool = false
var longest: int = 0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var spaces: Array[String] = fronts()
	check(not spaces.is_empty(), "the shipped house fronts are found")
	for space: String in spaces:
		await same_either_way(space)
	another_front(spaces)
	taken_once(spaces[0])
	var map: MapCatalogue = front_map(spaces)
	check(await await_frames_until(func() -> bool:
		KitLoad.poll()
		return HouseKitCrown.warm_gems(map.gem_drafts, HouseKitCrown.gem_ids(), Time.get_ticks_usec()).is_empty()),
		"the gem drafts, which the warmer begins with any map, are whole")
	await handed_on(map, spaces)
	await quiet_house_handed_on(map)
	await handed_to_shell(spaces, map.gem_drafts)
	await handed_to_legend(spaces, map.gem_drafts)
	kept_while_awaited(map, spaces)
	let_go_running(map, spaces[0])
	print("the longest main-thread step of a house front laid ahead: %.1f ms" % (longest / 1000.0))
	if longest > FrameBudget.SLICE_CAP_USEC:
		push_warning("one step of a house front held the main thread %.1f ms" % (longest / 1000.0))
	end_test(1 if failed else 0)

func fronts() -> Array[String]:
	var all: Array[String] = []
	for path: String in HouseKitCrown.OUTER_FILES:
		for key: String in TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(path)), "spaces"):
			if not key.contains("|") and not source(key).is_empty():
				all.append(key)
	var picked: Array[String] = []
	var stride: int = maxi(1, ceili(float(all.size()) / FRONTS_MOST))
	for at: int in range(0, all.size(), stride):
		picked.append(all[at])
	return picked

func source(space: String) -> Dictionary:
	return HouseKitCrown.portal_source(null, space, {}, true)

func drafted(space: String) -> HouseDraft:
	var draft := HouseDraft.of_portal(space, source(space))
	for turn: int in TURNS_MOST:
		var started: int = Time.get_ticks_usec()
		var done: bool = draft.step(started)
		longest = maxi(longest, Time.get_ticks_usec() - started)
		if done:
			break
		KitLoad.poll()
		await process_frame
	check(draft.ready(), "the front is laid ahead in steps: " + space)
	return draft

func built(space: String, draft: HouseDraft) -> PortalIcon:
	var icon := PortalIcon.new()
	icon.portal_ahead = draft
	check(HouseKitCrown.build_portal(icon, space), "the front stands: " + space)
	return icon

func same_either_way(space: String) -> void:
	var draft: HouseDraft = await drafted(space)
	check(HouseDraft.portal_ready(draft, space, source(space)) == draft, "a front laid ahead is the one that is hung: " + space)
	var ahead: PortalIcon = built(space, draft)
	var direct: PortalIcon = built(space, null)
	same_nodes(ahead, direct, space)
	ahead.free()
	direct.free()

func same_nodes(ours: Node, theirs: Node, space: String) -> void:
	check_eq(ours.get_child_count(), theirs.get_child_count(), "as many pieces either way: " + space)
	for at: int in mini(ours.get_child_count(), theirs.get_child_count()):
		var one: Node = ours.get_child(at)
		var other: Node = theirs.get_child(at)
		check(one.get_class() == other.get_class() and one.get_meta_list() == other.get_meta_list(), "piece %d is the same kind: %s" % [at, space])
		if one is Node3D and other is Node3D:
			check((one as Node3D).transform == (other as Node3D).transform, "piece %d stands in the same place: %s" % [at, space])
		if one is MeshInstance3D and other is MeshInstance3D:
			same_mesh(one as MeshInstance3D, other as MeshInstance3D, "piece %d: %s" % [at, space])
		same_nodes(one, other, space)

func says(material: Material) -> Dictionary:
	var told: Dictionary = {"kind": material.get_class() if material != null else ""}
	var shaded := material as ShaderMaterial
	if shaded == null:
		return told.merged({"itself": material})
	told["shader"] = shaded.shader
	for row: Dictionary in shaded.shader.get_shader_uniform_list():
		told[row["name"]] = shaded.get_shader_parameter(StringName(str(row["name"])))
	return told

func same_mesh(one: MeshInstance3D, other: MeshInstance3D, told: String) -> void:
	check(says(one.material_override) == says(other.material_override), "the same material, " + told)
	if one.mesh == null or other.mesh == null:
		check(one.mesh == other.mesh, "a mesh either way, " + told)
		return
	check_eq(one.mesh.get_surface_count(), other.mesh.get_surface_count(), "as many surfaces, " + told)
	for surface: int in mini(one.mesh.get_surface_count(), other.mesh.get_surface_count()):
		check(shape_of(one.mesh, surface) == shape_of(other.mesh, surface), "the same shape, " + told)

func shape_of(mesh: Mesh, surface: int) -> Array:
	return mesh.surface_get_arrays(surface) if GpuReadback.is_shown(mesh) else GpuReadback.arrays(mesh, surface)

func another_front(spaces: Array[String]) -> void:
	if spaces.size() < 2:
		return
	var draft := HouseDraft.of_portal(spaces[0], source(spaces[0]), true)
	check(HouseDraft.portal_ready(draft, spaces[0], source(spaces[0])) != draft, "a front not laid yet is not hung")
	draft.lay()
	draft.laid = true
	check(HouseDraft.portal_ready(draft, spaces[1], source(spaces[1])) != draft, "a front laid for another house is not hung")
	check(HouseDraft.portal_ready(draft, spaces[0], source(spaces[1])) != draft, "a front laid from another plan is not hung")

func taken_once(space: String) -> void:
	var window := MapWindow.new()
	var draft := HouseDraft.of_portal(space, source(space), true)
	window.warmer.portal_drafts[StringName(space)] = draft
	check(window.take_portal_draft(StringName(space)) == null and window.warmer.portal_drafts.has(StringName(space)), "a front not laid yet stays with the warmer")
	draft.lay()
	draft.laid = true
	while not draft.step(Time.get_ticks_usec()):
		pass
	check(window.take_portal_draft(StringName(space)) == draft and window.warmer.portal_drafts.is_empty(), "a front laid ahead is handed over once")
	window.free()

func front_map(spaces: Array[String]) -> MapCatalogue:
	var map := MapCatalogue.new()
	map.index_room({"room_id": "1", "server_id": "", "name": "A field", "attributes": {}, "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["FIELD"], "description": ["Grass under the sky."], "sundeath": ["SUNDEATH"]}, "exits": {}})
	bake_made_up(map)
	for space: String in spaces:
		map.layout.frames.spaces[StringName(space)] = {"id": space, "display": "portal", "icon": "house"}
	return map

func warmed(map: MapCatalogue, overlay: MapOverlay) -> MapWindow:
	var window := MapWindow.new()
	window.catalogue = map
	window.overlay = overlay
	window.warmer.enabled = true
	window.warmer.follow(map, overlay)
	return window

func handed_on(map: MapCatalogue, spaces: Array[String]) -> void:
	var standing: Array[String] = spaces.filter(func(id: String) -> bool:
		return not LocalSpaceRoot.portal_source(map, StringName(id)).is_empty())
	check(not standing.is_empty(), "a shipped front stands without its rooms")
	if standing.is_empty():
		return
	var space := StringName(standing[0])
	var overlay := MapOverlay.new()
	var window: MapWindow = warmed(map, overlay)
	check(not window.warmer.shell_ready(space), "a house waits until its front is laid ahead")
	for turn: int in TURNS_MOST:
		KitLoad.poll()
		await process_frame
		if window.warmer.shell_ready(space):
			break
	var draft: HouseDraft = window.warmer.portal_drafts.get(space)
	check(draft != null and draft.ready(), "the warmer lays the front of a house that is to stand")
	var made: LocalSpaceRoot = root_of(map, window, space)
	made.add_icon(made.record)
	hangs_ahead(window, draft, made.icon, "the house")
	made.free()
	window.free()

func quiet_house_handed_on(map: MapCatalogue) -> void:
	var space := &"space:quiet"
	map.layout.frames.spaces[space] = {"id": space, "display": "portal", "icon": "village"}
	var window: MapWindow = warmed(map, MapOverlay.new())
	check(not window.warmer.shell_ready(space), "a village without a model waits until its quiet house is laid ahead")
	for turn: int in TURNS_MOST:
		KitLoad.poll()
		await process_frame
		if window.warmer.shell_ready(space):
			break
	var houses: Array[OutsideHouse] = window.warmer.outside_houses(space)
	check(houses.size() == 1 and houses[0].ready(), "the warmer lays the quiet house of a village")
	var ahead: LocalSpaceRoot = root_of(map, window, space)
	ahead.add_icon(ahead.record)
	if not houses.is_empty():
		hung_from(houses[0], ahead.icon.pieces, "the village")
	var bare := &"space:bare"
	map.layout.frames.spaces[bare] = {"id": bare, "display": "portal", "icon": "village", "outside": "none"}
	check(window.warmer.shell_ready(bare) and window.warmer.outside_houses(bare).is_empty(), "no house is laid for a village that stands nothing")
	window.warmer.drop_shells()
	var direct: LocalSpaceRoot = root_of(map, window, space)
	direct.add_icon(direct.record)
	same_nodes(ahead.icon, direct.icon, "the quiet house")
	ahead.free()
	direct.free()
	window.free()

func root_of(map: MapCatalogue, window: MapWindow, space: StringName) -> LocalSpaceRoot:
	var made := LocalSpaceRoot.new()
	made.catalogue = map
	made.overlay = window.overlay
	made.window = window
	made.space = space
	made.record = map.layout.space(space)
	root.add_child(made)
	return made

func hangs_ahead(window: MapWindow, draft: HouseDraft, icon: PortalIcon, told: String) -> void:
	check(icon != null, told + " stands")
	if icon == null or draft == null:
		return
	check(window.warmer.portal_drafts.is_empty() and icon.portal_ahead == null, told + " takes the front and nothing keeps its draft")
	hung_from(draft, icon.pieces, told)

func hung_from(draft: HouseDraft, pieces: Array[MeshInstance3D], told: String) -> void:
	var laid: Array = draft.pour.kinds.keys().map(func(key: String) -> Mesh: return draft.pour.mesh_of(key))
	var hung: Array = pieces.map(func(piece: MeshInstance3D) -> Mesh: return piece.mesh).filter(func(mesh: Mesh) -> bool: return laid.has(mesh))
	check(not hung.is_empty(), "and the front of %s is the one laid ahead: %d of %d shapes" % [told, hung.size(), laid.size()])

func handed_to_shell(spaces: Array[String], gems: Dictionary) -> void:
	var map: MapCatalogue = front_map(spaces)
	map.gem_drafts = gems
	var standing: Array[String] = []
	for id: String in spaces:
		var row: Dictionary = map.layout.frames.spaces[StringName(id)]
		row["display"] = "miniature"
		row["members"] = TypedRead.arr(HouseKitCrown.portal_plan(id), "rooms")
		if not LocalSpaceRoot.portal_source(map, StringName(id)).is_empty():
			standing.append(id)
	check(not standing.is_empty(), "a shipped front stands over the rooms it covers")
	if standing.is_empty():
		return
	var space := StringName(standing[0])
	var window: MapWindow = warmed(map, MapOverlay.new())
	var draft: HouseDraft = await drafted(standing[0])
	window.warmer.portal_drafts[space] = draft
	var made: LocalSpaceRoot = root_of(map, window, space)
	made.display = "miniature"
	made.build_shell()
	hangs_ahead(window, draft, made.shell, "the shell over its rooms")
	made.free()
	window.free()

func legend_lid(map: MapCatalogue, window: MapWindow, space: StringName) -> MapRoof:
	var made := LocalSpaceRoot.new()
	made.window = window
	made.configure(map, window.overlay, space, null, Vector3i.ZERO)
	root.add_child(made)
	var lid: MapRoof = made.roofs.get("1")
	check(lid != null, "a legend's house stands")
	return lid

func handed_to_legend(spaces: Array[String], gems: Dictionary) -> void:
	var map: MapCatalogue = front_map(spaces)
	map.gem_drafts = gems
	var space := StringName(spaces[0])
	map.layout.frames.spaces[space] = {"id": spaces[0], "display": SpaceSchema.LEGEND_HOME, "legend_house": true,
		"front": {"room": "1", "dir": "north", "to": "1"}, "members": ["1"]}
	var window: MapWindow = warmed(map, MapOverlay.new())
	for turn: int in TURNS_MOST:
		KitLoad.poll()
		await process_frame
		if window.warmer.shell_ready(space):
			break
	var draft: HouseDraft = window.warmer.portal_drafts.get(space)
	check(draft != null and draft.ready(), "the warmer lays a legend's house")
	if draft == null:
		window.free()
		return
	var ahead: MapRoof = legend_lid(map, window, space)
	check(window.warmer.portal_drafts.is_empty() and ahead.draft == null, "a legend's house takes its draft and nothing keeps it")
	hung_from(draft, ahead.pieces, "a legend's house")
	var direct: MapRoof = legend_lid(map, window, space)
	same_nodes(ahead, direct, "a legend's house")
	ahead.get_parent().free()
	direct.get_parent().free()
	window.free()

func kept_while_awaited(map: MapCatalogue, spaces: Array[String]) -> void:
	var overlay := MapOverlay.new()
	var window: MapWindow = warmed(map, overlay)
	var fronts: Dictionary[StringName, HouseDraft] = window.warmer.portal_drafts
	for space: String in spaces.slice(0, 3):
		fronts[StringName(space)] = HouseDraft.of_portal(space, source(space), true)
	fronts[&"no front"] = null
	window.local_spaces.spaces_waiting.append(StringName(spaces[0]))
	window.local_spaces.spaces_ahead.append([StringName(spaces[1])])
	window.local_spaces.drop_unawaited_fronts()
	check_eq(fronts.keys(), [StringName(spaces[0]), StringName(spaces[1])], "only the fronts of houses still awaited are kept")
	window.warmer.follow(map, overlay)
	check_eq(fronts.size(), 2, "they stay while the map is the same")
	var another := MapCatalogue.new()
	another.gem_drafts = map.gem_drafts
	window.warmer.follow(another, overlay)
	check(fronts.is_empty(), "and none is carried over to another map")
	window.free()

func let_go_running(map: MapCatalogue, space: String) -> void:
	var window: MapWindow = warmed(map, MapOverlay.new())
	var let_go: Array[bool] = []
	var ended: Array[bool] = []
	var draft := HouseDraft.of_portal(space, source(space), true)
	draft.task = Workers.start(func() -> void:
		var limit: int = Time.get_ticks_msec() + 3000
		while let_go.is_empty() and Time.get_ticks_msec() < limit:
			OS.delay_msec(1)
		ended.append(true))
	window.warmer.portal_drafts[StringName(space)] = draft
	window.warmer.keep_fronts({})
	check(ended.is_empty() and window.warmer.portal_drafts.is_empty(), "a front still being laid is let go without waiting for it")
	let_go.append(true)
	Workers.end_all()
	check_eq(ended, [true], "and ends with the pool's other work")
	window.free()
