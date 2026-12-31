# tier: map
# world: readonly
extends "res://tests/test_support.gd"

func run() -> void:
	var path: String = real_map_path()
	if path.is_empty():
		return
	var loaded: BakedMapLoad.Loaded = open_baked_map(path)
	if not loaded.error.is_empty():
		end_test(1)
		return
	var holder := Node3D.new()
	get_root().add_child(holder)
	var covered: Array[String] = []
	var bare: Array[String] = []
	var floored: Array[String] = []
	var claimed: Array = SpaceRead.footprints(loaded.layout, MapLayout.WORLD).values()
	for space: StringName in SpaceRead.space_ids(loaded.layout):
		var record: Dictionary = loaded.layout.space(space)
		if str(record.get("display", "")) != "miniature" or not HouseKitCrown.has_space(str(space)):
			continue
		var planned: Array = TypedRead.arr(HouseKitCrown.portal_plan(str(space)), "rooms")
		var members: Array = record.get("members", [])
		if members.is_empty() or not members.all(func(id: String) -> bool: return planned.has(id)):
			continue
		if FootRead.stands_on_land(loaded.layout, space) and claimed.has(space):
			floored.append(str(space))
			continue
		var local := LocalSpaceRoot.new()
		holder.add_child(local)
		local.configure(loaded.catalogue, loaded.overlay, space, null, Vector3i.ZERO, record.get("parent", MapLayout.WORLD))
		covered.append(str(space))
		if local.shell == null or not local.shell.pieces.any(func(piece: MeshInstance3D) -> bool: return piece.visible):
			bare.append(str(space))
		holder.remove_child(local)
		local.free()
	print("miniature_outside miniatures with an outside of their own=", covered.size(), " shown without it=", bare.size(), " ", bare,
		" left as rooms, whose floors are the land they claim=", floored.size(), " ", floored)
	check(covered.size() > 0, "some miniature has a house-kit outside that covers its rooms")
	check(bare.is_empty(), "a miniature whose outside is made for all its rooms stands in it: %s" % [bare])
	end_test(0)
