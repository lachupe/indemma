# tier: fast
extends "res://tests/test_support.gd"

const STAIR_AT: int = 8
const OTHER_KIT: String = "elven"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	ground_ways()
	room_ways()
	kit_stairs()
	once()
	never_back()
	end_test(1 if failed else 0)

func from_worker(draft: WayDraft) -> Array:
	check(draft.unsent() and not draft.waits(), "a draft waits for nothing before it is sent")
	var held: Dictionary = {}
	var shape: Callable = draft.send()
	check(draft.waits(), "a sent draft waits for its shapes")
	Workers.wait_and_forget(Workers.start(func() -> void: held["made"] = shape.call()))
	draft.take(held["made"])
	check(not draft.waits(), "a draft waits no more once its shapes are in")
	return draft.parts()

func same_meshes(one: Array, two: Array) -> bool:
	if one.size() != two.size():
		return false
	for at: int in one.size():
		if (one[at] is Mesh) != (two[at] is Mesh):
			return false
		if not one[at] is Mesh:
			if one[at] != two[at]:
				return false
			continue
		var first: Mesh = one[at]
		var second: Mesh = two[at]
		if first.get_surface_count() != second.get_surface_count() or first.has_meta(FarLevels.MADE) != second.has_meta(FarLevels.MADE):
			return false
		for surface: int in first.get_surface_count():
			if GpuReadback.arrays(first, surface) != GpuReadback.arrays(second, surface):
				return false
	return true

func ground_ways() -> void:
	var points := PackedVector3Array([Vector3(0.0, 0.0, 6.0), Vector3(0.0, 0.0, 4.0), Vector3(0.0, 4.0, 3.6), Vector3(0.0, 4.6, 0.0)])
	var rock: ShaderMaterial = Palette.shade(null, Color(0.55, 0.53, 0.5), 0.2, 0.0, Palette.DETAIL_ROCK)
	for material: Material in [null, rock]:
		for row: Array in [["path", ""], ["steps", ""], ["steps", "boulders"], ["ladder", "holds"], ["ladder", "crack"], ["ladder", "rope"], ["ladder", "iron"],
				["ladder", ""], ["rope", ""]]:
			var plan: GroundWayPlan = GroundWayBuilder.plan(points, str(row[0]), [[1, 2]], WayShape.width(), PackedVector3Array(), material, [], str(row[1]))
			var made: Array = from_worker(plan.draft())
			check(made.any(func(mesh: Variant) -> bool: return mesh is Mesh), "a way over the ground has a shape: %s" % [row])
			check(same_meshes(made, GroundWayBuilder.shaped(plan)), "a way over the ground made ahead is the one made in place: %s" % [row])
	check(GroundWayBuilder.plan(points, "arrow", []).draft() == null, "a way that is only an arrow has nothing to make ahead")

func room_ways() -> void:
	for kind: String in ["stairs", "ladder", "climb", "winding", "slope", "trapdoor", "tree"]:
		for direction: String in ["up", "down"]:
			var view := MapRoomView.new()
			view.id = "draft_%s_%s" % [kind, direction]
			view.terrain = "CITY"
			view.masonry = "worked"
			root.add_child(view)
			var holders: Array[Node3D] = [Node3D.new(), Node3D.new()]
			for holder: Node3D in holders:
				view.add_child(holder)
			var anchor: Dictionary = {"way": kind, "way_material": "stone", WayShape.FOOT_BY: "plane", WayShape.REACH: 4.6}
			var plan: RoomWayPlan = RoomWaysBuilder.plan(view, holders[0], direction, anchor)
			var made: Array = from_worker(plan.draft())
			check(same_meshes(made, plan.meshes(null)), "a room's way made ahead is the one made in place: %s %s" % [kind, direction])
			var draft: WayDraft = RoomWaysBuilder.draft_of(plan)
			check(draft != null, "a way not drawn before is made ahead: %s %s" % [kind, direction])
			RoomWaysBuilder.hang(view, holders[0], plan, draft)
			check(RoomWaysBuilder.draft_of(plan) == null, "a way drawn before is not made again: %s %s" % [kind, direction])
			RoomWaysBuilder.hang(view, holders[1], RoomWaysBuilder.plan(view, holders[1], direction, anchor), null)
			check_eq(names_of(holders[1]), names_of(holders[0]), "and hangs the same parts: %s %s" % [kind, direction])
			view.free()

func kit_stairs() -> void:
	for direction: String in ["up", "down"]:
		var view := MapRoomView.new()
		view.id = "draft_kit_%s" % direction
		view.terrain = "CITY"
		view.masonry = "worked"
		view.wall_kit = KitStair.OWN
		root.add_child(view)
		var holder := Node3D.new()
		view.add_child(holder)
		var anchor: Dictionary = {"way": "stairs", "way_material": "stone", "size": [1.8, 4.15], WayShape.FOOT_BY: "plane", WayShape.REACH: 4.6}
		var plan: RoomWayPlan = RoomWaysBuilder.plan(view, holder, direction, anchor)
		check(plan.of_kit, "a dwarven room's stone stair is laid from its kit: " + direction)
		var draft: WayDraft = plan.draft()
		var made: Array = from_worker(draft)
		var stair: Mesh = made[STAIR_AT] as Mesh
		check(stair != null and stair.get_surface_count() > 0, "a kit stair made ahead has its flight: " + direction)
		var in_place: Array = plan.meshes(null)
		check(same_meshes(made, in_place) and in_place[STAIR_AT] != stair, "and is the one made in place, each with a mesh of its own: " + direction)
		check(plan.meshes(draft)[STAIR_AT] == stair, "the flight made ahead is the one that hangs: " + direction)
		var out: WayDraft = plan.draft()
		var shape: Callable = out.send()
		var meanwhile: Array = plan.meshes(out)
		check(out.waits() and same_meshes(meanwhile, in_place), "a stair hung while its worker is out is made in place: " + direction)
		var late: Array = shape.call()
		check(late[STAIR_AT] != meanwhile[STAIR_AT], "and shares no mesh with the worker: " + direction)
		out.take(late)
		plan.stair_kit = OTHER_KIT
		check(plan.meshes(out)[STAIR_AT] != late[STAIR_AT], "a stair made from other parts than the room has now is not hung: " + direction)
		view.free()

func names_of(holder: Node3D) -> Array:
	return holder.get_children().map(func(node: Node) -> String: return str(node.name))

func once() -> void:
	var calls: Array[int] = [0]
	var draft := WayDraft.new(func() -> Array:
		calls[0] += 1
		return [calls[0]])
	draft.send()
	check_eq(draft.parts(), [1], "a draft asked for before its worker is done is made in place")
	draft.take([7])
	check_eq(draft.parts(), [1], "and the worker's late shapes do not change what hangs")
	check_eq(calls[0], 1, "a draft is made once")

func never_back() -> void:
	var draft := WayDraft.new(func() -> Array: return [5])
	draft.send()
	draft.take(null)
	check(not draft.waits() and not draft.unsent(), "a way that comes back with no shape is not waited for, nor sent again")
	check_eq(draft.parts(), [5], "and is shaped in place")
