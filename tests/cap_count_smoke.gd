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
	var buildings := BuildingIndex.new()
	buildings.configure(loaded.catalogue)
	var caps: int = 0
	var moved: int = 0
	var opened: int = 0
	var kept: int = 0
	for space: StringName in SpaceRead.space_ids(loaded.layout):
		var record: Dictionary = loaded.layout.space(space)
		if str(record.get("display", "")) != "miniature":
			continue
		var local := LocalSpaceRoot.new()
		holder.add_child(local)
		local.configure(loaded.catalogue, loaded.overlay, space, buildings, Vector3i.ZERO, record.get("parent", MapLayout.WORLD))
		if local.cap != null:
			caps += 1
			var mouths: Array[String] = []
			var doors: Array[String] = []
			var plain: Array[String] = []
			for id: String in local.wanted:
				for side: int in range(4):
					var edge: Dictionary = KnownExits.closure_on(loaded.catalogue, id, side)
					var way: String = "%s:%s" % [id, BakedRooms.SIDES[side]]
					if bool(edge.get("mouth", false)):
						mouths.append(way)
					elif local.cap_way_out(id, side, edge):
						(doors if bool(edge.get("door", false)) else plain).append(way)
			if mouths.is_empty() and not plain.is_empty():
				moved += 1
				opened += plain.size()
				print("CAPCOUNT moved ", space, " plain=", plain, " doors=", doors)
			elif not plain.is_empty() or (not mouths.is_empty() and not doors.is_empty()):
				kept += 1
				print("CAPCOUNT stays_covered ", space, " mouths=", mouths, " plain=", plain, " doors=", doors)
			elif mouths.is_empty() and doors.is_empty():
				print("CAPCOUNT no_way ", space, " front=", record.get("front", ""), " rooms=", local.wanted)
		holder.remove_child(local)
		local.free()
	print("CAPCOUNT caps=", caps, " spaces_moved=", moved, " ways_opened=", opened, " spaces_with_covered_ways=", kept)
	end_test(0)
