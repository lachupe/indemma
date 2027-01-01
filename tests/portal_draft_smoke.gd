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
		check(GpuReadback.arrays(one.mesh, surface) == GpuReadback.arrays(other.mesh, surface), "the same shape, " + told)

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
